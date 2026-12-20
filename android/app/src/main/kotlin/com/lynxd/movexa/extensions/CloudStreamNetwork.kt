/*
 * MOVEXA — CloudStream network layer.
 * Portions adapted from Zangetsu (Copyright (C) 2026 Krishna Vishwakarma,
 * https://github.com/Spyou/Zangetsu), distributed under GPL-3.0 as part of
 * the combined work. Modified for MOVEXA. See NOTICE.md.
 */
package com.lynxd.movexa.extensions

import android.content.Context
import android.util.Log
import okhttp3.Cookie
import okhttp3.CookieJar
import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.dnsoverhttps.DnsOverHttps
import java.net.InetAddress

/**
 * Bridges OkHttp cookies to Android's WebView CookieManager.
 *
 * CloudStream providers solve a Cloudflare challenge in a WebView and then make
 * ordinary `app.get()` calls that expect the resulting cookies (notably
 * `cf_clearance`). NiceHttp ships with no cookie jar, so without this bridge
 * those cookies are never re-sent and every later call is challenged again.
 */
class WebkitCookieJar : CookieJar {
    private val manager: android.webkit.CookieManager
        get() = android.webkit.CookieManager.getInstance()

    override fun saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
        runCatching {
            val target = url.toString()
            cookies.forEach { manager.setCookie(target, it.toString()) }
            manager.flush()
        }
    }

    override fun loadForRequest(url: HttpUrl): List<Cookie> = runCatching {
        val raw = manager.getCookie(url.toString()) ?: return emptyList()
        raw.split(";").mapNotNull { pair -> Cookie.parse(url, pair.trim()) }
    }.getOrDefault(emptyList())
}

/**
 * `cf_clearance` is bound to the exact User-Agent that solved the challenge.
 * When a request already carries that cookie, realign its UA to the UA recorded
 * for that host.
 *
 * Zangetsu keeps one persisted UA per host and only rewrites the UA on requests
 * that actually carry `cf_clearance`; MOVEXA now does the same, with the old
 * global UA kept as a fallback for data written by earlier builds.
 */
object CfClearance {
    private const val PREFS = "movexa_cloudstream"
    private const val KEY_UA = "cf_user_agent"
    private const val KEY_HOST_UA_PREFIX = "cf_user_agent."
    private const val FRESH_SOLVE_MS = 90_000L

    /** Fallback browser UA used when no solve UA is known yet. */
    const val defaultUserAgent =
        "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36"

    /**
     * Greater than zero while a background operation (search, detector load or
     * link session) is running. [CloudflareKiller] returns the challenge
     * untouched instead of opening a WebView or starting the 30-minute
     * negative cache. A host solved earlier still works silently via its
     * cookie.
     */
    val silentDepth = java.util.concurrent.atomic.AtomicInteger(0)

    /** Compatibility alias for callers written against the search-only name. */
    val searchDepth: java.util.concurrent.atomic.AtomicInteger
        get() = silentDepth

    @Volatile
    var lastSolveAtMs: Long = 0L
        private set

    private val lastSolveByHost =
        java.util.concurrent.ConcurrentHashMap<String, Long>()
    private val hostUaCache =
        java.util.concurrent.ConcurrentHashMap<String, String>()
    private val visitedAtMs =
        java.util.concurrent.ConcurrentHashMap<String, Long>()

    @Volatile
    private var cached: String? = null

    private fun prefs(): android.content.SharedPreferences? = runCatching {
        com.lagradost.cloudstream3.CloudStreamApp.getContext()
            ?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    }.getOrNull()

    var userAgent: String?
        get() {
            cached?.let { return it }
            val restored = runCatching { prefs()?.getString(KEY_UA, null) }.getOrNull()
            cached = restored
            return restored
        }
        set(value) {
            cached = value
            runCatching { prefs()?.edit()?.putString(KEY_UA, value)?.apply() }
        }

    /** The UA a host's challenge was solved with, or the global fallback. */
    fun solveUaFor(host: String?): String? {
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isEmpty()) return userAgent
        hostUaCache[key]?.let { return it }
        val stored = runCatching {
            prefs()?.getString(KEY_HOST_UA_PREFIX + key, null)
        }.getOrNull()
        if (!stored.isNullOrBlank()) {
            hostUaCache[key] = stored
            return stored
        }
        return userAgent
    }

    /**
     * Persists the UA a challenge was solved with. The global value is updated
     * too, so plugins that read the old field (and cached data from previous
     * builds) keep working.
     */
    fun rememberSolveUa(host: String?, ua: String?) {
        val agent = ua?.trim().orEmpty()
        if (agent.isEmpty()) return
        userAgent = agent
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

    /** Marks a real (foreground or hand-solved) clearance as fresh. */
    fun markSolved(host: String?) {
        val now = System.currentTimeMillis()
        lastSolveAtMs = now
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isNotEmpty()) {
            lastSolveByHost[key] = now
            visitedAtMs[key] = android.os.SystemClock.elapsedRealtime()
        }
    }

    /** Records a source-browser visit for this host (login/challenge screen). */
    fun markVisited(host: String?) {
        val key = host?.trim()?.lowercase().orEmpty()
        if (key.isNotEmpty()) {
            visitedAtMs[key] = android.os.SystemClock.elapsedRealtime()
        }
    }

    /** True while a hand/foreground solve is too fresh to overwrite. */
    fun freshClearance(host: String?): Boolean {
        val key = host?.trim()?.lowercase().orEmpty()
        val at = if (key.isNotEmpty()) lastSolveByHost[key] else null
        val stamp = at ?: lastSolveAtMs
        return stamp > 0L && System.currentTimeMillis() - stamp < FRESH_SOLVE_MS
    }

    val interceptor = Interceptor { chain ->
        val request = chain.request()
        val cookie = request.header("Cookie")
        if (cookie != null && cookie.contains("cf_clearance")) {
            val agent = solveUaFor(request.url.host) ?: userAgent
            if (agent != null) {
                chain.proceed(request.newBuilder().header("User-Agent", agent).build())
            } else {
                chain.proceed(request)
            }
        } else {
            chain.proceed(request)
        }
    }
}

/**
 * Shared CloudStream network wiring: WebView cookie jar, CF UA alignment and a
 * DNS-over-HTTPS resolver with hard-coded bootstrap IPs. The bootstrap IPs are
 * essential — resolving the DoH endpoint through a blocked/poisoned ISP DNS
 * would defeat the purpose.
 */
object CloudStreamNetwork {
    private const val TAG = "CloudStreamNetwork"

    fun configure(context: Context) {
        runCatching {
            val base = com.lagradost.cloudstream3.app.baseClient.newBuilder()
                .cookieJar(WebkitCookieJar())
                .addNetworkInterceptor(CfClearance.interceptor)
                // Solves Cloudflare's JS challenge for plugins that do not
                // bring their own killer, reusing the shared WebView cookies.
                // An APPLICATION interceptor: on a challenge it closes the
                // response and calls proceed() again, which OkHttp only allows
                // outside the network-interceptor chain (network interceptors
                // must proceed exactly once).
                .addInterceptor(
                    com.lagradost.cloudstream3.network.CloudflareKiller(),
                )
                // Captures HLS master manifests fetched by plugins so child
                // variants can be collapsed back to the master (keeps audio).
                .addInterceptor(
                    com.lynxd.movexa.extensions.CloudStreamHlsFilter.responseCacheInterceptor,
                )

            val bootstrap = listOf(
                "1.1.1.1",
                "1.0.0.1",
                "8.8.8.8",
                "8.8.4.4",
                "9.9.9.9",
            ).mapNotNull { address ->
                runCatching { InetAddress.getByName(address) }.getOrNull()
            }
            val doh = DnsOverHttps.Builder()
                .client(OkHttpClient())
                .url("https://cloudflare-dns.com/dns-query".toHttpUrl())
                .bootstrapDnsHosts(bootstrap)
                .build()
            base.dns(doh)

            val client = base.build()
            com.lagradost.cloudstream3.app.baseClient = client
            com.lagradost.cloudstream3.insecureApp.baseClient = client
            Log.i(TAG, "CloudStream client uses cookie jar + DoH (${bootstrap.size} bootstrap hosts)")
        }.onFailure { error ->
            Log.w(TAG, "CloudStream network setup failed; keeping default DNS", error)
        }
    }
}
