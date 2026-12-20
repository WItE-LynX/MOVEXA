package com.lynxd.movexa.mihon

import android.app.Activity
import android.app.Application
import android.content.Context
import android.webkit.CookieManager
import eu.kanade.tachiyomi.AppInfo
import eu.kanade.tachiyomi.network.NetworkHelper
import eu.kanade.tachiyomi.network.interceptor.CloudflareInterceptor
import eu.kanade.tachiyomi.network.interceptor.CloudflareUaInterceptor
import eu.kanade.tachiyomi.network.interceptor.UncaughtExceptionInterceptor
import eu.kanade.tachiyomi.network.interceptor.UserAgentInterceptor
import kotlinx.serialization.json.Json
import kotlinx.serialization.protobuf.ProtoBuf
import okhttp3.Cookie
import okhttp3.CookieJar
import okhttp3.HttpUrl
import okhttp3.OkHttpClient
import uy.kohesive.injekt.Injekt
import uy.kohesive.injekt.api.addSingleton
import java.util.concurrent.TimeUnit

/**
 * Process-wide services required by Mihon extension APKs.
 *
 * Extensions are compiled against the Mihon runtime but bundle none of it, so
 * this object supplies the HTTP client, cookie jar, app info and the
 * [NetworkHelper] instance returned by `HttpSource.getNetwork()`.
 */
object MihonRuntime {

    /**
     * Browser-like UA shared by extension requests and the Cloudflare/login
     * WebView. Cloudflare binds `cf_clearance` to this exact string, so both
     * paths must send the same value.
     */
    const val USER_AGENT =
        "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36"

    @Volatile
    private var appContext: Context? = null

    @Volatile
    private var activityRef: java.lang.ref.WeakReference<Activity>? = null

    @Volatile
    private var injektReady = false

    val client: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .cookieJar(WebViewCookieJar)
            // ext-lib 1.6 sources refuse to build a client unless these three
            // are present on the default client by simple name.
            .addInterceptor(UncaughtExceptionInterceptor())
            .addInterceptor(UserAgentInterceptor())
            .addInterceptor(CloudflareInterceptor())
            // Runs after the cookie jar attached cf_clearance, so only those
            // requests get the per-host solving UA (Cloudflare binds the cookie
            // to it). Non-Cloudflare traffic keeps its own UA.
            .addNetworkInterceptor(CloudflareUaInterceptor())
            .connectTimeout(30, TimeUnit.SECONDS)
            .readTimeout(60, TimeUnit.SECONDS)
            .writeTimeout(60, TimeUnit.SECONDS)
            .followRedirects(true)
            .followSslRedirects(true)
            .build()
    }

    @Synchronized
    fun init(context: Context) {
        val application = context.applicationContext as? Application
            ?: context as? Application
            ?: throw IllegalStateException("Mihon requires an Application context")
        appContext = application
        NetworkHelper.instance = NetworkHelper(client)
        if (!injektReady) {
            // Mihon exposes these through Injekt to every extension. Requests
            // are typed, so register the exact public types (not e.g. the
            // ProtoBuf.Companion subtype) with the same configuration Mihon
            // itself provides.
            Injekt.addSingleton<Application>(application)
            Injekt.addSingleton<Context>(application)
            Injekt.addSingleton<Json>(
                Json {
                    ignoreUnknownKeys = true
                    explicitNulls = false
                },
            )
            Injekt.addSingleton<ProtoBuf>(ProtoBuf)
            injektReady = true
        }
        runCatching {
            val info = context.packageManager.getPackageInfo(context.packageName, 0)
            AppInfo.versionName = info.versionName ?: "0.1.0"
            @Suppress("DEPRECATION")
            AppInfo.versionCode = info.versionCode
        }
        runCatching { CookieManager.getInstance() }
    }

    fun context(): Context =
        appContext ?: throw IllegalStateException("Mihon host is not initialised")

    /** The live activity, used only to host a headless challenge WebView. */
    fun setActivity(activity: Activity?) {
        activityRef = activity?.let { java.lang.ref.WeakReference(it) }
    }

    fun webViewContext(): Context = activityRef?.get() ?: context()

    /** Shares cookies with the system WebView so login/challenge flows agree. */
    private object WebViewCookieJar : CookieJar {
        override fun loadForRequest(url: HttpUrl): List<Cookie> {
            val raw = runCatching {
                CookieManager.getInstance().getCookie(url.toString())
            }.getOrNull().orEmpty()
            if (raw.isBlank()) return emptyList()
            return raw.split(';').mapNotNull { part ->
                Cookie.parse(url, part.trim())
            }
        }

        override fun saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
            if (cookies.isEmpty()) return
            runCatching {
                val manager = CookieManager.getInstance()
                for (cookie in cookies) {
                    manager.setCookie(url.toString(), cookie.toString())
                }
            }
        }
    }
}
