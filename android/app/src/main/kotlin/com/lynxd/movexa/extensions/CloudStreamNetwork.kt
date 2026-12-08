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
 * `cf_clearance` is bound to the User-Agent that solved the challenge. When a
 * request already carries that cookie, realign its UA to the WebView's UA.
 */
object CfClearance {
    private const val PREFS = "movexa_cloudstream"
    private const val KEY_UA = "cf_user_agent"

    /**
     * Greater than zero while provider searches are running. The WebView
     * challenge solver stays silent during search (it fans out over many
     * sources); a host solved on play still searches silently via its cookie.
     */
    val searchDepth = java.util.concurrent.atomic.AtomicInteger(0)

    @Volatile
    private var cached: String? = null

    var userAgent: String?
        get() {
            cached?.let { return it }
            val restored = runCatching {
                com.lagradost.cloudstream3.CloudStreamApp.getContext()
                    ?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    ?.getString(KEY_UA, null)
            }.getOrNull()
            cached = restored
            return restored
        }
        set(value) {
            cached = value
            runCatching {
                com.lagradost.cloudstream3.CloudStreamApp.getContext()
                    ?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    ?.edit()?.putString(KEY_UA, value)?.apply()
            }
        }

    val interceptor = Interceptor { chain ->
        val request = chain.request()
        val agent = userAgent
        val cookie = request.header("Cookie")
        if (agent != null && cookie != null && cookie.contains("cf_clearance")) {
            chain.proceed(request.newBuilder().header("User-Agent", agent).build())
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
