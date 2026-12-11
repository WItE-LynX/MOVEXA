package com.lynxd.movexa.extensions

import android.content.Context
import android.util.Log

/**
 * Stops the phisher98-style Cloudflare helper that ships *inside* an extension
 * from opening its own interactive "Verifying…" dialog.
 *
 * AnimePahe (and siblings) carry a self-contained CF system in the `.cs3`
 * plugin (`com.phisher98.cf` / `com.phisher98.animepahe.cf`). It never calls
 * the host's solver; on a challenge it shows `CfWebViewDialog` on top of the
 * catalogue scan. Those helpers read ordinary DataStore keys from the shared
 * `cloudstream3` preferences, so the host seeds the silent defaults once.
 *
 * Values are JSON encoded exactly like `CloudStreamApp.setKey()` writes them.
 * Seeding only keys that are absent keeps an explicit change made in an
 * extension's own settings screen authoritative.
 */
object CloudflarePopupGuard {
    private const val TAG = "CloudflarePopupGuard"
    private const val PREFS = "cloudstream3"

    /** `"1"` disables the helper's unattended challenge dialog. */
    private const val POPUP_HIDDEN = "CF_POPUP_HIDDEN"

    /** `"1"` stops the helper ticking challenges in hidden WebViews. */
    private const val AUTO_TICK_OFF = "CF_AUTO_TICK_OFF"

    /** AnimePahe's own "show WebView" switch. */
    private const val ANIMEPAHE_WEBVIEW = "ANIMEPAHE_CF_WEBVIEW_ENABLED"

    /** AnimePahe's hidden 1×1 WebView solver switch. */
    private const val ANIMEPAHE_SILENT = "ANIMEPAHE_CF_SILENT_ENABLED"

    fun install(context: Context) {
        runCatching {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val editor = prefs.edit()
            var changed = false

            fun seed(key: String, value: String) {
                if (!prefs.contains(key)) {
                    editor.putString(key, value)
                    changed = true
                }
            }

            // Seeded here so background searches fail quietly; a foreground
            // solve still happens through the app's own "Solve Cloudflare"
            // chip and `SourceWebViewActivity`.
            seed(POPUP_HIDDEN, "\"1\"")
            seed(AUTO_TICK_OFF, "\"1\"")
            seed(ANIMEPAHE_WEBVIEW, "false")
            seed(ANIMEPAHE_SILENT, "false")

            if (changed) {
                editor.apply()
                Log.i(TAG, "Seeded silent Cloudflare defaults for extension popups")
            }
        }.onFailure { error ->
            Log.w(TAG, "Could not seed Cloudflare popup defaults", error)
        }
    }
}
