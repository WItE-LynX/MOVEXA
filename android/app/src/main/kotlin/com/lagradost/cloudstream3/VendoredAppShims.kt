package com.lagradost.cloudstream3

import android.content.Context
import com.lagradost.cloudstream3.utils.DataStore
import com.lagradost.cloudstream3.utils.Event

/**
 * Clean-room shims for CloudStream app-module classes that many `.cs3`
 * extensions reference but the API library does not ship.
 *
 * Additive: nothing else in MOVEXA depends on these; they only let plugins that
 * were previously failing on `NoClassDefFoundError` load.
 */

/** Stand-in for CloudStream's ACRA helper application, used for settings. */
class AcraApplication {
    companion object {
        val context: Context? get() = CloudStreamApp.getContext()

        fun <T> setKey(path: String, value: T) = CloudStreamApp.setKey(path, value)

        fun <T> setKey(folder: String, path: String, value: T) =
            CloudStreamApp.setKey(DataStore.getFolderName(folder, path), value)

        fun <T> getKey(path: String): T? = CloudStreamApp.getKey(path)

        fun <T> getKey(path: String, defVal: T?): T? =
            CloudStreamApp.getKey(path, defVal)

        fun removeKey(path: String) = CloudStreamApp.removeKey(path)

        fun removeKeys(folder: String): Int = CloudStreamApp.removeKeys(folder)
    }
}

/**
 * Stand-in for CloudStream's `MainActivity` companion events.
 *
 * Some plugins subscribe in `load()` and register their `MainAPI` from the
 * callback instead of directly. MOVEXA fires these once after a plugin loads
 * (see [com.lynxd.movexa.extensions.CloudStreamHost.firePluginsLoaded]).
 */
class MainActivity {
    companion object {
        val afterPluginsLoadedEvent = Event<Boolean>()
        val mainPluginsLoadedEvent = Event<Boolean>()
        val afterRepositoryLoadedEvent = Event<Boolean>()
        val bookmarksUpdatedEvent = Event<Boolean>()
        val reloadHomeEvent = Event<Boolean>()
        val reloadLibraryEvent = Event<Boolean>()
        val reloadAccountEvent = Event<Boolean>()
    }
}
