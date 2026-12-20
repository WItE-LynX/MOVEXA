package eu.kanade.tachiyomi.network.interceptor

import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Response
import java.util.concurrent.TimeUnit
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds

/**
 * An OkHttp interceptor that handles rate limiting.
 *
 * This uses `java.time` APIs and is the legacy method, kept
 * for compatibility reasons with existing extensions.
 *
 * Examples:
 *
 * permits = 5,  period = 1, unit = seconds  =>  5 requests per second
 * permits = 10, period = 2, unit = minutes  =>  10 requests per 2 minutes
 *
 * @since extension-lib 13
 */
@Suppress("unused_parameter")
@Deprecated("Use the version with kotlin.time APIs instead.")
fun OkHttpClient.Builder.rateLimit(
    permits: Int,
    period: Long = 1,
    unit: TimeUnit = TimeUnit.SECONDS,
): OkHttpClient.Builder = addInterceptor(
    RateLimitInterceptor(permits, unit.toMillis(period)),
)

/**
 * An OkHttp interceptor that handles rate limiting.
 *
 * Examples:
 *
 * permits = 5,  period = 1.seconds  =>  5 requests per second
 * permits = 10, period = 2.minutes  =>  10 requests per 2 minutes
 *
 * @since extension-lib 14
 */
fun OkHttpClient.Builder.rateLimit(
    permits: Int,
    period: Duration = 1.seconds,
): OkHttpClient.Builder = addInterceptor(
    RateLimitInterceptor(permits, period.inWholeMilliseconds),
)

/** Token bucket shared by the legacy and kotlin.time overloads. */
internal class RateLimitInterceptor(
    permits: Int,
    periodMillis: Long,
) : Interceptor {
    private val permits = permits.coerceAtLeast(1)
    private val periodNanos = (periodMillis.coerceAtLeast(1L)) * 1_000_000L
    private var nextFreeAt = System.nanoTime()

    override fun intercept(chain: Interceptor.Chain): Response {
        acquire()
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
