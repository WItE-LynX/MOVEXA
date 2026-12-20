package com.lynxd.movexa.mihon

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.util.Log
import androidx.appcompat.app.AppCompatActivity
import androidx.preference.PreferenceFragmentCompat

import com.lynxd.movexa.R

/**
 * Hosts a Mihon extension's own `androidx.preference` screen.
 *
 * Keiyoushi sources implement `ConfigurableSource.setupPreferenceScreen` with
 * ordinary `androidx.preference` widgets (domains, languages, quality, hosts).
 * The list is built lazily in [MihonSettingsFragment] so the activity can show
 * its action bar/title immediately, even if the extension is still being read
 * on the extension thread.
 */
class MihonSettingsActivity : AppCompatActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val provider = intent.getStringExtra(EXTRA_PROVIDER)
        if (provider.isNullOrBlank()) {
            finish()
            return
        }
        supportActionBar?.setDisplayHomeAsUpEnabled(true)
        supportActionBar?.title = intent.getStringExtra(EXTRA_TITLE)
            ?.takeIf { it.isNotBlank() }
            ?: getString(R.string.app_name)

        if (savedInstanceState == null) {
            supportFragmentManager.beginTransaction()
                .replace(
                    android.R.id.content,
                    MihonSettingsFragment.newInstance(provider),
                )
                .commit()
        }
    }

    override fun onSupportNavigateUp(): Boolean {
        finish()
        return true
    }

    companion object {
        private const val EXTRA_PROVIDER = "provider"
        private const val EXTRA_TITLE = "title"

        fun intent(context: Context, provider: String, title: String?): Intent =
            Intent(context, MihonSettingsActivity::class.java)
                .putExtra(EXTRA_PROVIDER, provider)
                .putExtra(EXTRA_TITLE, title)
    }
}

class MihonSettingsFragment : PreferenceFragmentCompat() {

    override fun onCreatePreferences(savedInstanceState: Bundle?, rootKey: String?) {
        val provider = arguments?.getString(ARG_PROVIDER) ?: return
        val source = MihonHost.configurableSource(provider)
        if (source == null) {
            // The extension was not loaded yet (or has no settings screen).
            // Dart falls back to MOVEXA's local per-source preferences.
            activity?.finish()
            return
        }
        val screen = preferenceManager.createPreferenceScreen(requireContext())
        setPreferenceScreen(screen)
        try {
            source.setupPreferenceScreen(screen)
        } catch (error: Throwable) {
            Log.e(TAG, "Settings screen failed for $provider", error)
            activity?.finish()
        }
    }

    companion object {
        private const val TAG = "MihonSettings"
        private const val ARG_PROVIDER = "provider"

        fun newInstance(provider: String): MihonSettingsFragment =
            MihonSettingsFragment().apply {
                arguments = Bundle().apply { putString(ARG_PROVIDER, provider) }
            }
    }
}
