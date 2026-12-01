package dev.cardscannerplus.android

import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry

/**
 * The lifecycle CameraX binds a session's camera to: resumed while the session
 * runs and the host activity is started, so the camera closes in the
 * background and reopens in the foreground.
 *
 * Main thread only. One per session: once destroyed it can't restart.
 */
class SessionLifecycle(hostStarted: Boolean) : LifecycleOwner {
    private val registry = LifecycleRegistry(this)
    private var hostStarted = hostStarted
    private var running = false

    override val lifecycle: Lifecycle get() = registry

    init {
        registry.currentState = Lifecycle.State.CREATED
    }

    fun setRunning(value: Boolean) {
        running = value
        update()
    }

    fun setHostStarted(value: Boolean) {
        hostStarted = value
        update()
    }

    /** Ends the lifecycle; CameraX unbinds everything bound to it. */
    fun destroy() {
        if (registry.currentState != Lifecycle.State.DESTROYED) {
            registry.currentState = Lifecycle.State.DESTROYED
        }
    }

    private fun update() {
        if (registry.currentState == Lifecycle.State.DESTROYED) return
        registry.currentState = if (running && hostStarted) Lifecycle.State.RESUMED else Lifecycle.State.CREATED
    }
}
