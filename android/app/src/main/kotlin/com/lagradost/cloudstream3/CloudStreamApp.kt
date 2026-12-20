package com.lagradost.cloudstream3

import android.content.Context
import com.lagradost.cloudstream3.utils.DataStore

/**
 * MOVEXA's binary-compatible replacement for CloudStream's application class.
 *
 * The CloudStream API library does not ship this app-module class, but `.cs3`
 * extensions reference it for the global context and a key/value settings store
 * (AnimePahe reads/writes its server preference through it). Values are stored
 * through [DataStore]'s Jackson-backed mapper so they round-trip with the
 * extensions' inlined `getKey`/`setKey` bytecode.
 *
 * Ported from Zangetsu's clean-room shim (Copyright (C) 2026 Krishna
 * Vishwakarma, https://github.com/Spyou/Zangetsu), distributed under GPL-3.0
 * as part of the combined work and adapted for MOVEXA. See NOTICE.md.
 */
class CloudStreamApp {
    companion object {
        @Volatile
        private var appContext: Context? = null

        /** Set once at startup (see CloudStreamHost). */
        fun setContext(context: Context) {
            appContext = context.applicationContext
        }

        /** Alias used by MOVEXA's host. */
        fun init(context: Context) = setContext(context)

        fun getContext(): Context? = appContext

        fun <T> setKey(path: String, value: T) =
            DataStore.setKey(path, value)

        fun <T> setKey(folder: String, path: String, value: T) =
            DataStore.setKey(DataStore.getFolderName(folder, path), value)

        fun <T> getKey(path: String): T? = getKey(path, null)

        @Suppress("UNCHECKED_CAST")
        fun <T> getKey(path: String, defVal: T?): T? =
            (DataStore.getKey(path, Any::class.java) as? T) ?: defVal

        fun <T> getKey(folder: String, path: String): T? =
            getKey(DataStore.getFolderName(folder, path))

        fun <T> getKey(folder: String, path: String, defVal: T?): T? =
            getKey(DataStore.getFolderName(folder, path), defVal)

        fun removeKey(path: String) {
            appContext?.let { DataStore.getSharedPrefs(it).edit().remove(path).apply() }
        }

        fun removeKey(folder: String, path: String) =
            removeKey(DataStore.getFolderName(folder, path))

        fun removeKeys(folder: String): Int {
            val context = appContext ?: return 0
            val prefix = folder.trimEnd('/') + "/"
            val prefs = DataStore.getSharedPrefs(context)
            val keys = prefs.all.keys.filter { it.startsWith(prefix) }
            val editor = prefs.edit()
            keys.forEach { editor.remove(it) }
            editor.apply()
            return keys.size
        }

        fun getKeys(folder: String): List<String>? {
            val context = appContext ?: return null
            val prefix = folder.trimEnd('/') + "/"
            return DataStore.getSharedPrefs(context).all.keys
                .filter { it.startsWith(prefix) }
                .map { it.removePrefix(prefix) }
        }

        @Suppress("UNCHECKED_CAST")
        fun <T> getKeyClass(path: String, valueType: Class<T>): T? =
            (DataStore.getKey(path, valueType) as? T)

        fun <T> setKeyClass(path: String, value: T) = setKey(path, value)
    }
}
