/*
 * MOVEXA — CloudStream host layer.
 * Portions adapted from Zangetsu (Copyright (C) 2026 Krishna Vishwakarma,
 * https://github.com/Spyou/Zangetsu), distributed under GPL-3.0 as part of
 * the combined work. Modified for MOVEXA. See NOTICE.md.
 */
package com.lynxd.movexa.extensions

import android.app.Activity
import android.content.Context
import android.util.Log
import com.lagradost.cloudstream3.APIHolder
import com.lagradost.cloudstream3.AnimeLoadResponse
import com.lagradost.cloudstream3.CloudStreamApp
import com.lagradost.cloudstream3.DubStatus
import com.lagradost.cloudstream3.Episode
import com.lagradost.cloudstream3.LiveStreamLoadResponse
import com.lagradost.cloudstream3.LoadResponse
import com.lagradost.cloudstream3.MainAPI
import com.lagradost.cloudstream3.MovieLoadResponse
import com.lagradost.cloudstream3.TvSeriesLoadResponse
import com.lagradost.cloudstream3.plugins.BasePlugin
import com.lagradost.cloudstream3.plugins.Plugin
import com.lagradost.cloudstream3.utils.ExtractorLink
import dalvik.system.PathClassLoader
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.Collections

/**
 * Loads CloudStream `.cs3` extensions in-process and exposes their providers to
 * Dart through a MethodChannel.
 *
 * A `.cs3` file is a zip with `manifest.json` + `classes.dex`. CloudStream
 * extensions are compiled against the CloudStream API library; MOVEXA supplies
 * the small app-side shims (`CloudStreamApp`, `CommonActivity`, `DataStore`,
 * `Plugin`) that the API library does not ship.
 */
object CloudStreamHost {
    private const val TAG = "CloudStreamHost"
    private const val USER_AGENT =
        "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36"
    private const val DEFAULT_BROWSER_UA =
        "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36"
    private const val SEARCH_TIMEOUT_MS = 15_000L
    private const val LOAD_TIMEOUT_MS = 60_000L
    private const val HOME_TIMEOUT_MS = 25_000L

    /** Fast playback wait: first link, then a short grace for alternatives. */
    private const val LINK_FAST_CAP_MS = 15_000L
    private const val LINK_FAST_GRACE_MS = 700L

    /** How long a resolve may keep running in the background, and reuse window. */
    private const val LINK_SESSION_CAP_MS = 60_000L
    private const val LINK_SESSION_REUSE_MS = 30_000L
    private const val LINK_SESSIONS_MAX = 4

    private var appContext: Context? = null

    /**
     * The live foreground activity. CloudStream plugins cast the Context they
     * are loaded with to `AppCompatActivity` and keep it for later dialogs.
     * Loading against the application context makes that cast fail, so use the
     * activity whenever one is resumed and only fall back to the application
     * context for background work.
     */
    @Volatile
    private var activityRef: java.lang.ref.WeakReference<Activity>? = null

    /** Keeps plugin instances and their class loaders alive. */
    private val loaded = LinkedHashMap<String, BasePlugin>()
    private val loaders = LinkedHashMap<String, PathClassLoader>()

    /** Plugin file id (`file.nameWithoutExtension`) -> absolute `.cs3` path. */
    private val pathByPluginId = LinkedHashMap<String, String>()
    private val pluginsByFile = LinkedHashMap<String, Plugin>()

    /**
     * Per-episode link resolves that keep running after the caller has its
     * first links. CloudStream providers often emit links over several seconds
     * and then keep working for a minute; cancelling at the first answer loses
     * whole quality tiers, while waiting for the method to return makes
     * playback feel broken. The session model (ported from Zangetsu) lets the
     * UI start playing as soon as the first link lands and poll for the rest.
     */
    private class LinkSession {
        val links: MutableList<ExtractorLink> =
            Collections.synchronizedList(mutableListOf())
        val subtitles: MutableList<com.lagradost.cloudstream3.SubtitleFile> =
            Collections.synchronizedList(mutableListOf())

        @Volatile
        var job: Job? = null

        val startedAt: Long = android.os.SystemClock.elapsedRealtime()

        @Volatile
        var done = false

        /** True while this session holds one silent-depth slot. */
        @Volatile
        var silentHeld = false
    }

    /** Live sessions keyed by `provider|data`; oldest is cancelled past the cap. */
    private val linkSessions = object :
        LinkedHashMap<String, LinkSession>(8, 0.75f, true) {
        override fun removeEldestEntry(
            eldest: MutableMap.MutableEntry<String, LinkSession>,
        ): Boolean {
            val over = size > LINK_SESSIONS_MAX
            if (over) {
                eldest.value.job?.cancel()
                releaseSilent(eldest.value)
            }
            return over
        }
    }

    /** Own scope so a resolve outlives the fast call that started it. */
    private val linkScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    fun init(context: Context) {
        appContext = context.applicationContext
        CloudStreamApp.setContext(context)
        // WebView-based extractors (WebViewResolver) read this library context.
        runCatching {
            com.lagradost.api.setContext(java.lang.ref.WeakReference<Any>(context))
        }
        // Newer extensions branch on the device type (TV vs phone). The class
        // is app-side and may not exist in every library build, so reflect.
        runCatching {
            val globals = Class.forName("com.lagradost.cloudstream3.ui.settings.Globals")
            globals.getMethod("resolveFrom", Context::class.java).invoke(null, context)
        }
        CloudflarePopupGuard.install(context)
        CloudStreamNetwork.configure(context)
    }

    fun setActivity(activity: Activity?) {
        activityRef = activity?.let { java.lang.ref.WeakReference(it) }
    }

    private fun loadContext(): Context = activityRef?.get() ?: context()

    private fun context(): Context =
        appContext ?: throw IllegalStateException("Extension host is not initialised")

    /**
     * Downloads and loads an extension. [expectedHash] may be `sha256-...` or a
     * bare hex digest; when present the download is rejected on mismatch.
     */
    @Synchronized
    fun install(
        url: String,
        expectedHash: String?,
        displayName: String?,
    ): List<Map<String, Any?>> {
        val dir = File(context().filesDir, "cloudstream").apply { mkdirs() }
        val baseName = (displayName ?: url.substringAfterLast('/'))
            .replace(Regex("[^A-Za-z0-9._-]"), "_")
            .ifBlank { "extension" }
            .removeSuffix(".cs3")
        val destination = File(dir, "$baseName.cs3")
        val partial = File(dir, "$baseName.cs3.part")

        download(url, partial)
        expectedHash
            ?.trim()
            ?.removePrefix("sha256-")
            ?.takeIf { it.isNotBlank() }
            ?.let { expected ->
                val actual = sha256(partial)
                if (!actual.equals(expected, ignoreCase = true)) {
                    partial.delete()
                    throw IllegalStateException(
                        "Extension checksum mismatch (expected ${expected.take(12)}…, got ${actual.take(12)}…)",
                    )
                }
            }
        if (destination.exists() && !destination.delete()) {
            partial.delete()
            throw IllegalStateException("Could not replace ${destination.name}")
        }
        unloadLocked(destination.absolutePath)
        if (!partial.renameTo(destination)) {
            partial.copyTo(destination, overwrite = true)
            partial.delete()
        }
        return load(destination.absolutePath)
    }

    /** Loads a `.cs3` already on disk and returns its registered providers. */
    @Synchronized
    fun load(path: String): List<Map<String, Any?>> {
        val file = File(path)
        if (!file.isFile) throw IllegalStateException("Extension not found: ${file.name}")
        loaded[path]?.let { return providerMaps(path) }

        // Android 8+ refuses to load a writable dex file (W^X), exactly like
        // CloudStream: mark the cached .cs3 read-only before class-loading it.
        runCatching { if (file.canWrite()) file.setReadOnly() }

        val loader = PathClassLoader(path, context().classLoader)
        val manifest = loader.getResourceAsStream("manifest.json")?.use { stream ->
            JSONObject(stream.bufferedReader().readText())
        } ?: throw IllegalStateException("${file.name}: manifest.json is missing")

        val className = manifest.optString("pluginClassName").takeIf { it.isNotBlank() }
            ?: throw IllegalStateException("${file.name}: pluginClassName is missing")
        val pluginClass = try {
            loader.loadClass(className)
        } catch (error: Throwable) {
            throw IllegalStateException(
                "${file.name}: cannot load $className (${error.message ?: error.javaClass.simpleName})",
            )
        }
        if (!BasePlugin::class.java.isAssignableFrom(pluginClass)) {
            throw IllegalStateException("${file.name}: $className is not a CloudStream plugin")
        }

        val plugin = pluginClass.getDeclaredConstructor().newInstance() as BasePlugin
        // Stamp the plugin file id. CloudStream copies this into every MainAPI
        // it registers, so `sourcePlugin` identifies this extension, and plugin
        // settings/registration keys stay stable across cache paths.
        val fileId = file.nameWithoutExtension
        plugin.filename = fileId
        if (plugin is Plugin) {
            pluginsByFile[fileId] = plugin
            if (manifest.optBoolean("requiresResources")) {
                runCatching { plugin.resources = buildPluginResources(file) }
                    .onFailure { Log.w(TAG, "Could not load resources for ${file.name}", it) }
            }
        }

        // Some plugins cast the context to an Activity and throw while binding
        // settings, but have already registered their MainAPI by then. Treat
        // that as a soft success when a provider exists; only a throw before
        // any registration is a hard failure.
        val loadError = runCatching {
            if (plugin is Plugin) plugin.load(loadContext()) else plugin.load()
        }.exceptionOrNull()
        val registered = APIHolder.allProviders.any { it.sourcePlugin == fileId }
        if (loadError != null && !registered) {
            pluginsByFile.remove(fileId)
            throw IllegalStateException(
                "${file.name}: plugin load failed (${loadError.message ?: loadError.javaClass.simpleName})",
                loadError,
            )
        }
        if (loadError != null) {
            Log.w(
                TAG,
                "${file.name} registered but load() threw: ${loadError.message}",
                loadError,
            )
        }

        loaded[path] = plugin
        loaders[path] = loader
        pathByPluginId[fileId] = path

        // Some plugins defer registering their provider to CloudStream's
        // `afterPluginsLoadedEvent` (subscribed inside `load()`), so the callback
        // must fire before the caller reads the provider list. MOVEXA loads one
        // extension at a time, so this happens per load; already-loaded plugins
        // receive the event again, and any duplicate provider they re-register
        // is dropped below.
        runCatching {
            com.lagradost.cloudstream3.MainActivity.mainPluginsLoadedEvent(true)
            com.lagradost.cloudstream3.MainActivity.afterPluginsLoadedEvent(true)
            com.lagradost.cloudstream3.MainActivity.afterRepositoryLoadedEvent(true)
        }.onFailure {
            Log.w(TAG, "Plugin-loaded event failed for ${file.name}", it)
        }
        dedupeProviders()

        Log.i(
            TAG,
            "Loaded ${manifest.optString("name", file.name)} with " +
                "${providerMaps(path).size} provider(s)",
        )
        return providerMaps(path)
    }

    /** Drops providers re-registered by an event callback firing twice. */
    private fun dedupeProviders() {
        val seen = HashSet<String>()
        val iterator = APIHolder.allProviders.iterator()
        while (iterator.hasNext()) {
            val provider = iterator.next()
            val key = "${provider.sourcePlugin}\u0000${provider.name}"
            if (!seen.add(key)) {
                runCatching { APIHolder.removePluginMapping(provider) }
                iterator.remove()
            }
        }
    }

    /** Builds a Resources backed by the `.cs3` (an APK-like zip with res/). */
    private fun buildPluginResources(file: File): android.content.res.Resources {
        val assets = android.content.res.AssetManager::class.java
            .getDeclaredConstructor().newInstance()
        android.content.res.AssetManager::class.java
            .getMethod("addAssetPath", String::class.java)
            .invoke(assets, file.absolutePath)
        return android.content.res.Resources(
            assets,
            context().resources.displayMetrics,
            context().resources.configuration,
        )
    }

    /** Every provider registered by every loaded extension. */
    fun providers(): List<Map<String, Any?>> = providerMaps()

    fun search(providerName: String, query: String): List<Map<String, Any?>> =
        searchWithStatus(providerName, query)["items"] as? List<Map<String, Any?>>
            ?: emptyList()

    /**
     * Search with a bounded deadline and all three CloudStream search overloads.
     * Providers override exactly one of them; calling only `search(query)` hits
     * the base implementation and returns nothing for newer plugins.
     */
    fun searchWithStatus(providerName: String, query: String): Map<String, Any?> {
        val provider = APIHolder.getApiFromNameNull(providerName)
            ?: return mapOf("items" to emptyList<Any?>(), "error" to "missing")
        // Keep the WebView challenge solver silent while a search fans out
        // across sources; playback still solves on demand.
        CfClearance.silentDepth.incrementAndGet()
        var lastError: Throwable? = null
        val results = try {
            runBlocking {
                withTimeoutOrNull(SEARCH_TIMEOUT_MS) {
                    runCatching { provider.search(query) }
                        .onFailure { lastError = it }
                        .getOrNull()
                        ?: runCatching { provider.search(query, 1)?.items }
                            .onFailure { lastError = it }
                            .getOrNull()
                        ?: runCatching { provider.quickSearch(query) }
                            .onFailure { lastError = it }
                            .getOrNull()
                }
            }
        } finally {
            CfClearance.silentDepth.decrementAndGet()
        }
        return when {
            results != null -> mapOf("items" to results.map { searchMap(it) })
            lastError != null -> mapOf(
                "items" to emptyList<Any?>(),
                "error" to (lastError?.message ?: "error"),
            )
            else -> mapOf("items" to emptyList<Any?>(), "error" to "timeout")
        }
    }

    private fun searchMap(result: com.lagradost.cloudstream3.SearchResponse): Map<String, Any?> =
        mapOf(
            "name" to result.name,
            "url" to result.url,
            "apiName" to result.apiName,
            "type" to result.type?.name,
            "posterUrl" to result.posterUrl,
            "posterHeaders" to result.posterHeaders,
            "quality" to result.quality?.name,
            "score" to result.score?.toString(),
        )

    /**
     * Reads one page of a provider's home/list feed. The Hindi index harvest
     * uses this to enumerate MovieBox's explicit `classify=Hindi dub` lists
     * without loading any media page or opening a WebView. The generic source
     * scan passes an empty [data], which providers treat as their default tab.
     */
    fun homePage(
        providerName: String,
        data: String,
        page: Int = 1,
        silent: Boolean = true,
    ): Map<String, Any?> {
        val provider = findProvider(providerName)
        // Most providers use `request.data` as the URL of one of their own home
        // feeds; a blank data therefore becomes `app.get("")`. Resolve it to the
        // provider's first real mainPage entry. Providers without main pages are
        // left alone so their default getMainPage can still run.
        val feed = provider.mainPage.firstOrNull { it.data.isNotBlank() }
        if (data.isBlank() && feed == null && !provider.hasMainPage) {
            return mapOf("lists" to emptyList<Map<String, Any?>>(), "hasNext" to false)
        }
        val requestData = data.ifBlank { feed?.data ?: "" }
        val requestName = feed?.name ?: requestData
        val call = {
            runBlocking {
                withTimeoutOrNull(HOME_TIMEOUT_MS) {
                    provider.getMainPage(
                        page.coerceAtLeast(1),
                        com.lagradost.cloudstream3.MainPageRequest(
                            requestName,
                            requestData,
                            true,
                        ),
                    )
                }
            }
        }
        val response = if (silent) {
            CfClearance.silentDepth.incrementAndGet()
            try {
                call()
            } finally {
                CfClearance.silentDepth.decrementAndGet()
            }
        } else {
            call()
        } ?: throw IllegalStateException("Provider returned no home rows")

        val lists = ArrayList<Map<String, Any?>>()
        for (list in response.items) {
            lists.add(
                mapOf(
                    "name" to list.name,
                    "items" to list.list.map { searchMap(it) },
                ),
            )
        }
        return mapOf("lists" to lists, "hasNext" to response.hasNext)
    }

    /**
     * Loads a title's details. [silent] is used by poster/tag detection: the
     * Cloudflare solver must never open a WebView during a background sweep,
     * and an unsolved host must not start its negative cache either.
     */
    fun loadMedia(
        providerName: String,
        url: String,
        silent: Boolean = false,
    ): Map<String, Any?> {
        if (!silent) return loadMediaNow(providerName, url)
        CfClearance.silentDepth.incrementAndGet()
        return try {
            loadMediaNow(providerName, url)
        } finally {
            CfClearance.silentDepth.decrementAndGet()
        }
    }

    private fun loadMediaNow(providerName: String, url: String): Map<String, Any?> {
        val provider = findProvider(providerName)
        val response = runBlocking {
            withTimeoutOrNull(LOAD_TIMEOUT_MS) { provider.load(url) }
        } ?: throw IllegalStateException("Provider returned no details for this title")

        val episodes: Map<DubStatus, List<Episode>> = when (response) {
            is AnimeLoadResponse -> response.episodes
            is TvSeriesLoadResponse -> mapOf(DubStatus.Subbed to response.episodes)
            else -> emptyMap()
        }
        val subCount = episodes[DubStatus.Subbed]?.size ?: 0
        val dubCount = episodes[DubStatus.Dubbed]?.size ?: 0
        val episodeRows = ArrayList<Map<String, Any?>>()
        for ((dub, list) in episodes) {
            for (episode in list) {
                episodeRows.add(
                    mapOf(
                        "name" to episode.name,
                        "data" to episode.data,
                        "season" to episode.season,
                        "episode" to episode.episode,
                        "posterUrl" to episode.posterUrl,
                        "description" to episode.description,
                        "dub" to dub.toString(),
                    ),
                )
            }
        }
        // A movie or live channel has no episode list: surface one playable
        // row from its data url so the same browse/play path works for it.
        if (episodeRows.isEmpty()) {
            val movieData = when (response) {
                is MovieLoadResponse -> response.dataUrl
                is LiveStreamLoadResponse -> response.dataUrl
                else -> null
            }
            if (movieData != null) {
                episodeRows.add(
                    mapOf(
                        "name" to response.name,
                        "data" to movieData,
                        "season" to 1,
                        "episode" to 1,
                        "posterUrl" to response.posterUrl,
                    ),
                )
            }
        }

        return mapOf(
            "name" to response.name,
            "url" to response.url,
            "apiName" to response.apiName,
            "type" to response.type?.name,
            "posterUrl" to response.posterUrl,
            "plot" to response.plot,
            "year" to response.year,
            "live" to (response is LiveStreamLoadResponse),
            "subCount" to subCount,
            "dubCount" to dubCount,
            "episodes" to episodeRows,
        )
    }

    /**
     * Resolves an episode's links. With [fast] the call returns as soon as the
     * first link lands (short grace to gather alternatives); the resolve keeps
     * running in the background and [pollLinks] reads the growing set. Without
     * [fast] it waits for the provider to finish, bounded by [LINK_TIMEOUT_MS].
     */
    fun links(
        providerName: String,
        data: String,
        fast: Boolean = false,
        silent: Boolean = false,
    ): Map<String, Any?> {
        val provider = findProvider(providerName)
        val key = "$providerName|$data"
        val session = synchronized(linkSessions) {
            val existing = linkSessions[key]
            if (existing != null && !existing.done && existing.job?.isActive == true &&
                android.os.SystemClock.elapsedRealtime() - existing.startedAt <
                LINK_SESSION_REUSE_MS
            ) {
                if (silent) holdSilent(existing)
                existing
            } else {
                val fresh = LinkSession()
                linkSessions.put(key, fresh)?.let { old ->
                    old.job?.cancel()
                    releaseSilent(old)
                }
                if (silent) holdSilent(fresh)
                fresh.job = linkScope.launch {
                    try {
                        withTimeoutOrNull(LINK_SESSION_CAP_MS) {
                            runCatching {
                                provider.loadLinks(
                                    data,
                                    false,
                                    { subtitle -> fresh.subtitles.add(subtitle) },
                                    { link -> fresh.links.add(link) },
                                )
                            }.onFailure {
                                Log.w(TAG, "loadLinks failed for $providerName", it)
                            }
                        }
                    } finally {
                        fresh.done = true
                        // The silent slot lives for the whole resolve, not just
                        // the first fast() call that started it.
                        synchronized(linkSessions) { releaseSilent(fresh) }
                    }
                }
                fresh
            }
        }

        runBlocking {
            val job = session.job
            if (fast) {
                // Playback: wait for the first link, then a short grace window
                // so the sheet has a couple of alternatives without making the
                // user stare at a spinner for the whole resolve.
                withTimeoutOrNull(LINK_FAST_CAP_MS) {
                    while (session.links.isEmpty() && job?.isActive == true) {
                        delay(50)
                    }
                    if (session.links.isNotEmpty()) delay(LINK_FAST_GRACE_MS)
                }
            } else {
                job?.join()
            }
        }
        return sessionResult(session, done = session.done)
    }

    /** Links gathered so far for an episode, plus whether more may still arrive. */
    fun pollLinks(providerName: String, data: String): Map<String, Any?> {
        val session = synchronized(linkSessions) {
            linkSessions["$providerName|$data"]
        } ?: return mapOf(
            "links" to emptyList<Any?>(),
            "subtitles" to emptyList<Any?>(),
            "done" to true,
        )
        return sessionResult(session, done = session.done)
    }

    /** Stops a resolve the viewer walked away from. Idempotent. */
    fun cancelLinks(providerName: String, data: String) {
        val session = synchronized(linkSessions) {
            linkSessions.remove("$providerName|$data")?.also { releaseSilent(it) }
        }
        session?.job?.cancel()
        if (session != null) session.done = true
    }

    /** Caller must hold the [linkSessions] monitor. Idempotent. */
    private fun holdSilent(session: LinkSession) {
        if (session.silentHeld) return
        session.silentHeld = true
        CfClearance.silentDepth.incrementAndGet()
    }

    /** Caller must hold the [linkSessions] monitor. Idempotent. */
    private fun releaseSilent(session: LinkSession) {
        if (!session.silentHeld) return
        session.silentHeld = false
        CfClearance.silentDepth.decrementAndGet()
    }

    /** Serialises a session's links + subtitles; shared by links() and pollLinks(). */
    private fun sessionResult(session: LinkSession, done: Boolean): Map<String, Any?> {
        val collapsed = CloudStreamHlsFilter.collapseLinks(session.links.toList()) { candidate ->
            val headers = enrichHeaders(candidate.url, candidate.referer, candidate.headers)
            probeMasterPlaylist(candidate.url, headers)
        }
        return mapOf(
            "links" to collapsed.map { linkMap(it) },
            "subtitles" to session.subtitles.toList().map { subtitle ->
                mapOf("url" to subtitle.url, "lang" to subtitle.lang)
            },
            "done" to done,
        )
    }

    /**
     * One-shot HLS master probe for the audio-preserving collapse. Runs through
     * the shared CS client so it inherits cookies, CF clearance and DoH.
     */
    private fun probeMasterPlaylist(
        url: String,
        headers: Map<String, String>,
    ): CloudStreamHlsFilter.MasterInfo? = runCatching {
        // A probe is never worth a challenge popup; keep it silent even when
        // it runs just after a session released its silent slot.
        CfClearance.silentDepth.incrementAndGet()
        try {
            val builder = okhttp3.Headers.Builder()
            headers.forEach { (name, value) -> builder.add(name, value) }
            val request = okhttp3.Request.Builder()
                .url(url)
                .headers(builder.build())
                .build()
            val client = com.lagradost.cloudstream3.app.baseClient.newBuilder()
                .callTimeout(5, java.util.concurrent.TimeUnit.SECONDS)
                .build()
            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) return@runCatching null
                val body = response.body?.string() ?: return@runCatching null
                CloudStreamHlsFilter.parseMaster(body, response.request.url.toString())
            }
        } finally {
            CfClearance.silentDepth.decrementAndGet()
        }
    }.getOrNull()

    /** True when the plugin that registered [providerName] has its own UI. */
    fun hasSettings(providerName: String): Boolean {
        val fileId = APIHolder.getApiFromNameNull(providerName)?.sourcePlugin ?: return false
        return pluginsByFile[fileId]?.openSettings != null
    }

    /** `MainAPI.mainUrl`, read live (plugins rewrite it after redirects). */
    fun liveMainUrl(providerName: String): String? =
        APIHolder.getApiFromNameNull(providerName)?.mainUrl?.ifBlank { null }

    /**
     * Opens the plugin's own settings UI on [activity]. Plugins expect an
     * AppCompatActivity and show a BottomSheet/Compose screen on it. Most are
     * loaded with the live activity already; if the opener is missing we
     * re-instantiate the plugin against [activity] and discard the duplicate
     * provider registration it creates.
     */
    fun openSettings(providerName: String, activity: Activity): Boolean {
        val api = APIHolder.getApiFromNameNull(providerName) ?: return false
        val fileId = api.sourcePlugin ?: return false
        val opener = pluginsByFile[fileId]?.openSettings
            ?: freshOpener(fileId, activity)
            ?: return false
        return runCatching { opener(activity); true }.getOrDefault(false)
    }

    private fun freshOpener(fileId: String, activity: Activity): ((Context) -> Unit)? {
        val path = pathByPluginId[fileId] ?: return null
        val file = File(path)
        if (!file.isFile) return null
        val loader = PathClassLoader(path, context().classLoader)
        val manifest = loader.getResourceAsStream("manifest.json")?.use { stream ->
            JSONObject(stream.bufferedReader().readText())
        } ?: return null
        val className = manifest.optString("pluginClassName").takeIf { it.isNotBlank() }
            ?: return null
        val instance = loader.loadClass(className)
            .getDeclaredConstructor().newInstance() as? Plugin ?: return null
        instance.filename = fileId
        if (manifest.optBoolean("requiresResources")) {
            runCatching { instance.resources = buildPluginResources(file) }
        }
        val providers = APIHolder.allProviders
        val before = synchronized(providers) { providers.toList() }
        runCatching { instance.load(activity) }
        synchronized(providers) {
            providers.filter { it !in before }.forEach { duplicate ->
                providers.remove(duplicate)
                runCatching { APIHolder.removePluginMapping(duplicate) }
            }
        }
        return instance.openSettings
    }

    /**
     * Clears one provider's stored settings (DataStore keys under its name) and
     * its site cookies. Other plugins and the shared cookie jar are untouched.
     */
    fun resetPluginData(providerName: String): Boolean {
        val api = APIHolder.getApiFromNameNull(providerName) ?: return false
        var cleared = false
        runCatching {
            val prefix = "${api.name}/"
            val prefs = com.lagradost.cloudstream3.utils.DataStore.getSharedPrefs(context())
            val keys = prefs.all.keys.filter { it.startsWith(prefix) }
            if (keys.isNotEmpty()) {
                val editor = prefs.edit()
                keys.forEach { editor.remove(it) }
                editor.apply()
                cleared = true
            }
        }
        runCatching {
            val url = api.mainUrl.ifBlank { return@runCatching }
            val manager = android.webkit.CookieManager.getInstance()
            val existing = manager.getCookie(url) ?: return@runCatching
            var removed = false
            existing.split(";").forEach { pair ->
                val name = pair.substringBefore('=').trim()
                if (name.isNotEmpty()) {
                    manager.setCookie(url, "$name=; Max-Age=0; Path=/")
                    removed = true
                }
            }
            if (removed) {
                manager.flush()
                cleared = true
            }
        }
        return cleared
    }

    @Synchronized
    fun uninstall(path: String): Boolean {
        unloadLocked(path)
        val file = File(path)
        return if (file.exists()) file.delete() else true
    }

    private fun unloadLocked(path: String) {
        val plugin = loaded.remove(path) ?: return
        val fileId = plugin.filename ?: File(path).nameWithoutExtension
        runCatching { plugin.beforeUnload() }
        val providers = APIHolder.allProviders.filter { it.sourcePlugin == fileId }
        providers.forEach { runCatching { APIHolder.removePluginMapping(it) } }
        APIHolder.allProviders.removeAll { it.sourcePlugin == fileId }
        loaders.remove(path)
        pathByPluginId.remove(fileId)
        pluginsByFile.remove(fileId)
    }

    private fun findProvider(name: String): MainAPI =
        APIHolder.getApiFromNameNull(name)
            ?: throw IllegalStateException("Provider is not loaded: $name")

    private fun providerMaps(path: String? = null): List<Map<String, Any?>> {
        val requestedId = path?.let { loaded[it]?.filename ?: File(it).nameWithoutExtension }
        val result = ArrayList<Map<String, Any?>>()
        for (provider in APIHolder.allProviders) {
            val sourcePlugin = provider.sourcePlugin ?: continue
            if (requestedId != null && sourcePlugin != requestedId) continue
            result.add(
                mapOf(
                    "name" to provider.name,
                    "mainUrl" to provider.mainUrl,
                    "lang" to provider.lang,
                    // Dart stores this and calls load(path) later, so hand it
                    // the absolute .cs3 path while sourcePlugin stays the id.
                    "plugin" to (pathByPluginId[sourcePlugin] ?: sourcePlugin),
                    "sourcePlugin" to sourcePlugin,
                    "types" to provider.supportedTypes.map { it.name },
                ),
            )
        }
        return result
    }

    private fun linkMap(link: ExtractorLink): Map<String, Any?> {
        val drm = link as? com.lagradost.cloudstream3.utils.DrmExtractorLink
        return mapOf(
            "url" to link.url,
            "name" to link.name,
            "source" to link.source,
            "referer" to link.referer,
            "quality" to link.quality,
            "headers" to enrichHeaders(link.url, link.referer, link.headers),
            "type" to link.type.name,
            "isM3u8" to link.isM3u8,
            "isDash" to link.isDash,
            "extractorData" to link.extractorData,
            "audioTracks" to link.audioTracks?.map { audio ->
                mapOf("url" to audio.url, "headers" to audio.headers)
            },
            "drmKid" to drm?.kid,
            "drmKey" to drm?.key,
        )
    }

    /**
     * The built-in player/downloader fetch media outside OkHttp, so they do not
     * inherit the shared cookie jar or the browser headers a CDN expects. Add
     * the missing pieces without overwriting anything the extractor set.
     */
    private fun enrichHeaders(
        url: String,
        referer: String?,
        headers: Map<String, String>?,
    ): Map<String, String> {
        val output = HashMap(headers ?: emptyMap())
        fun has(name: String) = output.keys.any { it.equals(name, ignoreCase = true) }

        if (!has("Origin") && !referer.isNullOrBlank()) {
            runCatching {
                val uri = java.net.URI(referer)
                if (!uri.scheme.isNullOrBlank() && !uri.host.isNullOrBlank()) {
                    val port = if (uri.port > 0) ":${uri.port}" else ""
                    output["Origin"] = "${uri.scheme}://${uri.host}$port"
                }
            }
        }

        val webViewCookies = runCatching {
            android.webkit.CookieManager.getInstance().getCookie(url)
        }.getOrNull()
        val hasClearance = webViewCookies != null && webViewCookies.contains("cf_clearance")
        if (webViewCookies != null) {
            val existing = output.entries
                .firstOrNull { it.key.equals("Cookie", ignoreCase = true) }
            if (existing == null) {
                output["Cookie"] = webViewCookies
            } else if (!existing.value.contains("cf_clearance") && hasClearance) {
                output[existing.key] = existing.value.trimEnd(';', ' ') + "; " + webViewCookies
            }
        }

        if (!has("User-Agent")) {
            val host = runCatching { java.net.URI(url).host }.getOrNull()
            output["User-Agent"] = if (hasClearance) {
                CfClearance.solveUaFor(host) ?: DEFAULT_BROWSER_UA
            } else {
                DEFAULT_BROWSER_UA
            }
        }
        return output
    }

    private fun download(url: String, destination: File) {
        val connection = (URL(url).openConnection() as HttpURLConnection).apply {
            instanceFollowRedirects = true
            connectTimeout = 15_000
            readTimeout = 60_000
            setRequestProperty("User-Agent", USER_AGENT)
            setRequestProperty("Accept", "*/*")
        }
        try {
            val code = connection.responseCode
            if (code !in 200..299) {
                throw IllegalStateException("HTTP $code while downloading extension")
            }
            connection.inputStream.use { input ->
                destination.outputStream().use { output -> input.copyTo(output) }
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(16 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
