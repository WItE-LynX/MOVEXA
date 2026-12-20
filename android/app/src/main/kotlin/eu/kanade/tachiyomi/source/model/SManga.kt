package eu.kanade.tachiyomi.source.model

import java.io.Serializable

/**
 * Minimal, binary-compatible implementation of Mihon's `SManga`.
 *
 * Keiyoushi extension APKs are compiled against the exact class and member
 * names of the Mihon/Tachiyomi extension library and are loaded on top of this
 * app with a parent-first class loader, so these declarations must keep both
 * the JVM signatures and the `create()` factory.
 */
@Suppress("UNUSED", "PropertyName")
interface SManga : Serializable {

    var url: String

    var title: String

    var thumbnail_url: String?

    var artist: String?

    var author: String?

    var status: Int

    var description: String?

    var genre: String?

    var update_strategy: UpdateStrategy

    var memo: kotlinx.serialization.json.JsonObject

    var initialized: Boolean

    companion object {
        const val UNKNOWN = 0
        const val ONGOING = 1
        const val COMPLETED = 2
        const val LICENSED = 3
        const val PUBLISHING_FINISHED = 4
        const val CANCELLED = 5
        const val ON_HIATUS = 6

        fun create(): SManga = SMangaImpl()
    }
}

internal class SMangaImpl : SManga {
    override var url: String = ""
    override var title: String = ""
    override var thumbnail_url: String? = null
    override var artist: String? = null
    override var author: String? = null
    override var status: Int = SManga.UNKNOWN
    override var description: String? = null
    override var genre: String? = null
    override var update_strategy: UpdateStrategy = UpdateStrategy.ALWAYS_UPDATE
    override var memo: kotlinx.serialization.json.JsonObject =
        kotlinx.serialization.json.JsonObject(emptyMap())
    override var initialized: Boolean = false
}
