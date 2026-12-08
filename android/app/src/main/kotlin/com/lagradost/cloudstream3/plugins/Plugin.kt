package com.lagradost.cloudstream3.plugins

import android.content.Context
import android.content.res.Resources

/**
 * MOVEXA's binary-compatible replacement for CloudStream's app-module
 * `Plugin` class.
 *
 * CloudStream extensions are compiled against this class but the API library
 * AAR only ships [BasePlugin]. Providing the same package, superclass and
 * members lets an unmodified `.cs3` extension load in MOVEXA.
 */
abstract class Plugin : BasePlugin() {
    /**
     * Extensions that override the Android entry point get the host context.
     * The default keeps cross-platform extensions working: they override
     * [load] instead.
     */
    open fun load(context: Context) {
        load()
    }

    /** Populated when the extension manifest sets `requiresResources`. */
    var resources: Resources? = null

    /** Some extensions inspect this before inflating their own settings UI. */
    var needsResources: Boolean = false

    /** Optional settings entry point; MOVEXA renders it on demand. */
    var openSettings: ((context: Context) -> Unit)? = null

    companion object {
        /**
         * Compose stability marker expected by extensions compiled with the
         * Compose compiler. Their generated class initializers read
         * `Plugin.$stable`; without this field the extension aborts before it
         * can register a provider. 0 marks the class as stable.
         */
        @JvmField
        @Suppress("PropertyName", "unused")
        val `$stable`: Int = 0
    }
}
