package com.lynxd.movexa

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.webkit.CookieManager
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.appcompat.app.AppCompatActivity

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

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val url = intent.getStringExtra(EXTRA_URL)?.takeIf { it.isNotBlank() }
        if (url == null) {
            finish()
            return
        }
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

        view.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            javaScriptCanOpenWindowsAutomatically = true
            mediaPlaybackRequiresUserGesture = false
            mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            intent.getStringExtra(EXTRA_USER_AGENT)
                ?.takeIf { it.isNotBlank() }
                ?.let { userAgentString = it }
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
                super.onPageFinished(view, finishedUrl)
            }
        }
        view.loadUrl(url)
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

        fun intent(
            context: Context,
            url: String,
            title: String,
            userAgent: String?,
        ): Intent = Intent(context, SourceWebViewActivity::class.java)
            .putExtra(EXTRA_URL, url)
            .putExtra(EXTRA_TITLE, title)
            .putExtra(EXTRA_USER_AGENT, userAgent)
    }
}
