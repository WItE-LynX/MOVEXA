package com.lagradost.cloudstream3.network

import android.annotation.SuppressLint
import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.TextView
import com.lagradost.cloudstream3.CloudStreamApp
import com.lynxd.movexa.extensions.CfClearance
import okhttp3.Interceptor
import okhttp3.Request
import okhttp3.Response
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/**
 * Clean-room `CloudflareKiller` for MOVEXA.
 *
 * Adapted from Zangetsu (Copyright (C) 2026 Krishna Vishwakarma,
 * https://github.com/Spyou/Zangetsu), distributed under GPL-3.0 as part of
 * the combined work. Modified for MOVEXA. See NOTICE.md.
 *
 * Many `.cs3` extensions instantiate this class themselves
 * (`CloudflareKiller().getCookieHeaders(url)` or as an OkHttp interceptor), but
 * the published CloudStream API library does not ship it. Without a
 * binary-compatible class those plugins throw `NoClassDefFoundError`.
 *
 * The implementation mirrors CloudStream's approach: when a response is the
 * "Just a moment…" challenge, load the URL in a WebView so Cloudflare's JS can
 * run, harvest `cf_clearance` from the shared CookieManager, then retry with
 * that cookie. Solves are per-host and negative-cached; a non-challenge
 * response is returned untouched.
 */
class CloudflareKiller : Interceptor {
    /** Kept for binary compatibility with extensions that read it. */
    val savedCookies: MutableMap<String, Map<String, String>> = mutableMapOf()

    private val cookieByHost = ConcurrentHashMap<String, String>()

    /**
     * Cookie headers for [url]'s host — shared WebView cookies plus the
     * User-Agent the challenge was solved with. Some extractors call this
     * directly to authenticate their own requests.
     */
    fun getCookieHeaders(url: String): okhttp3.Headers {
        val builder = okhttp3.Headers.Builder()
        val host = runCatching { android.net.Uri.parse(url).host }.getOrNull()
        (CfClearance.solveUaFor(host) ?: CfClearance.userAgent)?.let {
            builder.add("User-Agent", it)
        }
        runCatching { CookieManager.getInstance().getCookie(url) }
            .getOrNull()
            ?.takeIf { it.isNotBlank() }
            ?.let { builder.add("Cookie", it) }
        return builder.build()
    }

    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val host = request.url.host
        val response = chain.proceed(applySaved(request, host))
        if (!isCloudflareChallenge(response)) return response

        // Background work (search, detector load, link session) never pops the
        // solver and never starts the 30-minute negative cache. A clearance
        // solved earlier was already applied by the shared cookie jar, so a
        // host solved once still works silently. This mirrors Zangetsu's
        // `searchDepth` contract, widened to every silent operation.
        if (CfClearance.silentDepth.get() > 0) return response

        val finalUrl = response.request.url
        val finalHost = finalUrl.host

        // A hand-solved clearance is fresh for 90 seconds. Retry with it once
        // instead of re-solving; never delete or overwrite it.
        if (CfClearance.freshClearance(finalHost)) {
            val freshCookie = webViewCookie(finalUrl.toString())
            if (!freshCookie.isNullOrBlank() && freshCookie.contains("cf_clearance")) {
                response.close()
                return chain.proceed(retryWith(request, finalUrl.toString(), freshCookie, finalHost))
            }
        }

        synchronized(locks.getOrPut(finalHost) { Any() }) {
            if (!cookieByHost.containsKey(finalHost)) {
                val until = failedUntil[finalHost]
                if (until != null && System.currentTimeMillis() < until) return response
                val solved = CfWebViewSolver.solve(
                    finalUrl.toString(),
                    CfClearance.solveUaFor(finalHost) ?: request.header("User-Agent"),
                )
                if (solved == null) {
                    // Only a real foreground solve failure starts the backoff.
                    failedUntil[finalHost] = System.currentTimeMillis() + 30 * 60 * 1000L
                    return response
                }
                failedUntil.remove(finalHost)
                cookieByHost[finalHost] = solved.cookie
                CfClearance.rememberSolveUa(finalHost, solved.userAgent)
                CfClearance.markSolved(finalHost)
            }
        }
        response.close()
        val cookie = cookieByHost[finalHost] ?: webViewCookie(finalUrl.toString())
        return chain.proceed(retryWith(request, finalUrl.toString(), cookie, finalHost))
    }

    private fun retryWith(
        request: Request,
        url: String,
        cookie: String?,
        host: String,
    ): Request {
        val builder = request.newBuilder().url(url)
        if (!cookie.isNullOrBlank()) {
            val existing = request.header("Cookie")
            builder.header("Cookie", if (existing.isNullOrBlank()) cookie else "$existing; $cookie")
        }
        (CfClearance.solveUaFor(host) ?: CfClearance.userAgent)?.let {
            builder.header("User-Agent", it)
        }
        return builder.build()
    }

    private fun applySaved(request: Request, host: String): Request {
        val cookie = cookieByHost[host] ?: return request
        val builder = request.newBuilder()
        val existing = request.header("Cookie")
        builder.header("Cookie", if (existing.isNullOrBlank()) cookie else "$existing; $cookie")
        (CfClearance.solveUaFor(host) ?: CfClearance.userAgent)?.let {
            builder.header("User-Agent", it)
        }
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

    private companion object {
        private val failedUntil = ConcurrentHashMap<String, Long>()
        private val locks = ConcurrentHashMap<String, Any>()
    }
}

/** Hidden/visible WebView that solves Cloudflare's JS challenge. */
object CfWebViewSolver {
    private const val TAG = "CfWebViewSolver"
    private const val REVEAL_AFTER_MS = 6_000L
    private const val SOLVE_TIMEOUT_SECONDS = 30L
    private const val CHALLENGE_PROBE_JS =
        "(function(){try{" +
            "if(document.querySelector('#challenge-stage,#challenge-form," +
            "#challenge-stage input[type=checkbox],.cf-turnstile," +
            "iframe[src*=\"challenges.cloudflare.com\"]" +
            "'))return '1';" +
            "var t=(document.body&&document.body.innerText||'').toLowerCase();" +
            "return (t.indexOf('verify you are human')>-1" +
            "||t.indexOf('are you a robot')>-1" +
            "||t.indexOf('confirm you are human')>-1)?'1':'0';" +
            "}catch(e){return '0'}})()"

    data class Result(val cookie: String, val userAgent: String)

    fun solve(url: String, preferredUserAgent: String? = null): Result? {
        val activity = com.lagradost.cloudstream3.CommonActivity.getActivity()
            ?: (CloudStreamApp.getContext() as? Activity)
        if (activity == null) {
            Log.i(TAG, "No foreground activity; cannot solve ${safeHost(url)}")
            return null
        }
        val host = safeHost(url)
        val mine = java.util.concurrent.CompletableFuture<Result?>()
        val ongoing = inFlight.putIfAbsent(host, mine)
        if (ongoing != null) {
            return try {
                ongoing.get(SOLVE_TIMEOUT_SECONDS + 5, TimeUnit.SECONDS)
            } catch (_: Exception) {
                null
            }
        }
        return try {
            val result = solveNow(activity, url, preferredUserAgent)
            mine.complete(result)
            result
        } finally {
            inFlight.remove(host, mine)
        }
    }

    private val inFlight = ConcurrentHashMap<String, java.util.concurrent.CompletableFuture<Result?>>()

    @SuppressLint("SetJavaScriptEnabled")
    private fun solveNow(
        activity: Activity,
        url: String,
        preferredUserAgent: String?,
    ): Result? {
        val latch = CountDownLatch(1)
        val result = AtomicReference<Result?>(null)
        val webViewRef = AtomicReference<WebView?>()
        val containerRef = AtomicReference<ViewGroup?>()
        val overlayRef = AtomicReference<View?>()
        val main = Handler(Looper.getMainLooper())
        val revealed = AtomicBoolean(false)
        val startedAt = android.os.SystemClock.uptimeMillis()

        fun captureIfReady() {
            runCatching { CookieManager.getInstance().flush() }
            val webView = webViewRef.get() ?: return
            val currentUrl = webView.url ?: url
            val cookie = listOfNotNull(
                runCatching { CookieManager.getInstance().getCookie(currentUrl) }.getOrNull(),
                runCatching { CookieManager.getInstance().getCookie(url) }.getOrNull(),
            ).firstOrNull { it.contains("cf_clearance") } ?: return
            val userAgent = webView.settings.userAgentString ?: ""
            if (userAgent.isNotEmpty()) {
                CfClearance.rememberSolveUa(safeHost(url), userAgent)
            }
            if (result.compareAndSet(null, Result(cookie, userAgent))) latch.countDown()
        }

        val poll = object : Runnable {
            override fun run() {
                captureIfReady()
                if (result.get() != null) return
                val elapsed = android.os.SystemClock.uptimeMillis() - startedAt
                if (!revealed.get() && elapsed > REVEAL_AFTER_MS) {
                    webViewRef.get()?.evaluateJavascript(CHALLENGE_PROBE_JS) { value ->
                        if (value != null && value.contains("1")) {
                            overlayRef.getAndSet(null)?.let { overlay ->
                                (overlay.parent as? ViewGroup)?.removeView(overlay)
                                revealed.set(true)
                            }
                        }
                    }
                }
                main.postDelayed(this, 300)
            }
        }

        main.post {
            try {
                val webView = WebView(activity)
                webViewRef.set(webView)
                webView.settings.javaScriptEnabled = true
                webView.settings.domStorageEnabled = true
                webView.settings.databaseEnabled = true
                webView.settings.mediaPlaybackRequiresUserGesture = false
                // Solve under the same UA the challenged request sent, exactly
                // like Zangetsu's per-host `solveUaFor` model. Cloudflare binds
                // cf_clearance to this string.
                val solveUa = preferredUserAgent
                    ?.trim()
                    ?.takeIf { it.isNotEmpty() }
                    ?: webView.settings.userAgentString
                        .replace("; wv", "")
                        .replace(Regex("Version/\\d+\\.\\d+ "), "")
                webView.settings.userAgentString = solveUa
                CookieManager.getInstance().setAcceptCookie(true)
                CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true)
                webView.webViewClient = object : WebViewClient() {
                    override fun onPageFinished(view: WebView?, finishedUrl: String?) {
                        captureIfReady()
                    }
                }

                val container = FrameLayout(activity)
                containerRef.set(container)
                container.addView(
                    webView,
                    FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT,
                    ),
                )
                val overlay = buildOverlay(activity)
                overlayRef.set(overlay)
                container.addView(
                    overlay,
                    FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT,
                    ),
                )
                activity.addContentView(
                    container,
                    ViewGroup.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT,
                    ),
                )
                webView.loadUrl(url)
                main.postDelayed(poll, 300)
            } catch (error: Throwable) {
                Log.w(TAG, "Could not open solver WebView", error)
                latch.countDown()
            }
        }

        val solved = latch.await(SOLVE_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        main.post {
            containerRef.getAndSet(null)?.let { container ->
                (container.parent as? ViewGroup)?.removeView(container)
                container.removeAllViews()
            }
            webViewRef.getAndSet(null)?.let { webView ->
                runCatching { webView.stopLoading() }
                runCatching { webView.destroy() }
            }
        }
        return if (solved) result.get() else null
    }

    private fun buildOverlay(activity: Activity): View {
        val text = TextView(activity).apply {
            text = "Verifying connection…"
            textSize = 16f
            setTextColor(android.graphics.Color.WHITE)
            gravity = Gravity.CENTER
            setBackgroundColor(android.graphics.Color.rgb(12, 14, 20))
        }
        return text
    }

    private fun safeHost(url: String): String =
        runCatching { android.net.Uri.parse(url).host }.getOrNull().orEmpty()
}
