package eu.kanade.tachiyomi.network.interceptor

import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Response
import java.util.concurrent.TimeUnit
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds

/**
 * An OkHttp interceptor that handles given url host's rate limiting.
 *
 * This uses Java Time APIs and is the legacy method, kept
 * for compatibility reasons with existing extensions.
 *
 * @since extension-lib 13
 */
@Suppress("unused_parameter")
@Deprecated("Use the version with kotlin.time APIs instead.")
fun OkHttpClient.Builder.rateLimitHost(
    httpUrl: HttpUrl,
    permits: Int,
    period: Long = 1,
    unit: TimeUnit = TimeUnit.SECONDS,
): OkHttpClient.Builder = addInterceptor(
    HostRateLimitInterceptor(httpUrl.host, permits, unit.toMillis(period)),
)

/**
 * An OkHttp interceptor that handles given url host's rate limiting.
 *
 * @since extension-lib 14
 */
fun OkHttpClient.Builder.rateLimitHost(
    httpUrl: HttpUrl,
    permits: Int,
    period: Duration = 1.seconds,
): OkHttpClient.Builder = addInterceptor(
    HostRateLimitInterceptor(httpUrl.host, permits, period.inWholeMilliseconds),
)

/**
 * An OkHttp interceptor that handles given url host's rate limiting.
 *
 * @since extension-lib 14
 */
fun OkHttpClient.Builder.rateLimitHost(
    url: String,
    permits: Int,
    period: Duration = 1.seconds,
): OkHttpClient.Builder = addInterceptor(
    HostRateLimitInterceptor(
        url.toHttpUrlOrNull()?.host
            ?: url.substringAfter("://").substringBefore('/'),
        permits,
        period.inWholeMilliseconds,
    ),
)

/** Token bucket restricted to one host. */
internal class HostRateLimitInterceptor(
    private val host: String,
    permits: Int,
    periodMillis: Long,
) : Interceptor {
    private val permits = permits.coerceAtLeast(1)
    private val periodNanos = (periodMillis.coerceAtLeast(1L)) * 1_000_000L
    private var nextFreeAt = System.nanoTime()

    override fun intercept(chain: Interceptor.Chain): Response {
        if (chain.request().url.host.equals(host, ignoreCase = true)) {
            acquire()
        }
        return chain.proceed(chain.request())
    }

    private fun acquire() {
        val now = System.nanoTime()
        val waitUntil: Long
        synchronized(this) {
            if (now >= nextFreeAt) {
                nextFreeAt = now + periodNanos / permits
                return
            }
            waitUntil = nextFreeAt
            nextFreeAt += periodNanos / permits
        }
        val waitNanos = waitUntil - now
        if (waitNanos > 0L) {
            val millis = waitNanos / 1_000_000L
            val nanos = (waitNanos % 1_000_000L).toInt()
            try {
                Thread.sleep(millis, nanos)
            } catch (interrupted: InterruptedException) {
                Thread.currentThread().interrupt()
                throw java.io.InterruptedIOException("Rate limit wait interrupted")
            }
        }
    }
}
