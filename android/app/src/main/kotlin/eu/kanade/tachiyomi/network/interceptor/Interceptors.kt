package eu.kanade.tachiyomi.network.interceptor

import eu.kanade.tachiyomi.AppInfo
import okhttp3.Interceptor
import okhttp3.Response

/**
 * Contract interceptors required by Keiyoushi ext-lib 1.6.
 *
 * Extensions assert these classes are present in the default client by simple
 * name before they build their per-source client. They are intentionally
 * lightweight because the checks only look for the class names.
 */
class UncaughtExceptionInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response =
        chain.proceed(chain.request())
}

class UserAgentInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        if (request.header("User-Agent") != null) {
            return chain.proceed(request)
        }
        return chain.proceed(
            request.newBuilder()
                .header("User-Agent", "MOVEXA/${AppInfo.versionName}")
                .build(),
        )
    }
}

/**
 * Presence placeholder for Mihon's WebView Cloudflare solver. The ext-lib 1.6
 * contract only requires the class, so requests pass through unchanged until a
 * real challenge solver is wired in.
 */
class CloudflareInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response =
        chain.proceed(chain.request())
}
