package com.arrowfinder.arrow_finder_spike.detection

import android.graphics.Bitmap
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*

class DetectionPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var methodChannel: MethodChannel
    private val detector = ColorDetector()
    private val coroutineScope = CoroutineScope(Dispatchers.Default + SupervisorJob())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel = MethodChannel(binding.binaryMessenger, "arrowfinder/detection")
        methodChannel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        coroutineScope.cancel()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "configure" -> {
                try {
                    @Suppress("UNCHECKED_CAST")
                    val colorsRaw = call.argument<List<Map<String, Any>>>("colors") ?: emptyList()
                    val colors = colorsRaw.map { colorMap ->
                        HSVColor(
                            h = (colorMap["h"] as? Number)?.toFloat() ?: 0f,
                            s = (colorMap["s"] as? Number)?.toFloat() ?: 0f,
                            v = (colorMap["v"] as? Number)?.toFloat() ?: 0f
                        )
                    }
                    val sensitivity = (call.argument<Number>("sensitivity"))?.toFloat() ?: 0.5f
                    detector.configure(colors, sensitivity)
                    result.success(mapOf("status" to "configured"))
                } catch (e: Exception) {
                    result.error("CONFIG_ERROR", e.message, null)
                }
            }

            "setSensitivity" -> {
                val value = (call.argument<Number>("value"))?.toFloat() ?: 0.5f
                detector.setSensitivity(value)
                result.success(mapOf("status" to "updated"))
            }

            "processFrame" -> {
                try {
                    val width = call.argument<Int>("width") ?: 0
                    val height = call.argument<Int>("height") ?: 0
                    val yPlane = call.argument<ByteArray>("yPlane") ?: ByteArray(0)
                    val yRowStride = call.argument<Int>("yRowStride") ?: width
                    val uPlane = call.argument<ByteArray>("uPlane") ?: ByteArray(0)
                    val vPlane = call.argument<ByteArray>("vPlane") ?: ByteArray(0)
                    val uvRowStride = call.argument<Int>("uvRowStride") ?: width / 2
                    val uvPixelStride = call.argument<Int>("uvPixelStride") ?: 1

                    if (width == 0 || height == 0 || yPlane.isEmpty()) {
                        result.error("INVALID_FRAME", "Invalid frame data", null)
                        return
                    }

                    // Process synchronously for lower latency
                    val startTime = System.currentTimeMillis()

                    val bitmap = yuvToBitmap(
                        yPlane, uPlane, vPlane,
                        width, height,
                        yRowStride, uvRowStride, uvPixelStride
                    )

                    if (bitmap == null) {
                        result.error("CONVERSION_ERROR", "Failed to convert frame", null)
                        return
                    }

                    val regions = detector.processFrame(bitmap)
                    val processingTime = System.currentTimeMillis() - startTime

                    val response = mapOf(
                        "regions" to regions.map { it.toMap() },
                        "processingTimeMs" to processingTime,
                        "timestamp" to System.currentTimeMillis(),
                        "frameWidth" to bitmap.width,
                        "frameHeight" to bitmap.height
                    )

                    bitmap.recycle()
                    result.success(response)

                } catch (e: Exception) {
                    result.error("PROCESS_ERROR", e.message, null)
                }
            }

            // Keep old methods for backwards compatibility
            "start" -> {
                try {
                    @Suppress("UNCHECKED_CAST")
                    val colorsRaw = call.argument<List<Map<String, Any>>>("colors") ?: emptyList()
                    val colors = colorsRaw.map { colorMap ->
                        HSVColor(
                            h = (colorMap["h"] as? Number)?.toFloat() ?: 0f,
                            s = (colorMap["s"] as? Number)?.toFloat() ?: 0f,
                            v = (colorMap["v"] as? Number)?.toFloat() ?: 0f
                        )
                    }
                    val sensitivity = (call.argument<Number>("sensitivity"))?.toFloat() ?: 0.5f
                    detector.configure(colors, sensitivity)
                    result.success(mapOf("status" to "configured"))
                } catch (e: Exception) {
                    result.error("CONFIG_ERROR", e.message, null)
                }
            }

            "stop" -> {
                result.success(mapOf("status" to "stopped"))
            }

            else -> result.notImplemented()
        }
    }

    private fun yuvToBitmap(
        yPlane: ByteArray,
        uPlane: ByteArray,
        vPlane: ByteArray,
        width: Int,
        height: Int,
        yRowStride: Int,
        uvRowStride: Int,
        uvPixelStride: Int
    ): Bitmap? {
        try {
            // Process at reduced resolution for speed (sample every 2nd pixel)
            val outWidth = width / 2
            val outHeight = height / 2
            val pixels = IntArray(outWidth * outHeight)

            var outputIndex = 0
            for (j in 0 until height step 2) {
                for (i in 0 until width step 2) {
                    val yIndex = j * yRowStride + i

                    if (yIndex >= yPlane.size) continue

                    val uvIndex = (j / 2) * uvRowStride + (i / 2) * uvPixelStride
                    if (uvIndex >= uPlane.size || uvIndex >= vPlane.size) continue

                    val y = (yPlane[yIndex].toInt() and 0xFF) - 16
                    val u = (uPlane[uvIndex].toInt() and 0xFF) - 128
                    val v = (vPlane[uvIndex].toInt() and 0xFF) - 128

                    // YUV to RGB conversion
                    var r = (1.164f * y + 1.596f * v).toInt()
                    var g = (1.164f * y - 0.392f * u - 0.813f * v).toInt()
                    var b = (1.164f * y + 2.017f * u).toInt()

                    r = r.coerceIn(0, 255)
                    g = g.coerceIn(0, 255)
                    b = b.coerceIn(0, 255)

                    if (outputIndex < pixels.size) {
                        pixels[outputIndex++] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
                    }
                }
            }

            return Bitmap.createBitmap(pixels, outWidth, outHeight, Bitmap.Config.ARGB_8888)
        } catch (e: Exception) {
            android.util.Log.e("DetectionPlugin", "YUV conversion error: ${e.message}")
            return null
        }
    }
}
