package eu.kanade.tachiyomi.network

/** Standard HTTP failure used by extensions and `Call.awaitSuccess()`. */
class HttpException(val code: Int) : IllegalStateException("HTTP error $code")
