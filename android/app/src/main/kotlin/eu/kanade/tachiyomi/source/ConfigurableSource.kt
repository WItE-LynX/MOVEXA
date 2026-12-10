package eu.kanade.tachiyomi.source

import androidx.preference.PreferenceScreen

/** Sources that expose a preferences screen inside the host app. */
@Suppress("UNUSED")
interface ConfigurableSource {

    fun setupPreferenceScreen(screen: PreferenceScreen)
}
