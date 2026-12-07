import AVFoundation
import CoreGraphics
import CoreVideo
import Foundation

// Generates a crisp 10-second 640x360 30fps H.264 MP4 with vivid, smoothly
// sweeping left-to-right color scenes so Simulator recording visibly proves
// real-time ambient top-bar light reflection tracking live video frames.
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "demo.mp4"
let url = URL(fileURLWithPath: outPath)
try? FileManager.default.removeItem(at: url)

let width = 640
let height = 360
let fps: Int32 = 30
let totalFrames = 300 // 10 seconds

let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let settings: [String: Any] = [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: width,
    AVVideoHeightKey: height,
]
let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
input.expectsMediaDataInRealTime = false
let attrs: [String: Any] = [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width,
    kCVPixelBufferHeightKey as String: height,
]
let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: input,
    sourcePixelBufferAttributes: attrs
)

writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)

struct RGB { let r: Double; let g: Double; let b: Double }
func lerpRGB(_ a: RGB, _ b: RGB, _ t: Double) -> RGB {
    let c = max(0.0, min(1.0, t))
    return RGB(r: a.r + (b.r - a.r) * c, g: a.g + (b.g - a.g) * c, b: a.b + (b.b - a.b) * c)
}

// Keyframe pairs (leftColor, rightColor) cycling every ~2.5s
let scenes: [(RGB, RGB)] = [
    (RGB(r: 0.10, g: 0.82, b: 0.98), RGB(r: 0.96, g: 0.22, b: 0.62)), // Cyan left | Pink right
    (RGB(r: 0.98, g: 0.92, b: 0.72), RGB(r: 0.14, g: 0.78, b: 0.45)), // Warm Sunlight left | Emerald right
    (RGB(r: 0.98, g: 0.45, b: 0.12), RGB(r: 0.25, g: 0.28, b: 0.95)), // Sunset Orange left | Royal Blue right
    (RGB(r: 0.95, g: 0.22, b: 0.58), RGB(r: 0.12, g: 0.85, b: 0.96)), // Pink left | Cyan right
    (RGB(r: 0.98, g: 0.96, b: 0.92), RGB(r: 0.18, g: 0.18, b: 0.24)), // Bright White left | Dark Studio right
]

let cs = CGColorSpaceCreateDeviceRGB()

for frame in 0..<totalFrames {
    while !input.isReadyForMoreMediaData {
        Thread.sleep(forTimeInterval: 0.005)
    }
    var pb: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
    guard let buffer = pb else { continue }

    CVPixelBufferLockBaseAddress(buffer, [])
    if let ctx = CGContext(
        data: CVPixelBufferGetBaseAddress(buffer),
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
        space: cs,
        bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    ) {
        let progress = Double(frame) / Double(totalFrames - 1) * Double(scenes.count - 1)
        let idx = min(scenes.count - 2, Int(progress))
        let frac = progress - Double(idx)
        let leftC = lerpRGB(scenes[idx].0, scenes[idx + 1].0, frac)
        let rightC = lerpRGB(scenes[idx].1, scenes[idx + 1].1, frac)

        let colors = [
            CGColor(srgbRed: leftC.r, green: leftC.g, blue: leftC.b, alpha: 1.0),
            CGColor(srgbRed: rightC.r, green: rightC.g, blue: rightC.b, alpha: 1.0),
        ] as CFArray
        if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: Double(height) * 0.5),
                end: CGPoint(x: Double(width), y: Double(height) * 0.5),
                options: []
            )
        }

        // Moving bright spotlight circle sweeping left-to-right across the top edge
        let cx = Double(width) * (0.15 + 0.70 * (0.5 - 0.5 * cos(Double(frame) * 0.06)))
        let cy = Double(height) * 0.72 // CoreGraphics y=height is top of video
        let spotColors = [
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.85),
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.0),
        ] as CFArray
        if let spot = CGGradient(colorsSpace: cs, colors: spotColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(
                spot,
                startCenter: CGPoint(x: cx, y: cy),
                startRadius: 8,
                endCenter: CGPoint(x: cx, y: cy),
                endRadius: 150,
                options: []
            )
        }
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps))
}

input.markAsFinished()
let sem = DispatchSemaphore(value: 0)
writer.finishWriting { sem.signal() }
sem.wait()
print("Generated \(outPath) (\(totalFrames) frames)")
