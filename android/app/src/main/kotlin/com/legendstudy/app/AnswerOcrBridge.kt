package com.legendstudy.app

import android.graphics.BitmapFactory
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Local OCR only. No draft, evaluation, or account mutation. */
class AnswerOcrBridge(messenger: BinaryMessenger) {
    private var busy = false
    init {
        MethodChannel(messenger, "com.legendstudy.app/answer-ocr").setMethodCallHandler { call, reply ->
            if (call.method != "recognize" && call.method != "recognizeTable") { reply.notImplemented(); return@setMethodCallHandler }
            if (busy) { reply.error("BUSY", "Recognition in progress", null); return@setMethodCallHandler }
            try {
                val bytes = call.argument<ByteArray>("bytes") ?: error("Missing image")
                require(bytes.isNotEmpty() && bytes.size <= 20971520)
                val table = call.method == "recognizeTable"
                // Table coordinates refer only to the normalized upright PNG supplied by Dart.
                if (table) require(bytes.size >= 8 && bytes[0] == 0x89.toByte() && bytes[1] == 0x50.toByte() && bytes[2] == 0x4e.toByte() && bytes[3] == 0x47.toByte())
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
                require(bounds.outWidth > 0 && bounds.outHeight > 0 && bounds.outWidth.toLong() * bounds.outHeight <= 20000000)
                val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: error("Invalid image")
                val recognizer = TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build())
                busy = true
                recognizer.process(InputImage.fromBitmap(bitmap, 0))
                    .addOnSuccessListener { text ->
                        val lines = text.textBlocks.flatMap { it.lines }.map { line ->
                            mapOf("text" to line.text,
                                "top" to (line.boundingBox?.top ?: 0).toDouble() / bitmap.height,
                                "height" to (line.boundingBox?.height() ?: 0).toDouble() / bitmap.height)
                        }
                        if (table) {
                            val cells = text.textBlocks.flatMap { it.lines }.flatMap { it.elements }.mapNotNull { element ->
                                val box = element.boundingBox ?: return@mapNotNull null
                                if (box.left < 0 || box.top < 0 || box.right > bitmap.width || box.bottom > bitmap.height || box.width() <= 0 || box.height() <= 0 || element.text.isBlank()) return@mapNotNull null
                                mapOf("text" to element.text,
                                    "left" to box.left.toDouble() / bitmap.width,
                                    "top" to box.top.toDouble() / bitmap.height,
                                    "right" to box.right.toDouble() / bitmap.width,
                                    "bottom" to box.bottom.toDouble() / bitmap.height,
                                    "confidence" to element.confidence?.toDouble(),
                                    "confidenceScope" to "element")
                            }
                            reply.success(mapOf("engine" to "mlkit-korean-elements-v1", "coordinateSpace" to "upright-png-top-left", "width" to bitmap.width, "height" to bitmap.height, "cells" to cells))
                        } else {
                            reply.success(mapOf("engine" to "mlkit-korean", "lines" to lines))
                        }
                    }.addOnFailureListener { reply.error("OCR_FAILED", "Unable to recognize image", null) }
                    .addOnCompleteListener { recognizer.close(); bitmap.recycle(); busy = false }
            } catch (_: Exception) { busy = false; reply.error("OCR_FAILED", "Unable to recognize image", null) }
        }
    }
}
