package eu.kanade.tachiyomi.source

/**
 * Entry point declared by every extension APK in its manifest:
 * `tachiyomi.extension.class`.
 */
@Suppress("UNUSED")
interface SourceFactory {

    fun createSources(): List<Source>
}
