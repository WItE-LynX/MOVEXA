package com.lynxd.movexa.mihon

import android.annotation.SuppressLint
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.webkit.CookieManager
import android.webkit.WebView
import android.webkit.WebViewClient
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

/**
 * Cloudflare clearance state shared by the Mihon host and the visible source
 * browser. `cf_clearance` is bound to the exact User-Agent that solved it, so
 * the UA is persisted per host and replayed only on requests that already
 * carry the cookie.
 *
 * A silent depth (searches, detector loads, page reads) suppresses the hidden
 * solver entirely; the caller simply sees the challenge response. A foreground
 * solve failure is the only thing that should ever stop later attempts.
 */
object MihonCloudflare {
    private const val PREFS = "movexa_mihon"
    private const val KEY_UA = "cf_user_agent_mihon"
    private const val KEY_HOST_UA_PREFIX = "cf_user_agent_mihon."
    private const val FRESH_SOLVE_MS = 90_000L
    private const val SOLVE_TIMEOUT_MS = 12_000L

    val silentDepth = AtomicInteger(0)

    @Volatile
    var lastSolveAtMs: Long = 0L
        private set

    private val lastSolveByHost = ConcurrentHashMap<String, Long>()
    private val visitedAtMs = ConcurrentHashMap<String, Long>()
    private val hostUaCache = ConcurrentHashMap<String, String>()

    private fun prefs(): android.content.SharedPreferences? = runCatching {
        MihonRuntime.context().getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    }.getOrNull()

    fun solveUaFor(host: String?): String? {
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isEmpty()) return MihonRuntime.USER_AGENT
        hostUaCache[key]?.let { return it }
        val stored = runCatching {
            prefs()?.getString(KEY_HOST_UA_PREFIX + key, null)
        }.getOrNull()
        if (!stored.isNullOrBlank()) {
            hostUaCache[key] = stored
            return stored
        }
        return runCatching { prefs()?.getString(KEY_UA, null) }.getOrNull()
            ?: MihonRuntime.USER_AGENT
    }

    fun rememberSolveUa(host: String?, ua: String?) {
        val agent = ua?.trim().orEmpty()
        if (agent.isEmpty()) return
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isEmpty()) return
        hostUaCache[key] = agent
        runCatching {
            prefs()?.edit()
                ?.putString(KEY_HOST_UA_PREFIX + key, agent)
                ?.putString(KEY_UA, agent)
                ?.apply()
        }
    }

    fun markSolved(host: String?) {
        val now = System.currentTimeMillis()
        lastSolveAtMs = now
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isNotEmpty()) {
            lastSolveByHost[key] = now
            visitedAtMs[key] = SystemClock.elapsedRealtime()
        }
    }

    fun markVisited(host: String?) {
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isNotEmpty()) {
            visitedAtMs[key] = SystemClock.elapsedRealtime()
        }
    }

    fun freshClearance(host: String?): Boolean {
        val key = host?.trim()?.lowercase().orEmpty()
        val at = if (key.isNotEmpty()) lastSolveByHost[key] else null
        val stamp = at ?: lastSolveAtMs
        return stamp > 0L && System.currentTimeMillis() - stamp < FRESH_SOLVE_MS
    }

    data class Solved(val cookie: String, val userAgent: String)

    /**
     * Headless 12s solve, then returns null so the interceptor can throw
     * [eu.kanade.tachiyomi.network.interceptor.CloudflareRequiredException].
     * Never called while [silentDepth] is positive.
     */
    fun solve(url: String, preferredUserAgent: String?): Solved? {
        val context = runCatching { MihonRuntime.webViewContext() }.getOrNull()
            ?: return null
        val host = runCatching { android.net.Uri.parse(url).host }.getOrNull().orEmpty()
        val latch = CountDownLatch(1)
        val solved = AtomicReference<Solved?>(null)
        val finished = AtomicBoolean(false)
        val webViewRef = AtomicReference<WebView?>()
        val main = Handler(Looper.getMainLooper())
        val startedAt = SystemClock.uptimeMillis()

        fun capture() {
            val web = webViewRef.get() ?: return
            val cookie = runCatching {
                CookieManager.getInstance().getCookie(web.url ?: url)
            }.getOrNull().orEmpty()
            if (!cookie.contains("cf_clearance")) return
            val agent = web.settings.userAgentString
            if (agent.isNotBlank()) rememberSolveUa(host, agent)
            markSolved(host)
            runCatching { CookieManager.getInstance().flush() }
            if (finished.compareAndSet(false, true)) {
                solved.set(Solved(cookie, agent.ifBlank { MihonRuntime.USER_AGENT }))
                latch.countDown()
            }
        }

        val poll = object : Runnable {
            override fun run() {
                if (finished.get()) return
                capture()
                if (finished.get()) return
                if (SystemClock.uptimeMillis() - startedAt >= SOLVE_TIMEOUT_MS) {
                    if (finished.compareAndSet(false, true)) latch.countDown()
                    return
                }
                main.postDelayed(this, 300L)
            }
        }

        main.post {
            try {
                val web = WebView(context)
                webViewRef.set(web)
                web.settings.javaScriptEnabled = true
                web.settings.domStorageEnabled = true
                web.settings.databaseEnabled = true
                web.settings.mediaPlaybackRequiresUserGesture = false
                web.settings.userAgentString = preferredUserAgent
                    ?.trim()
                    ?.takeIf { it.isNotEmpty() }
                    ?: solveUaFor(host)
                CookieManager.getInstance().setAcceptCookie(true)
                CookieManager.getInstance().setAcceptThirdPartyCookies(web, true)
                web.webViewClient = object : WebViewClient() {
                    override fun onPageFinished(view: WebView?, finishedUrl: String?) {
                        capture()
                    }
                }
                web.loadUrl(url)
                main.postDelayed(poll, 300L)
            } catch (_: Throwable) {
                if (finished.compareAndSet(false, true)) latch.countDown()
            }
        }

        val ok = runCatching { latch.await(SOLVE_TIMEOUT_MS + 2_000L, TimeUnit.MILLISECONDS) }
            .getOrDefault(false)
        if (!ok && finished.compareAndSet(false, true)) {
            // timed out
        }
        main.post {
            webViewRef.getAndSet(null)?.let { web ->
                runCatching { web.stopLoading() }
                runCatching { web.destroy() }
            }
        }
        return if (ok) solved.get() else null
    }
}
