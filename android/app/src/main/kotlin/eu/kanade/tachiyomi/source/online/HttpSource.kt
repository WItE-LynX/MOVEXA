package eu.kanade.tachiyomi.source.online

import eu.kanade.tachiyomi.network.HttpException
import eu.kanade.tachiyomi.network.NetworkHelper
import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.model.FilterList
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import okhttp3.Headers
import okhttp3.OkHttpClient
import okhttp3.Request
import java.net.URI
import java.security.MessageDigest

/**
 * Host implementation of Mihon's `HttpSource`.
 *
 * The `headers` delegated property intentionally keeps its Kotlin backing field
 * name (`headers$delegate`): several Keiyoushi extensions replace that field
 * reflectively from their constructor with a custom `Lazy<Headers>`.
 */
@Suppress("UNUSED", "DEPRECATION")
abstract class HttpSource : CatalogueSource {

    /** Shared network service, configured by the app host. */
    protected val network: NetworkHelper
        get() = NetworkHelper.instance

    abstract val baseUrl: String

    open fun getHomeUrl(): String = baseUrl

    open val versionId: Int = 1

    override val id: Long by lazy {
        val key = "${name.lowercase()}/${lang.lowercase()}/$versionId"
        val digest = MessageDigest.getInstance("MD5").digest(key.toByteArray())
        var value = 0L
        for (index in 0 until 8) {
            value = (value shl 8) or (digest[index].toLong() and 0xFF)
        }
        value and Long.MAX_VALUE
    }

    /** Request headers; extensions may replace `headers$delegate` reflectively. */
    val headers: Headers by lazy { headersBuilder().build() }

    open val client: OkHttpClient
        get() = network.client

    protected open fun headersBuilder(): Headers.Builder = Headers.Builder()

    /** Most extensions override this; the empty list is a safe default. */
    override fun getFilterList(): FilterList =
        FilterList(emptyList<eu.kanade.tachiyomi.source.model.Filter<*>>())

    override fun toString(): String = name

    open suspend fun getImageUrl(page: Page): String =
        page.imageUrl ?: page.url

    /**
     * Public bridge for the host: lets it build the same per-page request the
     * extension would use (MD@Home hosts, Referer headers, cache control).
     */
    fun toImageRequest(page: Page): Request = imageRequest(page)

    protected open fun imageRequest(page: Page): Request {
        val url = page.imageUrl?.takeIf { it.isNotBlank() } ?: page.url
        return Request.Builder()
            .url(url)
            .headers(headers)
            .build()
    }

    fun SChapter.setUrlWithoutDomain(url: String) {
        this.url = getUrlWithoutDomain(url)
    }

    fun SManga.setUrlWithoutDomain(url: String) {
        this.url = getUrlWithoutDomain(url)
    }

    private fun getUrlWithoutDomain(orig: String): String {
        return try {
            val uri = URI(orig)
            buildString {
                append(uri.rawPath ?: "")
                uri.rawQuery?.let { append('?').append(it) }
                uri.rawFragment?.let { append('#').append(it) }
            }.ifBlank { orig }
        } catch (_: Throwable) {
            orig
        }
    }

    open fun getMangaUrl(manga: SManga): String {
        val url = manga.url
        return if (url.startsWith("http://") || url.startsWith("https://")) {
            url
        } else {
            baseUrl + url
        }
    }

    open fun getChapterUrl(chapter: SChapter): String {
        val url = chapter.url
        return if (url.startsWith("http://") || url.startsWith("https://")) {
            url
        } else {
            baseUrl + url
        }
    }

    /** Exposed so the host can surface a readable HTTP error message. */
    protected fun checkResponse(response: okhttp3.Response) {
        if (!response.isSuccessful) {
            throw HttpException(response.code)
        }
    }
}
