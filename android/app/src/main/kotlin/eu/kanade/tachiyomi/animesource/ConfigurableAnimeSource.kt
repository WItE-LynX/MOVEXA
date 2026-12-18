package eu.kanade.tachiyomi.animesource

import android.app.Application
import android.content.Context
import android.content.SharedPreferences
import androidx.preference.PreferenceScreen
import uy.kohesive.injekt.Injekt
import uy.kohesive.injekt.api.get

/**
 * A interface to add user preferences to the source.
 */
interface ConfigurableAnimeSource {

    /**
     * Gets instance of [SharedPreferences] scoped to the specific source.
     *
     * @since extensions-lib 14
     */
    fun getSourcePreferences(): SharedPreferences {
        val context = Injekt.get<Application>()
        val id = (this as AnimeSource).id
        return context.getSharedPreferences("source_$id", Context.MODE_PRIVATE)
    }

    /**
     * Implementations must override this method to add the user preferences.
     */
    fun setupPreferenceScreen(screen: PreferenceScreen)
}
