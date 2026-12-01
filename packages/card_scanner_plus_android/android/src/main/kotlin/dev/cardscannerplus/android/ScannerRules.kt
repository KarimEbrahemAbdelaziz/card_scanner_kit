package dev.cardscannerplus.android

import androidx.camera.core.CameraState
import kotlin.math.max
import kotlin.math.min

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

/**
 * How far to zoom so a card held to fill most of the preview is still in focus.
 *
 * Phones with large sensors can't focus on a card held close. At the distance
 * where an ID-1 card (85.6 mm) spans [PREVIEW_FILL] of the preview's short
 * side, the lens may be inside its minimum focus distance; zooming in lets the
 * user hold the card farther away, where it is sharp. iOS does the same.
 */
object CloseFocusZoom {
    private const val CARD_WIDTH_MM = 85.6
    private const val PREVIEW_FILL = 0.8
    private const val MAX_ZOOM = 3.0

    /**
     * The zoom ratio, at least 1.
     *
     * @param minFocusDiopters `LENS_INFO_MINIMUM_FOCUS_DISTANCE`; 0 means a
     *   fixed-focus lens.
     * @param calibrated whether the focus distances are true diopters
     *   (`LENS_INFO_FOCUS_DISTANCE_CALIBRATION` isn't `UNCALIBRATED`).
     * @param sensorWidthMm and [sensorHeightMm]: `SENSOR_INFO_PHYSICAL_SIZE`,
     *   landscape.
     * @param outputAspect the output's long side over its short side; a 16:9
     *   output crops the short side of a 4:3 sensor.
     */
    fun ratio(
        minFocusDiopters: Float,
        calibrated: Boolean,
        focalLengthMm: Float,
        sensorWidthMm: Float,
        sensorHeightMm: Float,
        maxZoomRatio: Float,
        outputAspect: Double = 16.0 / 9.0,
    ): Float {
        if (!calibrated || minFocusDiopters <= 0f || focalLengthMm <= 0f) return 1f
        val long = max(sensorWidthMm, sensorHeightMm).toDouble()
        val short = min(sensorWidthMm, sensorHeightMm).toDouble()
        if (short <= 0) return 1f
        val shortSide = min(short, long / outputAspect)
        val minFocusMm = 1000.0 / minFocusDiopters
        // Distance at which the card spans PREVIEW_FILL of the short side.
        val distanceMm = (CARD_WIDTH_MM / PREVIEW_FILL) * focalLengthMm / shortSide
        if (distanceMm >= minFocusMm) return 1f
        val zoom = minFocusMm / distanceMm
        return min(zoom, min(MAX_ZOOM, maxZoomRatio.toDouble())).coerceAtLeast(1.0).toFloat()
    }
}
