package eu.kanade.tachiyomi.source.model

import android.net.Uri

/** A single reader page returned by an extension. */
class Page(
    val index: Int,
    val url: String = "",
    var imageUrl: String? = null,
    var uri: Uri? = null,
)
