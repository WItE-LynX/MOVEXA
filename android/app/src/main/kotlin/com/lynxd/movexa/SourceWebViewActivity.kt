package com.lynxd.movexa

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.appcompat.app.AppCompatActivity
import com.lynxd.movexa.extensions.CfClearance
import com.lynxd.movexa.mihon.MihonCloudflare
import com.lynxd.movexa.mihon.MihonRuntime

/**
 * Visible browser used for a source's Cloudflare challenge or sign-in page.
 *
 * Cookies land in the process-wide [CookieManager], which both extension
 * hosts already share with their OkHttp clients. [EXTRA_USER_AGENT] pins the
 * browser UA to the exact string the extension sends: Cloudflare binds
 * `cf_clearance` to the UA, so a default WebView UA would be rejected the
 * moment the extension retries.
 */
class SourceWebViewActivity : AppCompatActivity() {

    private var webView: WebView? = null
    private var stayOpen = false
    private var isMihon = false
    private var siteHost = ""
    private var solved = false
    private val handler = Handler(Looper.getMainLooper())

    /**
     * `cf_clearance` can appear a moment after `onPageFinished` (the challenge
     * JS may still be running), so poll the shared cookie store while the
     * screen is alive and close as soon as it lands.
     */
    private val cookiePoll = object : Runnable {
        override fun run() {
            if (solved || isFinishing || isDestroyed) return
            maybeFinishIfSolved()
            if (!solved) handler.postDelayed(this, 500L)
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val url = intent.getStringExtra(EXTRA_URL)?.takeIf { it.isNotBlank() }
        if (url == null) {
            finish()
            return
        }
        stayOpen = intent.getBooleanExtra(EXTRA_STAY_OPEN, false)
        isMihon = intent.getStringExtra(EXTRA_PROVIDER)
            ?.let { it.startsWith("mihon:") || it.startsWith("aniyomi:") } == true
        siteHost = runCatching { Uri.parse(url).host }.getOrNull().orEmpty()

        supportActionBar?.setDisplayHomeAsUpEnabled(true)
        supportActionBar?.title = intent.getStringExtra(EXTRA_TITLE)
            ?.takeIf { it.isNotBlank() }
            ?: getString(R.string.app_name)

        val view = WebView(this)
        webView = view
        setContentView(view)

        val cookies = CookieManager.getInstance()
        cookies.setAcceptCookie(true)
        cookies.setAcceptThirdPartyCookies(view, true)

        // Solve under the exact UA the challenged request used. Cloudflare
        // binds cf_clearance to this string; a default WebView UA would be
        // rejected the moment the extension retried.
        val requestedAgent = intent.getStringExtra(EXTRA_USER_AGENT)
            ?.takeIf { it.isNotBlank() }
        val solveAgent = requestedAgent ?: if (isMihon) {
            MihonCloudflare.solveUaFor(siteHost) ?: MihonRuntime.USER_AGENT
        } else {
            CfClearance.solveUaFor(siteHost) ?: CfClearance.defaultUserAgent
        }

        view.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            javaScriptCanOpenWindowsAutomatically = true
            mediaPlaybackRequiresUserGesture = false
            mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            userAgentString = solveAgent
        }

        view.webChromeClient = WebChromeClient()
        view.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(
                view: WebView,
                request: WebResourceRequest,
            ): Boolean {
                val target = request.url
                val scheme = target.scheme?.lowercase()
                if (scheme == "http" || scheme == "https") return false
                return runCatching {
                    startActivity(Intent(Intent.ACTION_VIEW, target))
                    true
                }.getOrDefault(false)
            }

            override fun onPageFinished(view: WebView, finishedUrl: String) {
                // Persist challenge/login cookies before the user leaves.
                runCatching { CookieManager.getInstance().flush() }
                maybeFinishIfSolved()
                super.onPageFinished(view, finishedUrl)
            }
        }
        view.loadUrl(url)
        handler.postDelayed(cookiePoll, 700L)
    }

    /** Publishes the WebView's actual UA and closes once clearance is present. */
    private fun maybeFinishIfSolved() {
        val view = webView ?: return
        val userAgent = view.settings.userAgentString
        if (userAgent.isNotBlank()) {
            if (isMihon) {
                MihonCloudflare.rememberSolveUa(siteHost, userAgent)
                MihonCloudflare.markVisited(siteHost)
            } else {
                CfClearance.rememberSolveUa(siteHost, userAgent)
                CfClearance.markVisited(siteHost)
            }
        }
        val cookie = runCatching {
            CookieManager.getInstance().getCookie(view.url ?: siteHost)
        }.getOrNull().orEmpty()
        if (!cookie.contains("cf_clearance")) return

        if (isMihon) {
            MihonCloudflare.markSolved(siteHost)
        } else {
            CfClearance.markSolved(siteHost)
        }
        // A login screen is the viewer's to close; a challenge screen is done
        // the moment Cloudflare passes. Stop polling either way so a solved
        // cookie is not re-published on every tick.
        solved = true
        runCatching { CookieManager.getInstance().flush() }
        setResult(RESULT_OK)
        if (stayOpen) return
        finish()
    }

    override fun onBackPressed() {
        val view = webView
        if (view != null && view.canGoBack()) {
            view.goBack()
        } else {
            super.onBackPressed()
        }
    }

    override fun onSupportNavigateUp(): Boolean {
        finish()
        return true
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        webView?.let { view ->
            view.stopLoading()
            view.destroy()
        }
        webView = null
        super.onDestroy()
    }

    companion object {
        private const val EXTRA_URL = "url"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_USER_AGENT = "userAgent"
        private const val EXTRA_PROVIDER = "provider"
        private const val EXTRA_STAY_OPEN = "stayOpen"

        fun intent(
            context: Context,
            url: String,
            title: String,
            userAgent: String?,
            provider: String? = null,
            stayOpen: Boolean = false,
        ): Intent = Intent(context, SourceWebViewActivity::class.java)
            .putExtra(EXTRA_URL, url)
            .putExtra(EXTRA_TITLE, title)
            .putExtra(EXTRA_USER_AGENT, userAgent)
            .putExtra(EXTRA_PROVIDER, provider)
            .putExtra(EXTRA_STAY_OPEN, stayOpen)
    }
}
