package dev.cardscannerplus.android

import androidx.camera.core.CameraState

/**
 * How to turn a photo with an EXIF orientation upright: rotate it clockwise by
 * [rotationDegrees], then mirror it horizontally if [mirrored].
 */
data class ExifTransform(val rotationDegrees: Int, val mirrored: Boolean) {
    /** The size after the transform. */
    fun uprightSize(width: Int, height: Int): Pair<Int, Int> =
        if (rotationDegrees % 180 == 0) width to height else height to width

    companion object {
        val IDENTITY = ExifTransform(0, false)

        /** The transform for an EXIF orientation tag value (1–8). Others read as upright. */
        fun of(orientation: Int): ExifTransform = when (orientation) {
            2 -> ExifTransform(0, true) // flip horizontal
            3 -> ExifTransform(180, false)
            4 -> ExifTransform(180, true) // flip vertical
            5 -> ExifTransform(90, true) // transpose
            6 -> ExifTransform(90, false)
            7 -> ExifTransform(270, true) // transverse
            8 -> ExifTransform(270, false)
            else -> IDENTITY
        }
    }
}

/**
 * Lets through at most [maxFramesPerSecond] frames per second, judged by the
 * frames' own timestamps. Not thread-safe: use it from the analysis thread.
 */
class FrameRateLimiter(maxFramesPerSecond: Int) {
    private val intervalNanos = 1_000_000_000L / maxFramesPerSecond.coerceIn(1, 30)
    private var last: Long? = null

    /** Whether a frame captured at [timestampNanos] may be recognized; if so, it counts. */
    fun tryAcquire(timestampNanos: Long): Boolean {
        val previous = last
        if (previous != null && timestampNanos - previous < intervalNanos) return false
        last = timestampNanos
        return true
    }
}

/** What a CameraX camera error means for the session. */
sealed interface CameraErrorReaction {
    /** The camera will recover on its own: report an interruption. */
    data class Interrupt(val reason: InterruptionReason) : CameraErrorReaction

    /** The session can't continue: report an error and stop. */
    data class Fail(val message: String) : CameraErrorReaction

    companion object {
        /** The reaction to a `CameraState.ERROR_*` code. */
        fun of(code: Int): CameraErrorReaction = when (code) {
            CameraState.ERROR_CAMERA_IN_USE,
            CameraState.ERROR_MAX_CAMERAS_IN_USE,
            -> Interrupt(InterruptionReason.CAMERA_IN_USE)
            CameraState.ERROR_OTHER_RECOVERABLE_ERROR -> Interrupt(InterruptionReason.UNKNOWN)
            CameraState.ERROR_CAMERA_DISABLED -> Fail("The camera is disabled by a device policy")
            CameraState.ERROR_DO_NOT_DISTURB_MODE_ENABLED -> Fail("Do Not Disturb blocks the camera")
            CameraState.ERROR_STREAM_CONFIG -> Fail("The camera could not be configured")
            CameraState.ERROR_CAMERA_FATAL_ERROR -> Fail("The camera stopped unexpectedly")
            else -> Fail("The camera stopped unexpectedly (error $code)")
        }
    }
}
