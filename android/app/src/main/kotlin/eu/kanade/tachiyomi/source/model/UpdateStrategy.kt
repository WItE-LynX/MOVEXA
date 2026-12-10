package eu.kanade.tachiyomi.source.model

/** How often a source should refresh a followed manga. */
@Suppress("UNUSED")
enum class UpdateStrategy {
    ALWAYS_UPDATE,
    ONLY_FETCH_ONCE,
}
