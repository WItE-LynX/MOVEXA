package com.lynxd.movexa.aniyomi

import android.content.Context
import android.content.pm.PackageManager
import com.lynxd.movexa.mihon.MihonCloudflare
import com.lynxd.movexa.mihon.MihonRuntime
import dalvik.system.DexClassLoader
import eu.kanade.tachiyomi.animesource.AnimeCatalogueSource
import eu.kanade.tachiyomi.animesource.AnimeSource
import eu.kanade.tachiyomi.animesource.AnimeSourceFactory
import eu.kanade.tachiyomi.animesource.ConfigurableAnimeSource
import eu.kanade.tachiyomi.animesource.model.AnimeFilterList
import eu.kanade.tachiyomi.animesource.model.SAnime
import eu.kanade.tachiyomi.animesource.model.SEpisode
import eu.kanade.tachiyomi.animesource.model.Video
import eu.kanade.tachiyomi.animesource.online.AnimeHttpSource
import eu.kanade.tachiyomi.network.awaitSingle
import kotlinx.coroutines.runBlocking
import okhttp3.Headers
import okhttp3.Request
import java.io.File
import java.security.MessageDigest
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap

/**
 * Loads Aniyomi extension APKs in-process and bridges their
 * search/details/episode/video API to Flutter.
 *
 * The APK is loaded with a [DexClassLoader] whose parent is a small bridge
 * loader. That bridge delegates every class to the app except
 * `okhttp3.internal._UtilCommonKt`, which ext-lib v14 extensions call but
 * OkHttp 5.3.2 no longer ships. The compatibility class lives in an asset dex
 * so OkHttp's real internals keep resolving to 5.3.2.
 */
object AniyomiHost {

    private const val PROVIDER_PREFIX = "aniyomi:"
    private const val META_CLASS = "tachiyomi.animeextension.class"
    private const val SHIM_ASSET = "aniyomi/okhttp-shim.dex"
    private const val SHIM_CLASS = "okhttp3.internal._UtilCommonKt"

    private class LoadedExtension(
        val packageName: String,
        val path: String,
        val source: AnimeCatalogueSource,
        val provider: Map<String, Any?>,
    )

    @Volatile
    private var appContext: Context? = null

    private val byPath = HashMap<String, LoadedExtension>()
    private val byPackage = HashMap<String, LoadedExtension>()

    private val configurableSources =
        ConcurrentHashMap<String, ConfigurableAnimeSource>()
    private val animeCache =
        Collections.synchronizedMap(LinkedHashMap<String, SAnime>(64, 0.75f, true))
    private val episodeCache =
        Collections.synchronizedMap(LinkedHashMap<String, SEpisode>(256, 0.75f, true))

    fun init(context: Context) {
        appContext = context.applicationContext
        // Aniyomi sources use the same NetworkHelper client, cookie jar, Injekt
        // singletons and AppInfo values as the Mihon host. Initialising here
        // also covers builds where no Mihon extension is installed.
        MihonRuntime.init(context)
    }

    private fun context(): Context =
        appContext ?: throw IllegalStateException("Aniyomi host is not initialised")

    // ---------------------------------------------------------------------
    // Install / load
    // ---------------------------------------------------------------------

    /** Downloads an extension APK, verifies its hash and loads its source. */
    @Synchronized
    fun install(
        url: String,
        expectedHash: String?,
        displayName: String?,
    ): List<Map<String, Any?>> {
        val dir = File(context().filesDir, "aniyomi").apply { mkdirs() }
        val baseName = (displayName ?: url.substringAfterLast('/'))
            .replace(Regex("[^A-Za-z0-9._-]"), "_")
            .ifBlank { "extension" }
            .removeSuffix(".apk")
        val destination = File(dir, "$baseName.apk")
        val partial = File(dir, "$baseName.apk.part")
        if (partial.exists()) partial.delete()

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
                        "Extension checksum mismatch (expected ${expected.take(12)}…, " +
                            "got ${actual.take(12)}…)",
                    )
                }
            }
        if (destination.exists() && !destination.delete()) {
            partial.delete()
            throw IllegalStateException("Could not replace ${destination.name}")
        }
        if (!partial.renameTo(destination)) {
            partial.copyTo(destination, overwrite = true)
            partial.delete()
        }
        byPath.remove(destination.absolutePath)
        return load(destination.absolutePath)
    }

    /** Loads an installed extension and returns its provider row(s). */
    @Synchronized
    fun load(path: String): List<Map<String, Any?>> {
        val file = File(path)
        if (!file.isFile) throw IllegalStateException("Extension not found: ${file.name}")
        if (!file.name.endsWith(".apk", ignoreCase = true)) {
            throw IllegalStateException("Not an Aniyomi extension: ${file.name}")
        }
        byPath[file.absolutePath]?.let { return listOf(it.provider) }

        runCatching { if (file.canWrite()) file.setReadOnly() }

        val packageInfo = context().packageManager
            .getPackageArchiveInfo(file.absolutePath, PackageManager.GET_META_DATA)
            ?: throw IllegalStateException("${file.name}: unreadable APK manifest")
        val packageName = packageInfo.packageName
            ?: throw IllegalStateException("${file.name}: missing package name")
        byPackage[packageName]?.let { previous ->
            byPath.remove(previous.path)
            byPackage.remove(packageName)
            configurableSources.remove(PROVIDER_PREFIX + packageName)
        }
        val manifestClassName = packageInfo.applicationInfo
            ?.metaData
            ?.getString(META_CLASS)
            ?.takeIf { it.isNotBlank() }
            ?: throw IllegalStateException(
                "${file.name}: $META_CLASS is missing",
            )
        // Aniyomi manifests store the entry class relative to the APK
        // package name (".ExtensionGenerated"), not fully qualified.
        val className = if (manifestClassName.startsWith(".")) {
            packageName + manifestClassName
        } else {
            manifestClassName
        }

        val optimized = File(context().codeCacheDir, "aniyomi_dex").apply { mkdirs() }
        val loader = DexClassLoader(
            file.absolutePath,
            optimized.absolutePath,
            null,
            extensionParentLoader(),
        )
        val factoryClass = try {
            loader.loadClass(className)
        } catch (error: Throwable) {
            throw IllegalStateException(
                "${file.name}: cannot load $className " +
                    "(${error.message ?: error.javaClass.simpleName})",
            )
        }
        val factory = try {
            factoryClass.getDeclaredConstructor().newInstance()
        } catch (error: Throwable) {
            throw IllegalStateException(
                "${file.name}: cannot create $className " +
                    "(${error.message ?: error.javaClass.simpleName})",
            )
        }
        val created: List<AnimeSource> = when (factory) {
            is AnimeSourceFactory -> try {
                factory.createSources()
            } catch (error: Throwable) {
                throw IllegalStateException(
                    "${file.name}: createSources() failed " +
                        "(${error.message ?: error.javaClass.simpleName})",
                )
            }
            is AnimeSource -> listOf(factory)
            else -> throw IllegalStateException(
                "${file.name}: $className is not an AnimeSource or AnimeSourceFactory",
            )
        }
        val sources = created.filterIsInstance<AnimeCatalogueSource>()
        if (sources.isEmpty()) {
            throw IllegalStateException("${file.name}: no catalogue sources registered")
        }

        val source = pickSource(sources)
        val providerName = PROVIDER_PREFIX + packageName
        val configurable = source as? ConfigurableAnimeSource
        if (configurable != null) {
            configurableSources[providerName] = configurable
        } else {
            configurableSources.remove(providerName)
        }
        val provider = mapOf<String, Any?>(
            "name" to providerName,
            "plugin" to file.absolutePath,
            "mainUrl" to runCatching { (source as? AnimeHttpSource)?.baseUrl }.getOrNull(),
            "lang" to source.lang,
            "types" to listOf("anime"),
        )
        val loaded = LoadedExtension(packageName, file.absolutePath, source, provider)
        byPath[file.absolutePath] = loaded
        byPackage[packageName] = loaded
        return listOf(provider)
    }

    @Synchronized
    fun providers(): List<Map<String, Any?>> =
        byPath.values.map { it.provider }

    @Synchronized
    fun uninstall(path: String) {
        val file = File(path)
        val loaded = byPath.remove(file.absolutePath)
        if (loaded != null) {
            byPackage.remove(loaded.packageName)
            configurableSources.remove(PROVIDER_PREFIX + loaded.packageName)
        }
        runCatching { file.delete() }
    }

    /** True when the source exposes its own settings screen. */
    @Synchronized
    fun hasSettings(provider: String): Boolean =
        extensionFor(provider).source is ConfigurableAnimeSource

    fun configurableSource(provider: String): ConfigurableAnimeSource? =
        configurableSources[provider]

    /** The source's current base URL, used by the login/share WebView. */
    @Synchronized
    fun sourceUrl(provider: String): String? =
        runCatching { (extensionFor(provider).source as? AnimeHttpSource)?.baseUrl }
            .getOrNull()
            ?.takeIf { it.isNotBlank() }

    /** Display name of the chosen source, used in honest error copy. */
    @Synchronized
    fun sourceName(provider: String): String =
        runCatching { extensionFor(provider).source.name }.getOrDefault(provider)

    // ---------------------------------------------------------------------
    // Resolver API
    // ---------------------------------------------------------------------

    @Synchronized
    fun search(provider: String, query: String): List<Map<String, Any?>> {
        // Searches fan out across every source; never let one challenge open
        // the hidden solver or surface a challenge error. Mirrors
        // MihonHost.search.
        MihonCloudflare.silentDepth.incrementAndGet()
        return try {
            searchNow(provider, query)
        } finally {
            MihonCloudflare.silentDepth.decrementAndGet()
        }
    }

    private fun searchNow(provider: String, query: String): List<Map<String, Any?>> {
        val extension = extensionFor(provider)
        val filters = runCatching { extension.source.getFilterList() }
            .getOrDefault(AnimeFilterList())
        val result = runBlocking {
            extension.source.getSearchAnime(1, query, filters)
        }
        return result.animes.mapNotNull { anime ->
            rememberAnime(extension.packageName, anime)
            val title = anime.title.trim()
            if (title.isEmpty() || anime.url.isBlank()) return@mapNotNull null
            mapOf<String, Any?>(
                "name" to title,
                "url" to anime.url,
                "apiName" to provider,
                "type" to "anime",
                "posterUrl" to anime.thumbnail_url?.takeIf { it.isNotBlank() },
            )
        }
    }

    /**
     * Loads anime details and episodes. [title] is only a hint for matches
     * restored in a later process; a fresh search supplies the full SAnime.
     */
    @Synchronized
    fun loadMedia(
        provider: String,
        url: String,
        title: String?,
        silent: Boolean = false,
    ): Map<String, Any?> {
        if (!silent) return loadMediaNow(provider, url, title)
        MihonCloudflare.silentDepth.incrementAndGet()
        return try {
            loadMediaNow(provider, url, title)
        } finally {
            MihonCloudflare.silentDepth.decrementAndGet()
        }
    }

    private fun loadMediaNow(
        provider: String,
        url: String,
        title: String?,
    ): Map<String, Any?> {
        val extension = extensionFor(provider)
        val anime = animeCache[cacheKey(extension.packageName, url)] ?: run {
            SAnime.create().apply {
                this.url = url
                this.title = title?.takeIf { it.isNotBlank() } ?: url
            }
        }
        val details = runCatching { runBlocking { extension.source.getAnimeDetails(anime) } }
            .getOrElse { anime }
        val episodes = runCatching {
            runBlocking { extension.source.getEpisodeList(details) }
        }.getOrDefault(emptyList())

        val ordered = orderEpisodes(episodes)
        val rows = ordered.mapIndexedNotNull { index, episode ->
            if (episode.url.isBlank()) return@mapIndexedNotNull null
            rememberEpisode(extension.packageName, episode)
            val number = episode.episode_number
            mapOf<String, Any?>(
                "name" to episodeLabel(episode, index),
                "data" to episode.url,
                "season" to 1,
                "episode" to if (number > 0f) number.toInt() else index + 1,
                "description" to episode.scanlator?.takeIf { it.isNotBlank() },
            )
        }

        rememberAnime(extension.packageName, details)
        return mapOf(
            "name" to details.title.ifBlank { anime.title.ifBlank { url } },
            "url" to details.url.ifBlank { url },
            "apiName" to provider,
            "type" to "anime",
            "posterUrl" to details.thumbnail_url?.takeIf { it.isNotBlank() },
            "plot" to details.description?.takeIf { it.isNotBlank() },
            "episodes" to rows,
        )
    }

    /**
     * Resolves the playable links for one episode. Aniyomi returns a single
     * finished list, so `done` is always true and the Flutter sheet does not
     * need to poll.
     */
    @Synchronized
    fun links(
        provider: String,
        data: String,
        @Suppress("UNUSED_PARAMETER") fast: Boolean = false,
        silent: Boolean = false,
    ): Map<String, Any?> {
        if (!silent) return linksNow(provider, data)
        MihonCloudflare.silentDepth.incrementAndGet()
        return try {
            linksNow(provider, data)
        } finally {
            MihonCloudflare.silentDepth.decrementAndGet()
        }
    }

    private fun linksNow(provider: String, data: String): Map<String, Any?> {
        val extension = extensionFor(provider)
        val episode = episodeCache[cacheKey(extension.packageName, data)] ?: run {
            SEpisode.create().apply {
                url = data
                name = data
            }
        }
        val videos = runBlocking { extension.source.getVideoList(episode) }
        val http = extension.source as? AnimeHttpSource
        val links = videos.mapNotNull { video -> linkMap(video, http) }
        val subtitles = videos
            .flatMap { it.subtitleTracks }
            .filter { it.url.isNotBlank() }
            .distinctBy { it.url }
            .map { track ->
                mapOf<String, Any?>(
                    "url" to track.url,
                    "lang" to track.lang.takeIf { it.isNotBlank() },
                )
            }
        return mapOf<String, Any?>(
            "links" to links,
            "subtitles" to subtitles,
            "completed" to true,
            "done" to true,
        )
    }

    /** No background resolve exists for Aniyomi; keep the channel symmetric. */
    fun pollLinks(provider: String, data: String): Map<String, Any?> =
        links(provider, data)

    fun cancelLinks(
        @Suppress("UNUSED_PARAMETER") provider: String,
        @Suppress("UNUSED_PARAMETER") data: String,
    ) = Unit

    // ---------------------------------------------------------------------
    // Internals
    // ---------------------------------------------------------------------

    private fun linkMap(video: Video, http: AnimeHttpSource?): Map<String, Any?>? {
        var direct = video.videoUrl?.trim()?.takeIf { it.isNotEmpty() }
        if (direct == null && http != null) {
            direct = runCatching {
                runBlocking { http.fetchVideoUrl(video).awaitSingle() }
            }.getOrNull()?.trim()?.takeIf { it.isNotEmpty() }
        }
        val url = direct
            ?: video.url.trim().takeIf { isPlayable(it) }
            ?: return null
        val lower = url.lowercase()
        return mapOf<String, Any?>(
            "url" to url,
            "name" to "Video",
            "isM3u8" to lower.contains(".m3u8"),
            "quality" to video.quality.takeIf { it.isNotBlank() },
            "isDash" to lower.contains(".mpd"),
            "headers" to headerMap(video.headers),
        )
    }

    private fun headerMap(headers: Headers?): Map<String, String> {
        if (headers == null) return emptyMap()
        return headers.toMultimap()
            .mapNotNull { (name, values) ->
                val value = values.firstOrNull()?.takeIf { it.isNotBlank() }
                if (value == null) null else name to value
            }
            .toMap()
    }

    private fun isPlayable(url: String): Boolean {
        val lower = url.lowercase()
        return lower.startsWith("http://") ||
            lower.startsWith("https://") ||
            lower.startsWith("file:") ||
            lower.startsWith("content:")
    }

    private fun extensionFor(provider: String): LoadedExtension {
        val packageName = provider.removePrefix(PROVIDER_PREFIX)
        byPackage[packageName]?.let { return it }
        byPath.values.firstOrNull { it.packageName == packageName }?.let { return it }
        val stored = File(context().filesDir, "aniyomi")
            .listFiles { file -> file.isFile && file.name.endsWith(".apk", true) }
            .orEmpty()
        for (candidate in stored) {
            val info = runCatching {
                context().packageManager
                    .getPackageArchiveInfo(candidate.absolutePath, 0)
            }.getOrNull()
            if (info?.packageName == packageName) {
                load(candidate.absolutePath)
                byPackage[packageName]?.let { return it }
                break
            }
        }
        throw IllegalStateException(
            "Aniyomi extension is not installed: $packageName",
        )
    }

    private fun pickSource(sources: List<AnimeCatalogueSource>): AnimeCatalogueSource {
        val english = sources.filter {
            it.lang.equals("en", ignoreCase = true) ||
                it.lang.startsWith("en-", ignoreCase = true)
        }
        english.firstOrNull()?.let { return it }
        sources.firstOrNull {
            it.lang.equals("all", ignoreCase = true)
        }?.let { return it }
        return sources.first()
    }

    /** Episode lists are watched oldest-to-newest like the player's next. */
    private fun orderEpisodes(episodes: List<SEpisode>): List<SEpisode> {
        if (episodes.size < 2) return episodes
        return if (episodes.all { it.episode_number > 0f }) {
            episodes.sortedBy { it.episode_number }
        } else {
            episodes.reversed()
        }
    }

    private fun episodeLabel(episode: SEpisode, index: Int): String {
        val name = episode.name.trim()
        if (name.isNotEmpty()) return name
        return if (episode.episode_number > 0f) {
            "Episode ${trimNumber(episode.episode_number)}"
        } else {
            "Episode ${index + 1}"
        }
    }

    private fun trimNumber(value: Float): String {
        val whole = value.toInt()
        return if (value == whole.toFloat()) "$whole" else "$value"
    }

    private fun cacheKey(packageName: String, url: String) = "$packageName|$url"

    private fun rememberAnime(packageName: String, anime: SAnime) {
        if (anime.url.isBlank()) return
        if (animeCache.size > 512) animeCache.clear()
        animeCache[cacheKey(packageName, anime.url)] = anime
    }

    private fun rememberEpisode(packageName: String, episode: SEpisode) {
        if (episode.url.isBlank()) return
        if (episodeCache.size > 4096) episodeCache.clear()
        episodeCache[cacheKey(packageName, episode.url)] = episode
    }

    /**
     * Parent loader for extension APKs. All names resolve normally except the
     * one OkHttp alpha.12 function file that ext-lib v14 inlined.
     */
    private fun extensionParentLoader(): ClassLoader {
        val app = context().classLoader
        val shimFile = File(context().codeCacheDir, "aniyomi_shim").apply { mkdirs() }
            .resolve("okhttp-shim.dex")
        if (!shimFile.isFile || shimFile.length() == 0L) {
            context().assets.open(SHIM_ASSET).use { input ->
                shimFile.outputStream().use { output -> input.copyTo(output) }
            }
        }
        // Dex files loaded from app-writable storage are rejected on newer
        // Android releases; match the extension APK and keep it read-only.
        runCatching { if (shimFile.canWrite()) shimFile.setReadOnly() }
        val optimized = File(context().codeCacheDir, "aniyomi_shim_opt").apply { mkdirs() }
        val shimLoader = DexClassLoader(
            shimFile.absolutePath,
            optimized.absolutePath,
            null,
            app,
        )
        return object : ClassLoader(app) {
            override fun loadClass(name: String, resolve: Boolean): Class<*> {
                if (name == SHIM_CLASS) {
                    return shimLoader.loadClass(name)
                }
                return super.loadClass(name, resolve)
            }
        }
    }

    private fun download(url: String, destination: File) {
        val request = Request.Builder()
            .url(url)
            .header(
                "User-Agent",
                "Aniyomi/0.15 (MOVEXA extension host)",
            )
            .build()
        MihonRuntime.client.newCall(request).execute().use { response ->
            if (!response.isSuccessful) {
                throw IllegalStateException(
                    "HTTP ${response.code} while downloading extension",
                )
            }
            val body = response.body
                ?: throw IllegalStateException("Empty extension download")
            destination.outputStream().use { output ->
                body.byteStream().use { input -> input.copyTo(output) }
            }
        }
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
