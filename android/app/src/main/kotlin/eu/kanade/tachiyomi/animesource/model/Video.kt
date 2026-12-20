package eu.kanade.tachiyomi.animesource.model

import android.net.Uri
import okhttp3.Headers

/**
 * A sub/dub track.
 */
data class Track(val url: String, val lang: String)

/**
 * The instance that contains the data needed to watch a video.
 *
 * The primary constructor mirrors the modern Aniyomi/source-api `Video`
 * shape. Ext-lib builds from the yuzono repo (v14 and v16) call its
 * synthetic default-argument constructor
 * `(String, String, Integer, Integer, Headers, boolean, List, List, List,
 * List, List, List, String, boolean, int, DefaultConstructorMarker)`, so the
 * parameter order and types must stay exactly as declared here.
 *
 * Legacy ext-lib builds construct `Video(url, quality, videoUrl, headers,
 * subtitleTracks, audioTracks)`; that shape is kept as a secondary
 * constructor and back-fills [url]/[quality].
 */
class Video(
    var videoUrl: String = "",
    val videoTitle: String = "",
    val resolution: Int? = null,
    val bitrate: Int? = null,
    val headers: Headers? = null,
    val preferred: Boolean = false,
    val subtitleTracks: List<Track> = emptyList(),
    val audioTracks: List<Track> = emptyList(),
    val timestamps: List<Any> = emptyList(),
    val mpvArgs: List<Any> = emptyList(),
    val ffmpegStreamArgs: List<Any> = emptyList(),
    val ffmpegVideoArgs: List<Any> = emptyList(),
    val internalData: String = "",
    val initialized: Boolean = false,
) {
    /** Legacy ext-lib page URL. New-style videos use [videoUrl] itself. */
    var url: String = videoUrl

    /** Legacy ext-lib quality label. New-style videos use [videoTitle]. */
    var quality: String = videoTitle

    init {
        if (quality.isBlank()) {
            quality = resolution?.let { "${it}p" } ?: ""
        }
    }

    @Suppress("UNUSED_PARAMETER")
    constructor(
        url: String,
        quality: String,
        videoUrl: String?,
        headers: Headers? = null,
        subtitleTracks: List<Track> = emptyList(),
        audioTracks: List<Track> = emptyList(),
    ) : this(
        videoUrl = videoUrl.orEmpty(),
        videoTitle = quality,
        headers = headers,
        subtitleTracks = subtitleTracks,
        audioTracks = audioTracks,
    ) {
        this.url = url
        this.quality = quality
    }

    constructor(
        url: String,
        quality: String,
        videoUrl: String?,
        uri: Uri? = null,
        headers: Headers? = null,
    ) : this(url, quality, videoUrl, headers)
}
