package eu.kanade.tachiyomi.source.model

/**
 * Result of [eu.kanade.tachiyomi.source.Source.getMangaUpdate].
 *
 * Extensions normally use the `(SManga, List<SChapter>)` convenience
 * constructor; the suspend lambdas are the newer primary API.
 */
@Suppress("UNUSED")
class SMangaUpdate(
    val manga: suspend () -> SManga,
    val chapters: suspend () -> List<SChapter>,
    val related: (suspend () -> List<SManga>)? = null,
) {
    constructor(
        manga: SManga,
        chapters: List<SChapter>,
    ) : this({ manga }, { chapters })

    constructor(
        manga: SManga,
        chapters: List<SChapter>,
        related: List<SManga>?,
    ) : this({ manga }, { chapters }, related?.let { list -> suspend { list } })
}
