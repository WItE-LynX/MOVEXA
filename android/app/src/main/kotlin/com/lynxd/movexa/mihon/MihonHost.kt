package com.lynxd.movexa.mihon

import android.content.Context
import android.content.pm.PackageManager
import dalvik.system.DexClassLoader
import eu.kanade.tachiyomi.network.NetworkHelper
import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.ConfigurableSource
import eu.kanade.tachiyomi.source.Source
import eu.kanade.tachiyomi.source.SourceFactory
import eu.kanade.tachiyomi.source.model.Filter
import eu.kanade.tachiyomi.source.model.FilterList
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import eu.kanade.tachiyomi.source.model.UpdateStrategy
import eu.kanade.tachiyomi.source.online.HttpSource
import kotlinx.coroutines.runBlocking
import okhttp3.Request
import java.io.File
import java.security.MessageDigest
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit

/**
 * Loads Keiyoushi/Mihon extension APKs in-process and bridges their
 * search/details/chapter/page API to Flutter.
 *
 * The APK is loaded with a [DexClassLoader] whose parent is the app loader, so
 * every `eu.kanade.tachiyomi.*`, `okhttp3.*`, `kotlinx.*` and `org.jsoup.*`
 * reference resolves to the classes this app already ships.
 */
object MihonHost {

    private const val PROVIDER_PREFIX = "mihon:"
    private const val META_CLASS = "tachiyomi.extension.class"

    private class LoadedExtension(
        val packageName: String,
        val path: String,
        val source: Source,
        val provider: Map<String, Any?>,
    )

    @Volatile
    private var appContext: Context? = null

    private val byPath = HashMap<String, LoadedExtension>()
    private val byPackage = HashMap<String, LoadedExtension>()

    /**
     * Provider token → source with a preference screen. Filled while loading
     * on the extension thread so the settings activity can look it up from the
     * UI thread without waiting on [byPackage]'s lock.
     */
    private val configurableSources =
        ConcurrentHashMap<String, ConfigurableSource>()
    private val mangaCache =
        Collections.synchronizedMap(LinkedHashMap<String, SManga>(64, 0.75f, true))
    private val chapterCache =
        Collections.synchronizedMap(LinkedHashMap<String, SChapter>(128, 0.75f, true))

    fun init(context: Context) {
        appContext = context.applicationContext
        MihonRuntime.init(context)
    }

    private fun context(): Context =
        appContext ?: throw IllegalStateException("Mihon host is not initialised")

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
        val dir = File(context().filesDir, "mihon").apply { mkdirs() }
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
            throw IllegalStateException("Not a Mihon extension: ${file.name}")
        }
        byPath[file.absolutePath]?.let { return listOf(it.provider) }

        runCatching { if (file.canWrite()) file.setReadOnly() }

        val packageInfo = context().packageManager
            .getPackageArchiveInfo(file.absolutePath, PackageManager.GET_META_DATA)
            ?: throw IllegalStateException("${file.name}: unreadable APK manifest")
        val packageName = packageInfo.packageName
            ?: throw IllegalStateException("${file.name}: missing package name")
        // A newer APK may have replaced the stored one. Drop the previously
        // loaded instance so this package points at the fresh classes.
        byPackage[packageName]?.let { previous ->
            byPath.remove(previous.path)
            byPackage.remove(packageName)
            configurableSources.remove(PROVIDER_PREFIX + packageName)
        }
        val className = packageInfo.applicationInfo
            ?.metaData
            ?.getString(META_CLASS)
            ?.takeIf { it.isNotBlank() }
            ?: throw IllegalStateException(
                "${file.name}: $META_CLASS is missing",
            )

        val optimized = File(context().codeCacheDir, "mihon_dex").apply { mkdirs() }
        val loader = DexClassLoader(
            file.absolutePath,
            optimized.absolutePath,
            null,
            context().classLoader,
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
        // Ext-lib 1.6 generates two shapes under the same manifest class name:
        // a single-source `Generated` class (instantiate directly) and a
        // multi-source `Generated : SourceFactory` (call createSources()).
        val created: List<Source> = when (factory) {
            is SourceFactory -> try {
                factory.createSources()
            } catch (error: Throwable) {
                throw IllegalStateException(
                    "${file.name}: createSources() failed " +
                        "(${error.message ?: error.javaClass.simpleName})",
                )
            }
            is Source -> listOf(factory)
            else -> throw IllegalStateException(
                "${file.name}: $className is not a Source or SourceFactory",
            )
        }
        val sources = created.filter { it is CatalogueSource }
        if (sources.isEmpty()) {
            throw IllegalStateException("${file.name}: no catalogue sources registered")
        }

        val source = pickSource(sources)
        val providerName = PROVIDER_PREFIX + packageName
        val configurable = source as? ConfigurableSource
        if (configurable != null) {
            configurableSources[providerName] = configurable
        } else {
            configurableSources.remove(providerName)
        }
        val provider = mapOf<String, Any?>(
            "name" to providerName,
            "plugin" to file.absolutePath,
            "mainUrl" to runCatching { (source as? HttpSource)?.baseUrl }.getOrNull(),
            "lang" to languageOf(source),
            "types" to listOf("manga"),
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
        extensionFor(provider).source is ConfigurableSource

    /**
     * The settings-capable source behind [provider], if it was loaded on the
     * extension thread. A null result means the caller should fall back to the
     * app's local per-source preferences.
     */
    fun configurableSource(provider: String): ConfigurableSource? =
        configurableSources[provider]

    /** The source's current base URL, used by the Cloudflare/login WebView. */
    @Synchronized
    fun sourceUrl(provider: String): String? =
        runCatching { (extensionFor(provider).source as? HttpSource)?.baseUrl }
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
        // the hidden solver or start a negative cache.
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
            .getOrDefault(FilterList(emptyList<Filter<*>>()))
        val result = runBlocking {
            extension.source.getSearchManga(
                1,
                query,
                filters,
            )
        }
        return result.mangas.mapNotNull { manga ->
            rememberManga(extension.packageName, manga)
            val title = manga.title.trim()
            if (title.isEmpty() || manga.url.isBlank()) return@mapNotNull null
            mapOf<String, Any?>(
                "name" to title,
                "url" to manga.url,
                "apiName" to provider,
                "type" to "manga",
                "posterUrl" to manga.thumbnail_url?.takeIf { it.isNotBlank() },
            )
        }
    }

    /**
     * Loads manga details and chapters. [title] is only a hint for exports
     * saved in an earlier process; a fresh search supplies the full SManga.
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
        val manga = mangaCache[cacheKey(extension.packageName, url)] ?: run {
            SManga.create().apply {
                this.url = url
                this.title = title?.takeIf { it.isNotBlank() } ?: url
            }
        }
        val update = runBlocking {
            extension.source.getMangaUpdate(
                manga,
                emptyList(),
                true,
                true,
            )
        }
        val details = runCatching { runBlocking { update.manga.invoke() } }
            .getOrElse { manga }
        val chapters = runCatching { runBlocking { update.chapters.invoke() } }
            .getOrDefault(emptyList())

        val ordered = orderChapters(chapters)
        val episodes = ordered.mapIndexedNotNull { index, chapter ->
            if (chapter.url.isBlank()) return@mapIndexedNotNull null
            rememberChapter(extension.packageName, chapter)
            val number = chapter.chapter_number
            val episode = if (number > 0f) number.toInt() else index + 1
            mapOf<String, Any?>(
                "name" to chapterLabel(chapter, index),
                "data" to chapter.url,
                "season" to 1,
                "episode" to episode,
                "description" to chapter.scanlator?.takeIf { it.isNotBlank() },
            )
        }

        rememberManga(extension.packageName, details)
        return mapOf(
            "name" to details.title.ifBlank { manga.title },
            "url" to details.url.ifBlank { url },
            "apiName" to provider,
            "type" to "manga",
            "posterUrl" to details.thumbnail_url?.takeIf { it.isNotBlank() },
            "plot" to details.description?.takeIf { it.isNotBlank() },
            "episodes" to episodes,
        )
    }

    /** Returns reader pages for one chapter (the `data` value above). */
    @Synchronized
    fun pages(provider: String, data: String): List<Map<String, Any?>> {
        // Page resolution runs while the reader opens; keep it silent and let
        // the visible Solve chip handle a blocked host.
        MihonCloudflare.silentDepth.incrementAndGet()
        return try {
            pagesNow(provider, data)
        } finally {
            MihonCloudflare.silentDepth.decrementAndGet()
        }
    }

    private fun pagesNow(provider: String, data: String): List<Map<String, Any?>> {
        val extension = extensionFor(provider)
        val chapter = chapterCache[cacheKey(extension.packageName, data)] ?: run {
            SChapter.create().apply {
                url = data
                name = data
            }
        }
        val pages = runBlocking { extension.source.getPageList(chapter) }
        val headers = runCatching {
            (extension.source as? HttpSource)?.headers
                ?.toMultimap()
                ?.mapValues { (_, value) -> value.firstOrNull().orEmpty() }
        }.getOrNull()
        return pages.mapNotNull { page ->
            // Extensions like MangaDex resolve the real CDN host and headers
            // inside imageRequest(); getImageUrl() alone can return a relative
            // MD@Home path that Flutter cannot load.
            val request = runCatching {
                (extension.source as? HttpSource)?.toImageRequest(page)
            }.getOrNull()
            val url = (request?.url?.toString() ?: runBlocking {
                page.imageUrl?.takeIf { it.isNotBlank() }
                    ?: (extension.source as? HttpSource)?.getImageUrl(page)
                    ?: page.url
            }).trim()
            if (url.isEmpty()) return@mapNotNull null
            val requestHeaders = runCatching {
                request?.headers
                    ?.toMultimap()
                    ?.mapValues { (_, value) -> value.firstOrNull().orEmpty() }
            }.getOrNull() ?: headers
            pageMap(page, url, requestHeaders)
        }
    }

    // ---------------------------------------------------------------------
    // Internals
    // ---------------------------------------------------------------------

    private fun extensionFor(provider: String): LoadedExtension {
        val packageName = provider.removePrefix(PROVIDER_PREFIX)
        byPackage[packageName]?.let { return it }
        byPath.values.firstOrNull { it.packageName == packageName }?.let { return it }
        // A reader opened in a later process may ask for pages before the
        // resolver re-loaded the source. Find its stored APK and load it.
        val stored = File(context().filesDir, "mihon")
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
            "Mihon extension is not installed: $packageName",
        )
    }

    private fun pickSource(sources: List<Source>): Source {
        val english = sources.filter {
            languageOf(it).equals("en", ignoreCase = true) ||
                languageOf(it).startsWith("en-", ignoreCase = true)
        }
        english.firstOrNull()?.let { return it }
        sources.firstOrNull {
            languageOf(it).equals("all", ignoreCase = true)
        }?.let { return it }
        return sources.first()
    }

    private fun languageOf(source: Source): String {
        return runCatching { (source as? CatalogueSource)?.lang ?: "" }
            .getOrDefault("")
    }

    /** Newest-first site lists become chapter 1 upwards, like the reader. */
    private fun orderChapters(chapters: List<SChapter>): List<SChapter> {
        if (chapters.size < 2) return chapters
        return if (chapters.all { it.chapter_number > 0f }) {
            chapters.sortedBy { it.chapter_number }
        } else {
            chapters.reversed()
        }
    }

    private fun chapterLabel(chapter: SChapter, index: Int): String {
        val name = chapter.name.trim()
        if (name.isNotEmpty()) return name
        return if (chapter.chapter_number > 0f) {
            "Chapter ${trimNumber(chapter.chapter_number)}"
        } else {
            "Chapter ${index + 1}"
        }
    }

    private fun trimNumber(value: Float): String {
        val whole = value.toInt()
        return if (value == whole.toFloat()) "$whole" else "$value"
    }

    private fun pageMap(
        page: Page,
        url: String,
        headers: Map<String, String>?,
    ): Map<String, Any?> = mapOf(
        "index" to page.index,
        "url" to url,
        "headers" to (headers ?: emptyMap<String, String>()),
    )

    private fun cacheKey(packageName: String, url: String) = "$packageName|$url"

    private fun rememberManga(packageName: String, manga: SManga) {
        if (manga.url.isBlank()) return
        if (mangaCache.size > 512) mangaCache.clear()
        mangaCache[cacheKey(packageName, manga.url)] = manga
    }

    private fun rememberChapter(packageName: String, chapter: SChapter) {
        if (chapter.url.isBlank()) return
        if (chapterCache.size > 2048) chapterCache.clear()
        chapterCache[cacheKey(packageName, chapter.url)] = chapter
    }

    private fun download(url: String, destination: File) {
        val request = Request.Builder()
            .url(url)
            .header(
                "User-Agent",
                "Mihon/0.17 (MOVEXA extension host)",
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

    @Suppress("unused")
    private fun isHttpSource(source: Source): Boolean = source is HttpSource

    @Suppress("unused")
    private fun defaultUpdateStrategy(): UpdateStrategy = UpdateStrategy.ALWAYS_UPDATE

    @Suppress("unused")
    private fun network(): NetworkHelper = NetworkHelper.instance
}
