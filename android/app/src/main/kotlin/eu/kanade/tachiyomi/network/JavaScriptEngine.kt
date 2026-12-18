package eu.kanade.tachiyomi.network

import android.annotation.SuppressLint
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.webkit.WebView
import android.webkit.WebViewClient
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import org.json.JSONTokener
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * Util for evaluating JavaScript in sources.
 *
 * Extensions use this for site-specific obfuscation. A throwaway WebView is
 * created on the main thread for each evaluation and destroyed afterwards so
 * no page state or timers leak between calls.
 */
class JavaScriptEngine(private val context: Context) {

    /**
     * Evaluate arbitrary JavaScript code and get the result as a primitive type
     * (e.g., String, Int).
     *
     * @since extensions-lib 14
     * @param script JavaScript to execute.
     * @return Result of JavaScript code as a primitive type.
     */
    @SuppressLint("SetJavaScriptEnabled")
    suspend fun <T> evaluate(script: String): T = withContext(Dispatchers.Main) {
        suspendCancellableCoroutine { continuation ->
            val webView = WebView(context)
            var settled = false

            fun finish(error: Throwable? = null, raw: String? = null) {
                if (settled) return
                settled = true
                runCatching { webView.stopLoading() }
                runCatching { webView.destroy() }
                if (!continuation.isActive) return
                if (error != null) {
                    continuation.resumeWithException(error)
                    return@finish
                }
                try {
                    @Suppress("UNCHECKED_CAST")
                    continuation.resume(parse(raw) as T)
                } catch (parseError: Throwable) {
                    continuation.resumeWithException(parseError)
                }
            }

            webView.settings.javaScriptEnabled = true
            webView.settings.domStorageEnabled = true
            webView.webViewClient = object : WebViewClient() {
                override fun onPageFinished(view: WebView?, url: String?) {
                    view?.evaluateJavascript(script) { result -> finish(raw = result) }
                }

                override fun onReceivedError(
                    view: WebView?,
                    errorCode: Int,
                    description: String?,
                    failingUrl: String?,
                ) {
                    finish(IllegalStateException(description ?: "WebView error $errorCode"))
                }
            }
            continuation.invokeOnCancellation {
                Handler(Looper.getMainLooper()).post {
                    runCatching { webView.stopLoading() }
                    runCatching { webView.destroy() }
                }
            }
            webView.loadDataWithBaseURL(
                "https://localhost/",
                "<html><body></body></html>",
                "text/html",
                "UTF-8",
                null,
            )
        }
    }

    private fun parse(raw: String?): Any? {
        if (raw == null || raw == "null") return null
        return JSONTokener(raw).nextValue()
    }
}
