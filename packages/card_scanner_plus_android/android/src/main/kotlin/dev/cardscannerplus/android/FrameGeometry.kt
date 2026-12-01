package dev.cardscannerplus.android

import kotlin.math.roundToInt

/** An integer pixel rectangle. Pure Kotlin, unlike `android.graphics.Rect`, so unit tests run on the JVM. */
data class PixelRect(val left: Int, val top: Int, val width: Int, val height: Int) {
    val right: Int get() = left + width
    val bottom: Int get() = top + height

    companion object {
        fun fromEdges(left: Int, top: Int, right: Int, bottom: Int) = PixelRect(left, top, right - left, bottom - top)
    }
}

/**
 * Conversions between a camera buffer (in sensor orientation) and the upright
 * image the protocol's boxes refer to.
 *
 * `rotationDegrees` is CameraX's: how far to rotate the buffer clockwise to
 * make it upright (0, 90, 180 or 270).
 */
object FrameGeometry {
    /** The upright image's size for a buffer of [width] × [height]. */
    fun uprightSize(width: Int, height: Int, rotationDegrees: Int): Pair<Int, Int> =
        if (rightAngle(rotationDegrees) % 180 == 0) width to height else height to width

    /**
     * The pixels of the upright image to recognize text in: [region] (null for
     * the whole image), rounded and limited to the image, at least 1 × 1.
     */
    fun uprightCrop(region: NormalizedBox?, uprightWidth: Int, uprightHeight: Int): PixelRect {
        val box = (region ?: NormalizedBox.FULL).clampedToUnit()
        val left = (box.left * uprightWidth).roundToInt().coerceIn(0, uprightWidth - 1)
        val top = (box.top * uprightHeight).roundToInt().coerceIn(0, uprightHeight - 1)
        val right = (box.right * uprightWidth).roundToInt().coerceIn(left + 1, uprightWidth)
        val bottom = (box.bottom * uprightHeight).roundToInt().coerceIn(top + 1, uprightHeight)
        return PixelRect.fromEdges(left, top, right, bottom)
    }

    /**
     * The buffer rectangle that becomes [upright] once the buffer, of
     * [bufferWidth] × [bufferHeight] pixels, is rotated clockwise by
     * [rotationDegrees].
     */
    fun bufferRect(upright: PixelRect, bufferWidth: Int, bufferHeight: Int, rotationDegrees: Int): PixelRect {
        val u = upright
        return when (rightAngle(rotationDegrees)) {
            0 -> u
            // Buffer (x, y) shows at upright (H - y, x).
            90 -> PixelRect(u.top, bufferHeight - u.right, u.height, u.width)
            // Buffer (x, y) shows at upright (W - x, H - y).
            180 -> PixelRect(bufferWidth - u.right, bufferHeight - u.bottom, u.width, u.height)
            // Buffer (x, y) shows at upright (y, W - x).
            else -> PixelRect(bufferWidth - u.bottom, u.left, u.height, u.width)
        }
    }

    /**
     * A box in the pixels of an upright crop, normalized to the whole upright
     * image the [crop] was taken from, and limited to it.
     */
    fun normalize(box: PixelRect, crop: PixelRect, uprightWidth: Int, uprightHeight: Int): NormalizedBox =
        NormalizedBox(
            left = (crop.left + box.left).toDouble() / uprightWidth,
            top = (crop.top + box.top).toDouble() / uprightHeight,
            width = box.width.toDouble() / uprightWidth,
            height = box.height.toDouble() / uprightHeight,
        ).clampedToUnit()

    /** A normalized point of the upright image as a normalized point of the buffer. */
    fun bufferPoint(x: Double, y: Double, rotationDegrees: Int): Pair<Double, Double> =
        when (rightAngle(rotationDegrees)) {
            0 -> x to y
            90 -> y to 1 - x
            180 -> 1 - x to 1 - y
            else -> 1 - y to x
        }

    /** [degrees] as 0, 90, 180 or 270. */
    private fun rightAngle(degrees: Int): Int = ((degrees % 360) + 360) % 360 / 90 * 90
}
