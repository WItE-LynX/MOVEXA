package com.lagradost.cloudstream3.plugins

/**
 * Clean-room stand-ins for CloudStream's app-module `PluginManager` +
 * `PluginData`, which the API library does not ship.
 *
 * Plugins such as StremioX call `PluginManager.getPluginsOnline()` /
 * `unloadPlugin()` inside their `reload()` to register saved sub-providers.
 * MOVEXA manages installed extensions itself, so we report no online plugins
 * and make unload a no-op — enough for those plugins to link and reload.
 */
data class PluginData(
    val internalName: String,
    val isOnline: Boolean = false,
    val filePath: String = "",
    val url: String? = null,
    val version: Int = 1,
)

object PluginManager {
    fun getPluginsOnline(): Array<PluginData> = emptyArray()

    fun getPluginsLocal(): Array<PluginData> = emptyArray()

    fun unloadPlugin(absolutePath: String) {}
}
