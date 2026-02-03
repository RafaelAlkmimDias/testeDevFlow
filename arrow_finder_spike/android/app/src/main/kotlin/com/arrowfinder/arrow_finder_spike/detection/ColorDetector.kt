package com.arrowfinder.arrow_finder_spike.detection

import android.graphics.Bitmap
import android.graphics.Color
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

data class HSVColor(
    val h: Float,  // 0-360
    val s: Float,  // 0-1
    val v: Float   // 0-1
)

data class DetectedRegion(
    val x: Int,
    val y: Int,
    val width: Int,
    val height: Int,
    val confidence: Double,
    val matchedColorIndex: Int
) {
    fun toMap(): Map<String, Any> = mapOf(
        "x" to x,
        "y" to y,
        "width" to width,
        "height" to height,
        "confidence" to confidence,
        "matchedColorIndex" to matchedColorIndex
    )
}

class ColorDetector {
    private var targetColors: List<HSVColor> = emptyList()
    private var sensitivity: Float = 0.5f

    // Processing resolution for performance
    private val processWidth = 160
    private val processHeight = 120

    fun configure(colors: List<HSVColor>, sensitivity: Float) {
        this.targetColors = colors
        this.sensitivity = sensitivity
    }

    fun setSensitivity(value: Float) {
        this.sensitivity = value.coerceIn(0f, 1f)
    }

    fun processFrame(bitmap: Bitmap): List<DetectedRegion> {
        if (targetColors.isEmpty()) return emptyList()

        // Resize bitmap for faster processing
        val scaled = Bitmap.createScaledBitmap(bitmap, processWidth, processHeight, false)

        // Create mask of matching pixels
        val mask = BooleanArray(processWidth * processHeight)
        val pixels = IntArray(processWidth * processHeight)
        scaled.getPixels(pixels, 0, processWidth, 0, 0, processWidth, processHeight)

        // Tolerance based on sensitivity (higher = more tolerant)
        val hueTolerance = 15f + (sensitivity * 30f)  // 15-45 degrees
        val satTolerance = 0.2f + (sensitivity * 0.3f) // 0.2-0.5
        val valTolerance = 0.2f + (sensitivity * 0.3f) // 0.2-0.5

        // Process each pixel
        for (i in pixels.indices) {
            val pixel = pixels[i]
            val hsv = rgbToHsv(Color.red(pixel), Color.green(pixel), Color.blue(pixel))

            // Check against each target color
            for ((colorIndex, targetColor) in targetColors.withIndex()) {
                if (isColorMatch(hsv, targetColor, hueTolerance, satTolerance, valTolerance)) {
                    mask[i] = true
                    break
                }
            }
        }

        // Find contiguous regions (simple connected component labeling)
        val regions = findRegions(mask, processWidth, processHeight)

        // Scale regions back to original bitmap size
        val scaleX = bitmap.width.toFloat() / processWidth
        val scaleY = bitmap.height.toFloat() / processHeight

        return regions.map { region ->
            DetectedRegion(
                x = (region.x * scaleX).toInt(),
                y = (region.y * scaleY).toInt(),
                width = (region.width * scaleX).toInt(),
                height = (region.height * scaleY).toInt(),
                confidence = region.confidence,
                matchedColorIndex = 0
            )
        }.filter { it.width > 10 && it.height > 10 } // Filter small noise
    }

    private fun rgbToHsv(r: Int, g: Int, b: Int): HSVColor {
        val rf = r / 255f
        val gf = g / 255f
        val bf = b / 255f

        val maxVal = max(rf, max(gf, bf))
        val minVal = min(rf, min(gf, bf))
        val delta = maxVal - minVal

        val h = when {
            delta == 0f -> 0f
            maxVal == rf -> 60f * (((gf - bf) / delta) % 6)
            maxVal == gf -> 60f * (((bf - rf) / delta) + 2)
            else -> 60f * (((rf - gf) / delta) + 4)
        }.let { if (it < 0) it + 360 else it }

        val s = if (maxVal == 0f) 0f else delta / maxVal
        val v = maxVal

        return HSVColor(h, s, v)
    }

    private fun isColorMatch(
        hsv: HSVColor,
        target: HSVColor,
        hueTol: Float,
        satTol: Float,
        valTol: Float
    ): Boolean {
        // Hue is circular (0-360), need special handling
        val hueDiff = minOf(
            abs(hsv.h - target.h),
            360f - abs(hsv.h - target.h)
        )

        return hueDiff <= hueTol &&
               abs(hsv.s - target.s) <= satTol &&
               abs(hsv.v - target.v) <= valTol
    }

    private fun findRegions(mask: BooleanArray, width: Int, height: Int): List<DetectedRegion> {
        val visited = BooleanArray(mask.size)
        val regions = mutableListOf<DetectedRegion>()

        for (y in 0 until height) {
            for (x in 0 until width) {
                val idx = y * width + x
                if (mask[idx] && !visited[idx]) {
                    // Flood fill to find region bounds
                    var minX = x
                    var maxX = x
                    var minY = y
                    var maxY = y
                    var pixelCount = 0

                    val queue = ArrayDeque<Pair<Int, Int>>()
                    queue.add(Pair(x, y))

                    while (queue.isNotEmpty()) {
                        val (cx, cy) = queue.removeFirst()
                        val cidx = cy * width + cx

                        if (cx < 0 || cx >= width || cy < 0 || cy >= height) continue
                        if (!mask[cidx] || visited[cidx]) continue

                        visited[cidx] = true
                        pixelCount++

                        minX = min(minX, cx)
                        maxX = max(maxX, cx)
                        minY = min(minY, cy)
                        maxY = max(maxY, cy)

                        // Add neighbors (4-connectivity)
                        queue.add(Pair(cx + 1, cy))
                        queue.add(Pair(cx - 1, cy))
                        queue.add(Pair(cx, cy + 1))
                        queue.add(Pair(cx, cy - 1))
                    }

                    // Only add if region is significant
                    val regionWidth = maxX - minX + 1
                    val regionHeight = maxY - minY + 1
                    val area = regionWidth * regionHeight

                    if (area >= 25) { // Minimum 5x5 area
                        val density = pixelCount.toDouble() / area
                        regions.add(
                            DetectedRegion(
                                x = minX,
                                y = minY,
                                width = regionWidth,
                                height = regionHeight,
                                confidence = density.coerceIn(0.0, 1.0),
                                matchedColorIndex = 0
                            )
                        )
                    }
                }
            }
        }

        return regions
    }
}
