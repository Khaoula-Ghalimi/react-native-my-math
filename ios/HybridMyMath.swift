import Foundation
import UIKit
import CoreImage
import CoreVideo
import TensorFlowLite
import VisionCamera

class HybridMyMath: HybridMyMathSpec {
  private var interpreter: Interpreter?
  private let imageSize = 640
  private let propsPerDetection = 6
  private let numDetections = 300

  func sum(num1: Double, num2: Double) throws -> Double {
    return num1 + num2
  }

  func sub(num1: Double, num2: Double) throws -> Double {
    return num1 - num2
  }

  func processFrame(width: Double, height: Double) throws -> String {
    return "Processed frame of size \(width)x\(height)"
  }

  func loadYolo() throws -> String {
    if interpreter != nil {
        return "YOLO already loaded ✅"
    }

    guard
        let bundleURL = Bundle.main.url(
        forResource: "MyMathResources",
        withExtension: "bundle"
        ),
        let resourceBundle = Bundle(url: bundleURL),
        let modelPath = resourceBundle.path(
        forResource: "yolo",
        ofType: "tflite"
        )
    else {
        throw NSError(
        domain: "HybridMyMath",
        code: 1001,
        userInfo: [
            NSLocalizedDescriptionKey:
            "yolo.tflite not found in MyMathResources.bundle"
        ]
        )
    }

    var options = Interpreter.Options()
    options.threadCount = 2

    interpreter = try Interpreter(modelPath: modelPath, options: options)
    try interpreter?.allocateTensors()

    let input = try interpreter!.input(at: 0)
    let output = try interpreter!.output(at: 0)

    let msg = """
    YOLO loaded ✅
    Model path: \(modelPath)
    Input shape: \(input.shape.dimensions)
    Output shape: \(output.shape.dimensions)
    Input type: \(input.dataType)
    Output type: \(output.dataType)
    """

    print(msg)
    return msg
    }

  func closeInterpreter() throws {
    interpreter = nil
  }

  func detectImage(path: String) throws -> [Detection] {
    if interpreter == nil {
      _ = try loadYolo()
    }

    let cleanPath = path.replacingOccurrences(of: "file://", with: "")

    guard let image = UIImage(contentsOfFile: cleanPath) else {
      return []
    }

    return try runYoloOnImage(image)
  }

  func detect(frame: HybridFrameSpec) throws -> [Detection] {
    if interpreter == nil {
        _ = try loadYolo()
    }

    guard let nativeFrame = frame as? HybridFrame else {
        return []
    }

    guard nativeFrame.isValid else {
        return []
    }

    guard let pixelBuffer = nativeFrame.pixelBuffer else {
        return []
    }

    let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
    let context = CIContext()

    guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
        return []
    }

    let image = UIImage(cgImage: cgImage)

    return try runYoloOnImage(image)
  }

  private func runYoloOnImage(_ image: UIImage) throws -> [Detection] {
    guard let interpreter = interpreter else {
      return []
    }

    let inputData = try preprocess(image: image)

    try interpreter.copy(inputData, toInputAt: 0)
    try interpreter.invoke()

    let outputTensor = try interpreter.output(at: 0)

    let arr: [Float] = outputTensor.data.withUnsafeBytes { buffer in
      return Array(buffer.bindMemory(to: Float.self))
    }

    var detections: [Detection] = []

    for i in 0..<numDetections {
      let offset = i * propsPerDetection

      if offset + 5 >= arr.count {
        break
      }

      let x1 = arr[offset + 0]
      let y1 = arr[offset + 1]
      let x2 = arr[offset + 2]
      let y2 = arr[offset + 3]
      let score = arr[offset + 4]
      let classId = arr[offset + 5]

      if x1.isFinite &&
          y1.isFinite &&
          x2.isFinite &&
          y2.isFinite &&
          score.isFinite &&
          score > 0.5 {

        detections.append(
          Detection(
            classId: Double(classId),
            confidence: Double(score),
            x1: Double(x1),
            y1: Double(y1),
            x2: Double(x2),
            y2: Double(y2)
          )
        )
      }
    }

    return detections
  }

  private func preprocess(image: UIImage) throws -> Data {
    guard let resized = resize(image: image, width: imageSize, height: imageSize),
          let cgImage = resized.cgImage else {
      throw NSError(
        domain: "HybridMyMath",
        code: 1002,
        userInfo: [NSLocalizedDescriptionKey: "Failed to resize image"]
      )
    }

    let width = imageSize
    let height = imageSize
    let channels = 4

    var rawBytes = [UInt8](repeating: 0, count: width * height * channels)

    guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
            data: &rawBytes,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * channels,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                        CGBitmapInfo.byteOrder32Big.rawValue
          ) else {
      throw NSError(
        domain: "HybridMyMath",
        code: 1003,
        userInfo: [NSLocalizedDescriptionKey: "Could not create CGContext"]
      )
    }

    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

    var data = Data(capacity: width * height * 3 * MemoryLayout<Float>.size)

    for i in stride(from: 0, to: rawBytes.count, by: 4) {
      var r = Float(rawBytes[i]) / 255.0
      var g = Float(rawBytes[i + 1]) / 255.0
      var b = Float(rawBytes[i + 2]) / 255.0

      withUnsafeBytes(of: &r) { data.append(contentsOf: $0) }
      withUnsafeBytes(of: &g) { data.append(contentsOf: $0) }
      withUnsafeBytes(of: &b) { data.append(contentsOf: $0) }
    }

    return data
  }

  private func resize(image: UIImage, width: Int, height: Int) -> UIImage? {
    let size = CGSize(width: width, height: height)
    let renderer = UIGraphicsImageRenderer(size: size)

    return renderer.image { _ in
      image.draw(in: CGRect(origin: .zero, size: size))
    }
  }
}