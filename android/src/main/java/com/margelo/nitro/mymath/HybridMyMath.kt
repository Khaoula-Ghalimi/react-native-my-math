package com.margelo.nitro.mymath

import android.graphics.Bitmap
import android.graphics.Color
import android.util.Log
import androidx.camera.core.ImageProxy
import com.margelo.nitro.NitroModules
import com.margelo.nitro.camera.HybridFrameSpec
import com.margelo.nitro.camera.public.NativeFrame
import org.tensorflow.lite.DataType
import org.tensorflow.lite.Interpreter
import org.tensorflow.lite.support.common.FileUtil
import org.tensorflow.lite.support.common.ops.NormalizeOp
import org.tensorflow.lite.support.image.ImageProcessor
import org.tensorflow.lite.support.image.TensorImage
import org.tensorflow.lite.support.image.ops.ResizeOp
import org.tensorflow.lite.support.tensorbuffer.TensorBuffer
import android.graphics.BitmapFactory

// data class Detection(
//         val classId: Double,
//         val confidence: Double,
//         val x1: Double,
//         val y1: Double,
//         val x2: Double,
//         val y2: Double,
// )

class HybridMyMath : HybridMyMathSpec() {
    private var interpreter: Interpreter? = null
    override fun sum(num1: Double, num2: Double): Double {
        return num1 + num2
    }
    override fun sub(num1: Double, num2: Double): Double {
        return num1 - num2
    }

    override fun processFrame(width: Double, height: Double): String {
        // This is just a placeholder implementation. You can replace it with actual frame
        // processing logic.
        return "Processed frame of size ${width}x${height}"
    }
    override fun loadYolo(): String {
        if (interpreter != null) {
            return "YOLO already loaded ✅"
        }

        val context = NitroModules.applicationContext ?: return "No Nitro applicationContext ❌"

        val modelBuffer = FileUtil.loadMappedFile(context, "yolo.tflite")
        interpreter = Interpreter(modelBuffer)

        val inputTensor = interpreter!!.getInputTensor(0)
        val outputTensor = interpreter!!.getOutputTensor(0)

        val message =
                """
            YOLO loaded ✅
            Input shape: ${inputTensor.shape().contentToString()}
            Output shape: ${outputTensor.shape().contentToString()}
            Input type: ${inputTensor.dataType()}
            Output type: ${outputTensor.dataType()}
        """.trimIndent()

        Log.d(TAG, message)
        return message
    }
    override fun detect(frame: HybridFrameSpec): Array<Detection> {
        val nativeFrame = frame as? NativeFrame ?: return emptyArray()

        if (interpreter == null) {
            loadYolo()
        }

        val image = nativeFrame.image
        val bitmap = rgbImageProxyToBitmap(image)

        return runYoloOnBitmap(bitmap)
    }
    override fun detectImage(path: String): Array<Detection> {
        if (interpreter == null) {
            loadYolo()
        }

        val cleanPath = path.removePrefix("file://")

        val bitmap = BitmapFactory.decodeFile(cleanPath) ?: return emptyArray()

        return runYoloOnBitmap(bitmap)
    }
    private fun runYoloOnBitmap(bitmap: Bitmap): Array<Detection> {
        val tensorImage = TensorImage(DataType.FLOAT32)
        tensorImage.load(bitmap)

        val imageProcessor =
                ImageProcessor.Builder()
                        .add(ResizeOp(640, 640, ResizeOp.ResizeMethod.BILINEAR))
                        .add(NormalizeOp(0f, 255f))
                        .build()

        val processedImage = imageProcessor.process(tensorImage)

        val output = TensorBuffer.createFixedSize(intArrayOf(1, 6, 300), DataType.FLOAT32)

        interpreter!!.run(processedImage.buffer, output.buffer)

        val arr = output.floatArray
        val detections = mutableListOf<Detection>()

        for (i in 0 until 300) {
            val offset = i * 6

            val x1 = arr[offset + 0]
            val y1 = arr[offset + 1]
            val x2 = arr[offset + 2]
            val y2 = arr[offset + 3]
            val score = arr[offset + 4]
            val classId = arr[offset + 5]

            if (x1.isFinite() &&
                            y1.isFinite() &&
                            x2.isFinite() &&
                            y2.isFinite() &&
                            score.isFinite() &&
                            score > 0.5f
            ) {
                detections.add(
                        Detection(
                                classId = classId.toDouble(),
                                confidence = score.toDouble(),
                                x1 = x1.toDouble(),
                                y1 = y1.toDouble(),
                                x2 = x2.toDouble(),
                                y2 = y2.toDouble()
                        )
                )
            }
        }

        return detections.toTypedArray()
    }
    private fun rgbImageProxyToBitmap(image: ImageProxy): Bitmap {
        val width = image.width
        val height = image.height
        val plane = image.planes[0]
        val buffer = plane.buffer
        val rowStride = plane.rowStride
        val pixelStride = plane.pixelStride

        buffer.rewind()

        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)

        for (y in 0 until height) {
            for (x in 0 until width) {
                val index = y * rowStride + x * pixelStride

                val r = buffer.get(index).toInt() and 0xFF
                val g = buffer.get(index + 1).toInt() and 0xFF
                val b = buffer.get(index + 2).toInt() and 0xFF

                bitmap.setPixel(x, y, Color.rgb(r, g, b))
            }
        }

        return bitmap
    }
}
