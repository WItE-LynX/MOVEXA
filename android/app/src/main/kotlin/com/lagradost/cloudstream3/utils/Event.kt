package com.lagradost.cloudstream3.utils

/**
 * Clean-room copies of CloudStream's app-module `Event` / `EmptyEvent`.
 *
 * Extensions that subscribe to CloudStream's app lifecycle events reference
 * these classes, which the published API library does not ship. Without them
 * the plugin fails with `NoClassDefFoundError` during class loading.
 */
class Event<T> {
    private val observers = mutableSetOf<(T) -> Unit>()

    val size: Int get() = observers.size

    operator fun plusAssign(observer: (T) -> Unit) {
        synchronized(observers) { observers.add(observer) }
    }

    operator fun minusAssign(observer: (T) -> Unit) {
        synchronized(observers) { observers.remove(observer) }
    }

    operator fun invoke(value: T) {
        val snapshot = synchronized(observers) { observers.toList() }
        for (observer in snapshot) observer(value)
    }
}

class EmptyEvent {
    private val observers = mutableSetOf<Runnable>()

    val size: Int get() = observers.size

    operator fun plusAssign(observer: Runnable) {
        synchronized(observers) { observers.add(observer) }
    }

    operator fun minusAssign(observer: Runnable) {
        synchronized(observers) { observers.remove(observer) }
    }

    operator fun invoke() {
        val snapshot = synchronized(observers) { observers.toList() }
        for (observer in snapshot) observer.run()
    }
}
