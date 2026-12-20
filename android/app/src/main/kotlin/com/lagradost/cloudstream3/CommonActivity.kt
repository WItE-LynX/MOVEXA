package com.lagradost.cloudstream3

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.widget.Toast

/**
 * Minimal replacement for CloudStream's activity singleton.
 *
 * Extensions use `CommonActivity.activity` for `runOnUiThread` and
 * `showToast(...)` while scraping. MOVEXA sets the current activity from
 * [com.lynxd.movexa.MainActivity].
 */
object CommonActivity {
    @Volatile
    private var currentActivity: Activity? = null

    fun getActivity(): Activity? = currentActivity

    fun setActivityInstance(activity: Activity?) {
        currentActivity = activity
    }

    fun showToast(message: String?, duration: Int? = null) {
        val text = message ?: return
        Handler(Looper.getMainLooper()).post {
            val context = currentActivity ?: CloudStreamApp.getContext() ?: return@post
            Toast.makeText(context, text, duration ?: Toast.LENGTH_SHORT).show()
        }
    }
}
