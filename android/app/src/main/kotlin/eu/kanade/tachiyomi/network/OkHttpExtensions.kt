@file:Suppress("Unused", "UnusedReceiverParameter", "RedundantSuspendModifier")

package eu.kanade.tachiyomi.network

import kotlinx.coroutines.suspendCancellableCoroutine
import okhttp3.Call
import okhttp3.Callback
import okhttp3.Response
import rx.Observable
import rx.Subscriber
import rx.subscriptions.Subscriptions
import java.io.IOException
import java.util.NoSuchElementException
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

suspend fun Call.await(): Response = suspendCancellableCoroutine { continuation ->
    enqueue(object : Callback {
        override fun onFailure(call: Call, error: IOException) {
            if (continuation.isActive) {
                continuation.resumeWithException(error)
            }
        }

        override fun onResponse(call: Call, response: Response) {
            if (continuation.isActive) {
                continuation.resume(response)
            } else {
                response.close()
            }
        }
    })
    continuation.invokeOnCancellation { runCatching { cancel() } }
}

/** Like [await], but throws [HttpException] for non-2xx responses. */
suspend fun Call.awaitSuccess(): Response {
    val response = await()
    if (!response.isSuccessful) {
        val code = response.code
        response.close()
        throw HttpException(code)
    }
    return response
}

/** RxJava 1 bridge used by Aniyomi ext-lib v14 sources. */
fun Call.asObservable(): Observable<Response> = Observable.create(
    { subscriber: Subscriber<in Response> ->
        val call = clone()
        subscriber.add(Subscriptions.create { runCatching { call.cancel() } })
        call.enqueue(object : Callback {
            override fun onFailure(call: Call, error: IOException) {
                if (!subscriber.isUnsubscribed) {
                    subscriber.onError(error)
                }
            }

            override fun onResponse(call: Call, response: Response) {
                if (subscriber.isUnsubscribed) {
                    response.close()
                } else {
                    subscriber.onNext(response)
                    if (!subscriber.isUnsubscribed) {
                        subscriber.onCompleted()
                    }
                }
            }
        })
    },
)

/** Like [asObservable], but emits [HttpException] for non-2xx responses. */
fun Call.asObservableSuccess(): Observable<Response> = asObservable().doOnNext { response ->
    if (!response.isSuccessful) {
        val code = response.code
        response.close()
        throw HttpException(code)
    }
}

/**
 * Blocks the calling coroutine until this RxJava 1 Observable emits its first
 * value and completes. Aniyomi's extension-lib uses this internally; the
 * extension APKs do not link against it, so its package name is app-local.
 */
suspend fun <T> Observable<T>.awaitSingle(): T = suspendCancellableCoroutine { continuation ->
    val subscriber = object : Subscriber<T>() {
        private var hasValue = false
        private var value: T? = null

        override fun onNext(item: T) {
            if (!hasValue) {
                hasValue = true
                value = item
            }
        }

        override fun onError(error: Throwable) {
            if (continuation.isActive) {
                continuation.resumeWithException(error)
            }
        }

        override fun onCompleted() {
            if (!continuation.isActive) return
            if (hasValue) {
                @Suppress("UNCHECKED_CAST")
                continuation.resume(value as T)
            } else {
                continuation.resumeWithException(
                    NoSuchElementException("Observable completed without a value"),
                )
            }
        }
    }
    subscribe(subscriber)
    continuation.invokeOnCancellation {
        runCatching { subscriber.unsubscribe() }
    }
}
