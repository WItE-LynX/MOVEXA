package eu.kanade.tachiyomi.animesource.model

interface SAnime {

    var url: String

    var title: String

    var artist: String?

    var author: String?

    var description: String?

    /**
     * A string containing list of all genres separated with `", "`
     */
    var genre: String?

    /**
     * An "enum" value. Refer to the values in the SAnime companion object.
     */
    var status: Int

    var thumbnail_url: String?

    /**
     * Useful to exclude animes/movies that will always only have the same episode list
     * from the global updates.
     */
    var update_strategy: AnimeUpdateStrategy

    /**
     * Tells the app if it should call fetchAnimeDetails.
     */
    var initialized: Boolean

    companion object {
        const val UNKNOWN = 0
        const val ONGOING = 1
        const val COMPLETED = 2
        const val LICENSED = 3
        const val PUBLISHING_FINISHED = 4
        const val CANCELLED = 5
        const val ON_HIATUS = 6

        fun create(): SAnime = SAnimeImpl()
    }
}

private class SAnimeImpl(
    override var url: String = "",
    override var title: String = "",
    override var artist: String? = null,
    override var author: String? = null,
    override var description: String? = null,
    override var genre: String? = null,
    override var status: Int = SAnime.UNKNOWN,
    override var thumbnail_url: String? = null,
    override var update_strategy: AnimeUpdateStrategy = AnimeUpdateStrategy.ALWAYS_UPDATE,
    override var initialized: Boolean = false,
) : SAnime
