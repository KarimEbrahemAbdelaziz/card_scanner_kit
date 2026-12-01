package dev.cardscannerplus.android

import kotlin.test.Test
import kotlin.test.assertEquals

internal class FrameGeometryTest {
    // A 1920 × 1080 sensor buffer, as phones' back cameras deliver it.
    private val bufferWidth = 1920
    private val bufferHeight = 1080

    @Test
    fun `swaps width and height for quarter turns`() {
        assertEquals(1920 to 1080, FrameGeometry.uprightSize(1920, 1080, 0))
        assertEquals(1080 to 1920, FrameGeometry.uprightSize(1920, 1080, 90))
        assertEquals(1920 to 1080, FrameGeometry.uprightSize(1920, 1080, 180))
        assertEquals(1080 to 1920, FrameGeometry.uprightSize(1920, 1080, 270))
        assertEquals(1080 to 1920, FrameGeometry.uprightSize(1920, 1080, -90))
    }

    @Test
    fun `crops the region of interest in upright pixels`() {
        assertEquals(PixelRect(0, 0, 1080, 1920), FrameGeometry.uprightCrop(null, 1080, 1920))
        assertEquals(
            PixelRect(108, 576, 864, 768),
            FrameGeometry.uprightCrop(NormalizedBox(0.1, 0.3, 0.8, 0.4), 1080, 1920),
        )
        // Outside the image, and empty regions, still give a valid crop.
        assertEquals(PixelRect(0, 0, 1080, 960), FrameGeometry.uprightCrop(NormalizedBox(-1.0, -1.0, 3.0, 1.5), 1080, 1920))
        assertEquals(PixelRect(540, 960, 1, 1), FrameGeometry.uprightCrop(NormalizedBox(0.5, 0.5, 0.0, 0.0), 1080, 1920))
    }

    /** Rotates a buffer pixel clockwise by [degrees], as CameraX's rotation means. */
    private fun upright(x: Int, y: Int, degrees: Int): Pair<Int, Int> = when (degrees) {
        0 -> x to y
        90 -> bufferHeight - y to x
        180 -> bufferWidth - x to bufferHeight - y
        else -> y to bufferWidth - x
    }

    @Test
    fun `finds the buffer pixels that show an upright crop, for every rotation`() {
        for (degrees in listOf(0, 90, 180, 270)) {
            val (uprightWidth, uprightHeight) = FrameGeometry.uprightSize(bufferWidth, bufferHeight, degrees)
            val crop = FrameGeometry.uprightCrop(NormalizedBox(0.1, 0.25, 0.7, 0.2), uprightWidth, uprightHeight)
            val source = FrameGeometry.bufferRect(crop, bufferWidth, bufferHeight, degrees)

            // The source's corners land on the crop's corners once rotated.
            val corners = listOf(
                upright(source.left, source.top, degrees),
                upright(source.right, source.bottom, degrees),
            )
            val xs = corners.map { it.first }.sorted()
            val ys = corners.map { it.second }.sorted()
            assertEquals(PixelRect.fromEdges(xs[0], ys[0], xs[1], ys[1]), crop, "rotation $degrees")
            assertEquals(true, source.left >= 0 && source.top >= 0, "rotation $degrees")
            assertEquals(true, source.right <= bufferWidth && source.bottom <= bufferHeight, "rotation $degrees")
        }
    }

    @Test
    fun `normalizes crop boxes to the whole upright image`() {
        val crop = PixelRect(108, 576, 864, 768)
        val box = FrameGeometry.normalize(PixelRect(54, 96, 432, 48), crop, 1080, 1920)
        assertEquals(0.15, box.left, 1e-9)
        assertEquals(0.35, box.top, 1e-9)
        assertEquals(0.4, box.width, 1e-9)
        assertEquals(0.025, box.height, 1e-9)
    }

    @Test
    fun `limits boxes that spill out of the image`() {
        val box = FrameGeometry.normalize(PixelRect(-20, 0, 2000, 100), PixelRect(0, 0, 1080, 1920), 1080, 1920)
        assertEquals(0.0, box.left)
        assertEquals(1.0, box.width)
    }

    @Test
    fun `maps upright points into the buffer`() {
        fun point(degrees: Int) = FrameGeometry.bufferPoint(0.25, 0.1, degrees)
        assertEquals(0.25 to 0.1, point(0))
        assertEquals(0.1 to 0.75, point(90))
        assertEquals(0.75 to 0.9, point(180))
        assertEquals(0.9 to 0.25, point(270))
        // The centre stays the centre.
        for (degrees in listOf(0, 90, 180, 270)) {
            assertEquals(0.5 to 0.5, FrameGeometry.bufferPoint(0.5, 0.5, degrees))
        }
    }
}
