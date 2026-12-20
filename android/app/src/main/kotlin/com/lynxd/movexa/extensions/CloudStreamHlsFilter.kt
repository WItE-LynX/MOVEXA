package com.lynxd.movexa.extensions

import com.lagradost.cloudstream3.utils.ExtractorLink
import com.lagradost.cloudstream3.utils.ExtractorLinkType
import com.lagradost.cloudstream3.utils.Qualities
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.Interceptor
import java.net.URI
import java.util.Collections

/**
 * Normalises CloudStream HLS links so demuxed master manifests
 * (`#EXT-X-MEDIA:TYPE=AUDIO` with `URI=`) never lose their audio track when an
 * extractor or `M3u8Helper` splits variants into separate video-only links.
 *
 * Ported from Zangetsu's clean-room implementation (Copyright (C) 2026
 * Krishna Vishwakarma, https://github.com/Spyou/Zangetsu), distributed under
 * GPL-3.0 as part of the combined work and adapted for MOVEXA. See NOTICE.md.
 * The shared manifest cache is fed by an OkHttp interceptor on CloudStream's
 * shared client and by a one-shot probe for uncached candidates.
 */
object CloudStreamHlsFilter {

    private const val MAX_PEEK_BYTES = 512L * 1024L
    private const val MAX_MASTER_CACHE = 256
    private const val MAX_VARIANT_CACHE = 1024

    data class MasterInfo(
        val masterUrl: String,
        val variantUrls: Set<String>,
        val variantPathKeys: Set<String>,
        val hasExternalAudio: Boolean,
        val hasExternalSubtitles: Boolean,
    )

    private sealed class CacheEntry {
        data class Master(val info: MasterInfo) : CacheEntry()
        object NotMaster : CacheEntry()
    }

    /** Thread-safe bounded cache of parsed masters and variant -> master lookup. */
    class MasterCache {
        private val byMaster: MutableMap<String, CacheEntry> = boundedMap(MAX_MASTER_CACHE)
        private val byVariant: MutableMap<String, MasterInfo> = boundedMap(MAX_VARIANT_CACHE)

        fun recordMaster(info: MasterInfo, extraMasterUrl: String? = null) {
            val normMaster = normalizeUrl(info.masterUrl)
            val normalized = if (normMaster == info.masterUrl) info else info.copy(masterUrl = normMaster)
            byMaster[normMaster] = CacheEntry.Master(normalized)
            extraMasterUrl?.takeIf { it.isNotBlank() }?.let { raw ->
                val normExtra = normalizeUrl(raw)
                if (normExtra != normMaster) byMaster[normExtra] = CacheEntry.Master(normalized)
            }
            for (variant in normalized.variantUrls) {
                byVariant[normalizeUrl(variant)] = normalized
            }
        }

        fun recordNegative(url: String) {
            if (url.isBlank()) return
            byMaster.putIfAbsent(normalizeUrl(url), CacheEntry.NotMaster)
        }

        fun hasDecision(url: String): Boolean = byMaster.containsKey(normalizeUrl(url))

        fun masterForUrl(url: String): MasterInfo? =
            (byMaster[normalizeUrl(url)] as? CacheEntry.Master)?.info

        fun masterForVariant(url: String): MasterInfo? = byVariant[normalizeUrl(url)]

        fun clear() {
            byMaster.clear()
            byVariant.clear()
        }

        private fun <V> boundedMap(maxSize: Int): MutableMap<String, V> =
            Collections.synchronizedMap(
                object : LinkedHashMap<String, V>(maxSize, 0.75f, true) {
                    override fun removeEldestEntry(
                        eldest: MutableMap.MutableEntry<String, V>,
                    ): Boolean = size > maxSize
                },
            )
    }

    val sharedCache = MasterCache()

    private val attrRegex = Regex("""([A-Z0-9-]+)=("([^"]*)"|([^,\s]*))""", RegexOption.IGNORE_CASE)

    /** Feeds the cache with every HLS manifest the shared CS client fetches. */
    val responseCacheInterceptor = Interceptor { chain ->
        val request = chain.request()
        val response = chain.proceed(request)
        if (!request.method.equals("GET", ignoreCase = true) || !response.isSuccessful) {
            return@Interceptor response
        }
        val requestUrl = request.url.toString()
        val finalUrl = response.request.url.toString()
        val contentType = response.header("Content-Type").orEmpty()
        val looksLikeHls = looksLikePlaylistUrl(requestUrl) ||
            looksLikePlaylistUrl(finalUrl) ||
            contentType.contains("mpegurl", ignoreCase = true)
        if (!looksLikeHls) return@Interceptor response
        val peeked = runCatching { response.peekBody(MAX_PEEK_BYTES).string() }.getOrNull()
            ?: return@Interceptor response
        val info = parseMaster(peeked, finalUrl)
        if (info != null) {
            sharedCache.recordMaster(info, extraMasterUrl = requestUrl)
        } else if (startsWithExtM3u(peeked)) {
            sharedCache.recordNegative(finalUrl)
            sharedCache.recordNegative(requestUrl)
        }
        response
    }

    fun parseMaster(body: String, baseUrl: String): MasterInfo? {
        val lines = body.removePrefix("\uFEFF").split(Regex("\r?\n")).map { it.trim() }
        val firstNonBlank = lines.firstOrNull { it.isNotEmpty() } ?: return null
        if (!firstNonBlank.startsWith("#EXTM3U")) return null

        val externalAudioGroups = HashSet<String>()
        var anyExternalAudioTag = false
        var hasExternalSubtitles = false

        for (line in lines) {
            if (!line.startsWith("#EXT-X-MEDIA:")) continue
            val attrs = parseAttributes(line.substringAfter("#EXT-X-MEDIA:"))
            val type = attrs["TYPE"]?.uppercase()
            val uri = attrs["URI"]?.trim()
            if (type == "AUDIO" && !uri.isNullOrEmpty()) {
                anyExternalAudioTag = true
                attrs["GROUP-ID"]?.takeIf { it.isNotEmpty() }?.let { externalAudioGroups.add(it) }
            } else if (type == "SUBTITLES" && !uri.isNullOrEmpty()) {
                hasExternalSubtitles = true
            }
        }

        val variantUrls = LinkedHashSet<String>()
        val variantPathKeys = LinkedHashSet<String>()
        var hasExternalAudio = false

        var index = 0
        while (index < lines.size) {
            val line = lines[index]
            if (line.startsWith("#EXT-X-STREAM-INF:")) {
                val attrs = parseAttributes(line.substringAfter("#EXT-X-STREAM-INF:"))
                var next = index + 1
                while (next < lines.size && lines[next].isEmpty()) next++
                if (next < lines.size && !lines[next].startsWith("#")) {
                    val resolved = normalizeUrl(resolveUrl(baseUrl, lines[next]))
                    variantUrls.add(resolved)
                    pathKey(resolved)?.let { variantPathKeys.add(it) }
                    val audioGroup = attrs["AUDIO"]
                    if (anyExternalAudioTag &&
                        (audioGroup == null || audioGroup in externalAudioGroups)
                    ) {
                        hasExternalAudio = true
                    }
                    index = next
                }
            }
            index++
        }

        if (variantUrls.isEmpty()) return null
        return MasterInfo(
            masterUrl = normalizeUrl(baseUrl),
            variantUrls = variantUrls,
            variantPathKeys = variantPathKeys,
            hasExternalAudio = hasExternalAudio,
            hasExternalSubtitles = hasExternalSubtitles,
        )
    }

    fun collapseLinks(
        links: List<ExtractorLink>,
        cache: MasterCache = sharedCache,
        probeMaster: ((ExtractorLink) -> MasterInfo?)? = null,
    ): List<ExtractorLink> {
        if (links.isEmpty()) return links
        val hlsIndices = links.indices.filter { links[it].isM3u8 }
        if (hlsIndices.isEmpty()) return links

        val presentMasters = LinkedHashMap<Int, MasterInfo>()
        for (index in hlsIndices) {
            cache.masterForUrl(links[index].url)?.let { presentMasters[index] = it }
        }

        // One-shot probe only when a (source, name) group has an uncached
        // auto/unknown HLS link next to explicit-quality siblings.
        if (probeMaster != null) {
            val byGroup = hlsIndices.groupBy { links[it].source to links[it].name }
            for (groupIndices in byGroup.values) {
                if (groupIndices.size < 2) continue
                val hasExplicit = groupIndices.any { index ->
                    val quality = links[index].quality
                    quality != 0 && quality != Qualities.Unknown.value
                }
                if (!hasExplicit) continue
                for (index in groupIndices) {
                    val candidate = links[index]
                    val quality = candidate.quality
                    if ((quality == 0 || quality == Qualities.Unknown.value) &&
                        !presentMasters.containsKey(index) &&
                        !cache.hasDecision(candidate.url)
                    ) {
                        val probed = runCatching { probeMaster.invoke(candidate) }.getOrNull()
                        if (probed != null) {
                            cache.recordMaster(probed, extraMasterUrl = candidate.url)
                            presentMasters[index] = probed
                        } else {
                            cache.recordNegative(candidate.url)
                        }
                    }
                }
            }
        }

        val droppedIndices = HashSet<Int>()
        for (index in hlsIndices) {
            if (presentMasters.containsKey(index)) continue
            val child = links[index]
            val matchesAnyMaster = presentMasters.entries.any { (masterIndex, info) ->
                matchesPresentMaster(child, links[masterIndex], info)
            }
            if (matchesAnyMaster) droppedIndices.add(index)
        }

        val presentMasterUrls = presentMasters.values.mapTo(HashSet()) { it.masterUrl }
        val replacements = HashMap<Int, ExtractorLink>()
        val restoredKeys = HashSet<String>()

        for (index in hlsIndices) {
            if (index in droppedIndices || presentMasters.containsKey(index)) continue
            val child = links[index]
            val info = cache.masterForVariant(child.url) ?: continue
            if (info.masterUrl in presentMasterUrls) {
                droppedIndices.add(index)
                continue
            }
            if (!info.hasExternalAudio) continue
            val restoreKey = "${info.masterUrl}\u0000${child.source}\u0000${child.name}"
            if (restoredKeys.add(restoreKey)) {
                replacements[index] = restoreMasterLink(child, info.masterUrl)
            } else {
                droppedIndices.add(index)
            }
        }

        if (droppedIndices.isEmpty() && replacements.isEmpty()) return links
        return buildList(links.size - droppedIndices.size) {
            for (index in links.indices) {
                if (index in droppedIndices) continue
                add(replacements[index] ?: links[index])
            }
        }
    }

    internal fun resolveUrl(baseUrl: String, ref: String): String {
        val trimmed = ref.trim()
        if (trimmed.isEmpty()) return baseUrl
        baseUrl.toHttpUrlOrNull()?.resolve(trimmed)?.toString()?.let { return it }
        return runCatching { URI(baseUrl).resolve(trimmed).toString() }.getOrDefault(trimmed)
    }

    internal fun normalizeUrl(url: String): String {
        val trimmed = url.trim()
        return trimmed.toHttpUrlOrNull()?.toString() ?: trimmed
    }

    internal fun pathKey(url: String): String? {
        val parsed = url.trim().toHttpUrlOrNull() ?: return null
        return "${parsed.scheme}://${parsed.host}:${parsed.port}${parsed.encodedPath}"
    }

    private fun matchesPresentMaster(
        child: ExtractorLink,
        master: ExtractorLink,
        info: MasterInfo,
    ): Boolean {
        if (child.source != master.source) return false
        val normChild = normalizeUrl(child.url)
        if (normChild in info.variantUrls) return true
        if (child.name == master.name && normChild != normalizeUrl(master.url)) {
            val childPath = pathKey(normChild) ?: return false
            val masterPath = pathKey(master.url)
            if (childPath in info.variantPathKeys && childPath != masterPath) return true
        }
        return false
    }

    @Suppress("DEPRECATION")
    private fun restoreMasterLink(child: ExtractorLink, masterUrl: String): ExtractorLink {
        val link = ExtractorLink(
            source = child.source,
            name = child.name,
            url = masterUrl,
            referer = child.referer,
            quality = Qualities.Unknown.value,
            headers = child.headers,
            extractorData = child.extractorData,
            type = ExtractorLinkType.M3U8,
        )
        link.audioTracks = child.audioTracks
        return link
    }

    private fun parseAttributes(attrList: String): Map<String, String> = buildMap {
        for (match in attrRegex.findAll(attrList)) {
            val key = match.groupValues[1].uppercase()
            val value = match.groups[3]?.value ?: match.groups[4]?.value.orEmpty()
            put(key, value)
        }
    }

    private fun looksLikePlaylistUrl(url: String): Boolean {
        val path = url.substringBefore("?").substringBefore("#")
        return path.endsWith(".m3u8", ignoreCase = true) ||
            path.endsWith(".m3u", ignoreCase = true) ||
            path.contains(".m3u8", ignoreCase = true)
    }

    private fun startsWithExtM3u(text: String): Boolean {
        val trimmed = text.removePrefix("\uFEFF").trimStart()
        return trimmed.startsWith("#EXTM3U")
    }
}
