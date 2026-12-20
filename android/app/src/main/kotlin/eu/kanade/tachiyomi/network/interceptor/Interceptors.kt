/*
 * MOVEXA — Mihon/Tachiyomi/Aniyomi compatibility layer.
 * Apache-2.0 (see NOTICE.md); ported portions from Zangetsu
 * (Copyright (C) 2026 Krishna Vishwakarma, https://github.com/Spyou/Zangetsu),
 * distributed under GPL-3.0 as part of the combined work. Modified for MOVEXA.
 */
package eu.kanade.tachiyomi.network.interceptor

import android.webkit.CookieManager
import com.lynxd.movexa.mihon.MihonCloudflare
import com.lynxd.movexa.mihon.MihonRuntime
import okhttp3.Interceptor
import okhttp3.Request
import okhttp3.Response
import java.io.IOException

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
                .header("User-Agent", MihonRuntime.USER_AGENT)
                .build(),
        )
    }
}

/**
 * Replays the exact per-host solving UA whenever a request carries
 * `cf_clearance`. Runs as a NETWORK interceptor so the cookie jar has already
 * attached the cookie; non-Cloudflare requests are untouched.
 */
class CloudflareUaInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val cookie = request.header("Cookie")
        if (cookie != null && cookie.contains("cf_clearance")) {
            val agent = MihonCloudflare.solveUaFor(request.url.host)
            if (!agent.isNullOrBlank()) {
                return chain.proceed(
                    request.newBuilder().header("User-Agent", agent).build(),
                )
            }
        }
        return chain.proceed(request)
    }
}

/**
 * Raised when a foreground Cloudflare solve fails; the UI can offer a browser.
 *
 * Extends [IOException] on purpose: OkHttp's async dispatcher only hands
 * [IOException]s to `Callback.onFailure`. Any other `Throwable` is rethrown on
 * the dispatcher thread and kills the process, which is exactly what happened
 * when extensions called the client with `enqueue`/`await` and met a challenge.
 */
class CloudflareRequiredException(val url: String) :
    IOException("Cloudflare challenge required for $url")

/**
 * Zangetsu-style headless solver: try for 12 seconds, then fail with
 * [CloudflareRequiredException] so the viewer can use the visible solve screen.
 *
 * Silent operations (searches, detector loads, page reads) return the challenge
 * untouched and never open a WebView or start a retry loop. A fresh hand-solved
 * clearance gets a 90-second grace window and is retried instead of replaced.
 */
class CloudflareInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val response = chain.proceed(request)
        if (!isCloudflareChallenge(response)) return response

        val finalUrl = response.request.url
        val url = finalUrl.toString()
        val host = finalUrl.host

        if (MihonCloudflare.silentDepth.get() > 0) return response

        if (MihonCloudflare.freshClearance(host)) {
            val cookie = webViewCookie(url)
            if (!cookie.isNullOrBlank() && cookie.contains("cf_clearance")) {
                response.close()
                return chain.proceed(retry(request, url, cookie, host))
            }
        }

        val solved = MihonCloudflare.solve(
            url,
            request.header("User-Agent") ?: MihonCloudflare.solveUaFor(host),
        ) ?: throw CloudflareRequiredException(url)

        response.close()
        return chain.proceed(retry(request, url, solved.cookie, host))
    }

    private fun retry(
        request: Request,
        url: String,
        cookie: String,
        host: String,
    ): Request {
        val builder = request.newBuilder().url(url)
        val existing = request.header("Cookie")
        builder.header(
            "Cookie",
            if (existing.isNullOrBlank()) cookie else "$existing; $cookie",
        )
        (MihonCloudflare.solveUaFor(host) ?: MihonRuntime.USER_AGENT)
            .takeIf { it.isNotBlank() }
            ?.let { builder.header("User-Agent", it) }
        return builder.build()
    }

    private fun webViewCookie(url: String): String? = runCatching {
        CookieManager.getInstance().getCookie(url)
    }.getOrNull()

    private fun isCloudflareChallenge(response: Response): Boolean {
        val server = response.header("Server").orEmpty().lowercase()
        val cfMitigated = response.header("cf-mitigated") != null
        val statusFlag = response.code in intArrayOf(403, 429, 503) &&
            server.contains("cloudflare")
        val contentType = response.header("Content-Type").orEmpty().lowercase()
        val htmlLike = contentType.contains("text/html") || contentType.isEmpty()
        if (!htmlLike && !cfMitigated && !statusFlag) return false
        val body = try {
            response.peekBody(20_000L).string()
        } catch (_: Exception) {
            return cfMitigated || statusFlag
        }
        return cfMitigated || statusFlag ||
            body.contains("Just a moment", ignoreCase = true) ||
            body.contains("challenge-platform") ||
            body.contains("challenges.cloudflare.com") ||
            body.contains("_cf_chl_opt") ||
            body.contains("cf-browser-verification")
    }
}
