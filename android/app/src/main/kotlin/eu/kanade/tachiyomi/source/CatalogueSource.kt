package eu.kanade.tachiyomi.source

/** Catalogue sources add a language tag to [Source]. */
@Suppress("UNUSED", "DEPRECATION")
interface CatalogueSource : Source {

    val lang: String
}
