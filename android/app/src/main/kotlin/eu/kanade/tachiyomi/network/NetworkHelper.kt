package eu.kanade.tachiyomi.network

import android.content.Context
import com.lynxd.movexa.mihon.MihonRuntime
import okhttp3.OkHttpClient

/**
 * Network service exposed to extensions.
 *
 * Aniyomi ext-lib v14 constructs this as `NetworkHelper(context)`, while the
 * Mihon host injects a shared [OkHttpClient] so both ecosystems use the same
 * cookie jar. The secondary constructor keeps the v14 shape and reuses the
 * host client whenever it has already been initialised.
 */
@Suppress("UNUSED")
class NetworkHelper(val client: OkHttpClient) {

    constructor(context: Context) : this(sharedClient())

    /**
     * Aniyomi exposes a second client for Cloudflare-guarded hosts. MOVEXA uses
     * the same cookie-sharing client for both, which keeps logins consistent
     * while still satisfying extensions that name `cloudflareClient`.
     */
    val cloudflareClient: OkHttpClient
        get() = client

    /** The default browser-like User-Agent used by extension requests. */
    fun defaultUserAgentProvider(): String = MihonRuntime.USER_AGENT

    companion object {
        @Volatile
        lateinit var instance: NetworkHelper
            internal set

        private fun sharedClient(): OkHttpClient {
            return if (::instance.isInitialized) {
                instance.client
            } else {
                // A source may be instantiated from a settings/preference path
                // before the host initialises. A plain client still satisfies
                // construction; the host replaces it as soon as it starts.
                OkHttpClient()
            }
        }
    }
}
