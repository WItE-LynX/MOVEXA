package com.lynxd.movexa.aniyomi

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.util.Log
import androidx.appcompat.app.AppCompatActivity
import androidx.preference.PreferenceFragmentCompat

import com.lynxd.movexa.R

/**
 * Hosts an Aniyomi extension's own `androidx.preference` screen.
 *
 * Aniyomi sources implement `ConfigurableAnimeSource.setupPreferenceScreen`
 * with ordinary preference widgets (domains, quality, accounts). The list is
 * built lazily so the activity can show its title even while the extension is
 * still being read on the extension thread.
 */
class AniyomiSettingsActivity : AppCompatActivity() {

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
                    AniyomiSettingsFragment.newInstance(provider),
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
            Intent(context, AniyomiSettingsActivity::class.java)
                .putExtra(EXTRA_PROVIDER, provider)
                .putExtra(EXTRA_TITLE, title)
    }
}

class AniyomiSettingsFragment : PreferenceFragmentCompat() {

    override fun onCreatePreferences(savedInstanceState: Bundle?, rootKey: String?) {
        val provider = arguments?.getString(ARG_PROVIDER) ?: return
        val source = AniyomiHost.configurableSource(provider)
        if (source == null) {
            // The extension was not loaded yet (or has no settings screen).
            activity?.finish()
            return
        }
        val screen = preferenceManager.createPreferenceScreen(requireContext())
        setPreferenceScreen(screen)
        try {
            source.setupPreferenceScreen(screen)
        } catch (error: Throwable) {
            Log.e(TAG, "Aniyomi settings screen failed for $provider", error)
            activity?.finish()
        }
    }

    companion object {
        private const val TAG = "AniyomiSettings"
        private const val ARG_PROVIDER = "provider"

        fun newInstance(provider: String): AniyomiSettingsFragment =
            AniyomiSettingsFragment().apply {
                arguments = Bundle().apply { putString(ARG_PROVIDER, provider) }
            }
    }
}
