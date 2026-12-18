package com.lynxd.movexa

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.util.Log
import org.tensorflow.lite.Interpreter
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * On-device 4x manga page upscaler backed by the bundled XLSR model
 * (assets/models/xlsr.tflite, BSD-3-Clause, Qualcomm AI Hub).
 *
 * The model takes a 128x128 RGB float tile (0..1) and returns a 512x512 RGB
 * float tile. Pages are tiled with overlap in a downscaled working copy so the
 * peak memory stays bounded on a 3 GB phone: the detector never allocates a
 * full 4x bitmap of the source page, and each tile is drawn straight into the
 * capped output bitmap.
 */
object MangaAiEnhancer {
    private const val TAG = "MangaAiEnhancer"
    private const val TILE = 128
    private const val SCALE = 4
    private const val OUT_TILE = TILE * SCALE
    private const val OVERLAP = 16
    private const val STRIDE = TILE - OVERLAP * 2

    // Working copy budget (~512x1280 max, 655k px). The model produces 4x
    // that size, so final output is capped by a pixel budget while never
    // dropping below the source resolution. Pages larger than the safe
    // output budget (or with an extreme edge) are copied through unchanged
    // instead of being downscaled into a blurry mess.
    private const val MAX_WORK_WIDTH = 512
    private const val MAX_WORK_PIXELS = 512 * 1280
    private const val MAX_OUTPUT_PIXELS = 8 * 1024 * 1024
    private const val MAX_SOURCE_EDGE = 8192
    private const val JPEG_QUALITY = 95

    private val lock = Any()
    private var interpreter: Interpreter? = null
    private var loadedModelPath: String? = null

    fun enhance(
        inputPath: String,
        modelPath: String,
        outputPath: String,
    ): Map<String, Any> = synchronized(lock) {
        runEnhance(inputPath, modelPath, outputPath)
    }

    fun close() = synchronized(lock) {
        interpreter?.close()
        interpreter = null
        loadedModelPath = null
    }

    private fun interpreterFor(modelPath: String): Interpreter {
        val existing = interpreter
        if (existing != null && loadedModelPath == modelPath) return existing
        existing?.close()
        val file = File(modelPath)
        if (!file.isFile || file.length() <= 0L) {
            throw IllegalStateException("model_missing: ${file.name}")
        }
        val model: MappedByteBuffer = FileInputStream(file).use { stream ->
            stream.channel.map(FileChannel.MapMode.READ_ONLY, 0, file.length())
        }
        val cores = Runtime.getRuntime().availableProcessors()
        val threads = min(4, max(2, cores))
        val options = Interpreter.Options()
            .setNumThreads(threads)
            .setUseXNNPACK(true)
        val created = Interpreter(model, options)
        interpreter = created
        loadedModelPath = modelPath
        return created
    }

    private fun runEnhance(
        inputPath: String,
        modelPath: String,
        outputPath: String,
    ): Map<String, Any> {
        val started = System.currentTimeMillis()
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(inputPath, bounds)
        val sourceWidth = bounds.outWidth
        val sourceHeight = bounds.outHeight
        if (sourceWidth <= 0 || sourceHeight <= 0) {
            throw IllegalArgumentException("decode_failed: cannot read page image")
        }
        val sourcePixels = sourceWidth.toLong() * sourceHeight.toLong()
        val workScale = min(
            1.0,
            min(
                MAX_WORK_WIDTH.toDouble() / sourceWidth,
                sqrt(MAX_WORK_PIXELS.toDouble() / sourcePixels.toDouble()),
            ),
        )
        val workWidth = max(1, (sourceWidth * workScale).roundToInt())
        val workHeight = max(1, (sourceHeight * workScale).roundToInt())
        val rawWidth = workWidth * SCALE
        val rawHeight = workHeight * SCALE
        val passthrough = sourcePixels > MAX_OUTPUT_PIXELS ||
            max(sourceWidth, sourceHeight) > MAX_SOURCE_EDGE ||
            rawWidth < sourceWidth ||
            rawHeight < sourceHeight
        if (passthrough) {
            val target = File(outputPath)
            target.parentFile?.mkdirs()
            val temp = File("$outputPath.tmp")
            var saved = false
            try {
                File(inputPath).copyTo(temp, overwrite = true)
                replaceFile(temp, target)
                saved = true
            } finally {
                if (!saved && temp.exists()) temp.delete()
            }
            val elapsed = System.currentTimeMillis() - started
            Log.i(
                TAG,
                "Enhanced ${sourceWidth}x${sourceHeight} -> " +
                    "${sourceWidth}x${sourceHeight} in ${elapsed}ms " +
                    "(0 tiles, passthrough)",
            )
            return mapOf(
                "path" to target.absolutePath,
                "width" to sourceWidth,
                "height" to sourceHeight,
                "sourceWidth" to sourceWidth,
                "sourceHeight" to sourceHeight,
                "tiles" to 0,
                "ms" to elapsed,
                "passthrough" to true,
            )
        }
        val decodeOptions = BitmapFactory.Options().apply {
            inSampleSize = sampleSizeFor(sourceWidth, sourceHeight, workWidth, workHeight)
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val decodedRaw = BitmapFactory.decodeFile(inputPath, decodeOptions)
            ?: throw IllegalArgumentException("decode_failed: unsupported page image")

        var decoded: Bitmap = decodedRaw
        var tileBitmap: Bitmap? = null
        var outputBitmap: Bitmap? = null
        try {
            if (decoded.width != workWidth || decoded.height != workHeight) {
                val scaled = Bitmap.createScaledBitmap(decoded, workWidth, workHeight, true)
                decoded.recycle()
                decoded = scaled
            }
            val rawPixels = rawWidth.toLong() * rawHeight.toLong()
            val budgetDown = if (rawPixels <= MAX_OUTPUT_PIXELS) {
                1.0
            } else {
                sqrt(MAX_OUTPUT_PIXELS.toDouble() / rawPixels.toDouble())
            }
            // Never emit an image smaller than the source page.
            val keepSource = max(
                sourceWidth.toDouble() / rawWidth,
                sourceHeight.toDouble() / rawHeight,
            )
            val down = min(1.0, max(budgetDown, keepSource))
            val finalWidth = max(1, (rawWidth * down).roundToInt())
            val finalHeight = max(1, (rawHeight * down).roundToInt())
            val outBitmap = Bitmap.createBitmap(finalWidth, finalHeight, Bitmap.Config.ARGB_8888)
            outputBitmap = outBitmap
            val tile = Bitmap.createBitmap(OUT_TILE, OUT_TILE, Bitmap.Config.ARGB_8888)
            tileBitmap = tile

            val canvas = Canvas(outBitmap)
            val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
            val workPixels = IntArray(workWidth * workHeight)
            decoded.getPixels(workPixels, 0, workWidth, 0, 0, workWidth, workHeight)

            val model = interpreterFor(modelPath)
            val inputBuffer =
                ByteBuffer.allocateDirect(TILE * TILE * 3 * 4).order(ByteOrder.nativeOrder())
            val outputBuffer =
                ByteBuffer.allocateDirect(OUT_TILE * OUT_TILE * 3 * 4)
                    .order(ByteOrder.nativeOrder())
            val inputFloats = FloatArray(TILE * TILE * 3)
            val outputFloats = FloatArray(OUT_TILE * OUT_TILE * 3)
            val tileInts = IntArray(OUT_TILE * OUT_TILE)

            val xStarts = tileStarts(workWidth)
            val yStarts = tileStarts(workHeight)
            var tiles = 0
            for (yi in yStarts.indices) {
                val tileY = yStarts[yi]
                val coreTop = if (yi == 0) 0 else midpoint(yStarts[yi - 1], tileY)
                val coreBottom =
                    if (yi == yStarts.lastIndex) workHeight else midpoint(tileY, yStarts[yi + 1])
                if (coreBottom <= coreTop) continue
                for (xi in xStarts.indices) {
                    val tileX = xStarts[xi]
                    val coreLeft = if (xi == 0) 0 else midpoint(xStarts[xi - 1], tileX)
                    val coreRight =
                        if (xi == xStarts.lastIndex) workWidth else midpoint(tileX, xStarts[xi + 1])
                    if (coreRight <= coreLeft) continue

                    fillInput(workPixels, workWidth, workHeight, tileX, tileY, inputFloats)
                    inputBuffer.rewind()
                    inputBuffer.asFloatBuffer().put(inputFloats)
                    outputBuffer.rewind()
                    model.run(inputBuffer, outputBuffer)
                    outputBuffer.rewind()
                    outputBuffer.asFloatBuffer().get(outputFloats)
                    floatsToPixels(outputFloats, tileInts)
                    tile.setPixels(tileInts, 0, OUT_TILE, 0, 0, OUT_TILE, OUT_TILE)

                    val src = Rect(
                        (coreLeft - tileX) * SCALE,
                        (coreTop - tileY) * SCALE,
                        (coreRight - tileX) * SCALE,
                        (coreBottom - tileY) * SCALE,
                    )
                    val dst = RectF(
                        coreLeft * finalWidth.toFloat() / workWidth,
                        coreTop * finalHeight.toFloat() / workHeight,
                        coreRight * finalWidth.toFloat() / workWidth,
                        coreBottom * finalHeight.toFloat() / workHeight,
                    )
                    canvas.drawBitmap(tile, src, dst, paint)
                    tiles++
                }
            }

            val target = File(outputPath)
            target.parentFile?.mkdirs()
            val temp = File("$outputPath.tmp")
            var saved = false
            try {
                FileOutputStream(temp).use { stream ->
                    if (!outBitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, stream)) {
                        throw IllegalStateException("encode_failed: cannot save enhanced page")
                    }
                    stream.flush()
                }
                replaceFile(temp, target)
                saved = true
            } finally {
                if (!saved && temp.exists()) temp.delete()
            }
            val elapsed = System.currentTimeMillis() - started
            Log.i(
                TAG,
                "Enhanced ${sourceWidth}x${sourceHeight} -> ${finalWidth}x${finalHeight} " +
                    "in ${elapsed}ms ($tiles tiles, $workWidth" + "x$workHeight work)",
            )
            return mapOf(
                "path" to target.absolutePath,
                "width" to finalWidth,
                "height" to finalHeight,
                "sourceWidth" to sourceWidth,
                "sourceHeight" to sourceHeight,
                "tiles" to tiles,
                "ms" to elapsed,
            )
        } finally {
            tileBitmap?.recycle()
            outputBitmap?.recycle()
            decoded.recycle()
        }
    }

    private fun replaceFile(temp: File, target: File) {
        if (target.exists()) target.delete()
        if (!temp.renameTo(target)) {
            temp.copyTo(target, overwrite = true)
            temp.delete()
        }
    }

    private fun sampleSizeFor(srcW: Int, srcH: Int, workW: Int, workH: Int): Int {
        var sample = 1
        while (srcW / (sample * 2) >= workW && srcH / (sample * 2) >= workH) {
            sample *= 2
        }
        return sample
    }

    private fun tileStarts(length: Int): IntArray {
        if (length <= TILE) return intArrayOf(0)
        val result = ArrayList<Int>()
        val last = length - TILE
        var start = 0
        while (true) {
            result.add(start)
            if (start >= last) break
            start = min(start + STRIDE, last)
        }
        return result.toIntArray()
    }

    /** Cut between two overlapping tile starts so no source pixel is skipped. */
    private fun midpoint(firstStart: Int, secondStart: Int): Int =
        ((firstStart + TILE + secondStart) / 2).coerceIn(secondStart, firstStart + TILE)

    private fun fillInput(
        pixels: IntArray,
        width: Int,
        height: Int,
        startX: Int,
        startY: Int,
        out: FloatArray,
    ) {
        var offset = 0
        if (startX >= 0 && startY >= 0 && startX + TILE <= width && startY + TILE <= height) {
            for (y in 0 until TILE) {
                val row = (startY + y) * width + startX
                for (x in 0 until TILE) {
                    val color = pixels[row + x]
                    out[offset++] = ((color shr 16) and 0xFF) * (1f / 255f)
                    out[offset++] = ((color shr 8) and 0xFF) * (1f / 255f)
                    out[offset++] = (color and 0xFF) * (1f / 255f)
                }
            }
            return
        }
        // Small pages (< 128 px on an axis) are edge-extended into the tile.
        for (y in 0 until TILE) {
            val sy = (startY + y).coerceIn(0, height - 1)
            val row = sy * width
            for (x in 0 until TILE) {
                val sx = (startX + x).coerceIn(0, width - 1)
                val color = pixels[row + sx]
                out[offset++] = ((color shr 16) and 0xFF) * (1f / 255f)
                out[offset++] = ((color shr 8) and 0xFF) * (1f / 255f)
                out[offset++] = (color and 0xFF) * (1f / 255f)
            }
        }
    }

    private fun floatsToPixels(values: FloatArray, out: IntArray) {
        var i = 0
        var o = 0
        val count = OUT_TILE * OUT_TILE
        while (i < count) {
            val r = (values[o] * 255f + 0.5f).toInt().coerceIn(0, 255)
            val g = (values[o + 1] * 255f + 0.5f).toInt().coerceIn(0, 255)
            val b = (values[o + 2] * 255f + 0.5f).toInt().coerceIn(0, 255)
            out[i] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            i++
            o += 3
        }
    }
}
