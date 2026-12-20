package eu.kanade.tachiyomi.source.model

import java.io.Serializable

/**
 * Minimal, binary-compatible implementation of Mihon's `SChapter`.
 *
 * `chapter_number` and `scanlator` are deprecated in newer extension libraries
 * but older APKs still read and write them, so both are kept.
 */
@Suppress("UNUSED", "PropertyName", "DEPRECATION")
interface SChapter : Serializable {

    var url: String

    var name: String

    var chapter_number: Float

    var scanlator: String?

    var date_upload: Long

    var memo: kotlinx.serialization.json.JsonObject

    companion object {
        fun create(): SChapter = SChapterImpl()
    }
}

internal class SChapterImpl : SChapter {
    override var url: String = ""
    override var name: String = ""
    override var chapter_number: Float = -1f
    override var scanlator: String? = null
    override var date_upload: Long = 0L
    override var memo: kotlinx.serialization.json.JsonObject =
        kotlinx.serialization.json.JsonObject(emptyMap())
}
