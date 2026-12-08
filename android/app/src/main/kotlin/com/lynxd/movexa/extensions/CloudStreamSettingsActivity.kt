package com.lynxd.movexa.extensions

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.FrameLayout
import androidx.appcompat.app.AppCompatActivity
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentManager

/**
 * Transparent host for a CloudStream plugin's own settings/setup UI.
 *
 * Plugins cast the settings context to AppCompatActivity and show a Material
 * BottomSheet, Compose screen or AlertDialog. MainActivity is now AppCompat too,
 * but this dedicated Material-themed activity keeps plugin dialogs independent
 * of Flutter's window and gives them the Material attributes they expect.
 */
class CloudStreamSettingsActivity : AppCompatActivity() {
    private var dialogTookFocus = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val providerName = intent.getStringExtra(EXTRA_PROVIDER)
        if (providerName.isNullOrBlank()) {
            finish()
            return
        }
        setContentView(FrameLayout(this))

        if (savedInstanceState == null) {
            supportFragmentManager.registerFragmentLifecycleCallbacks(
                object : FragmentManager.FragmentLifecycleCallbacks() {
                    override fun onFragmentViewDestroyed(
                        fm: FragmentManager,
                        f: Fragment,
                    ) {
                        if (fm.fragments.isEmpty()) finish()
                    }
                },
                false,
            )
            val shown = CloudStreamHost.openSettings(providerName, this)
            if (!shown) finish()
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) {
            dialogTookFocus = true
            return
        }
        if (dialogTookFocus && supportFragmentManager.fragments.isEmpty()) finish()
    }

    companion object {
        private const val EXTRA_PROVIDER = "provider"

        fun intent(context: Context, providerName: String): Intent =
            Intent(context, CloudStreamSettingsActivity::class.java)
                .putExtra(EXTRA_PROVIDER, providerName)
    }
}
