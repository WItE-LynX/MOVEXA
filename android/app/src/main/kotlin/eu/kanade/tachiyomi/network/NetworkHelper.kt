package eu.kanade.tachiyomi.network

import okhttp3.OkHttpClient

/** Network service exposed to extensions. */
@Suppress("UNUSED")
class NetworkHelper(val client: OkHttpClient) {

    /**
     * Mihon exposes a second client for Cloudflare-guarded hosts. MOVEXA uses
     * the same cookie-sharing client for both, which keeps logins consistent
     * while still satisfying extensions that name `cloudflareClient`.
     */
    val cloudflareClient: OkHttpClient
        get() = client

    companion object {
        @Volatile
        lateinit var instance: NetworkHelper
            internal set
    }
}
