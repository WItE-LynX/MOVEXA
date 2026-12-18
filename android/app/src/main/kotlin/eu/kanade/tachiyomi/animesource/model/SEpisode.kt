package eu.kanade.tachiyomi.animesource.model

interface SEpisode {

    var url: String

    var name: String

    var date_upload: Long

    var episode_number: Float

    var scanlator: String?

    companion object {
        fun create(): SEpisode = SEpisodeImpl()
    }
}

private class SEpisodeImpl(
    override var url: String = "",
    override var name: String = "",
    override var date_upload: Long = 0L,
    override var episode_number: Float = 0f,
    override var scanlator: String? = null,
) : SEpisode
