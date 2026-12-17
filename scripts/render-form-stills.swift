import CoreGraphics
import Foundation
import ImageIO
import Metal
import UniformTypeIdentifiers

/// Offline stills for WidgetKit, the library and devices without a live Metal
/// surface. Both the geometry and the optics come from the shipping shader.
@main
struct FormStills {
    enum RenderError: Error { case unavailable, encoding, writing }
    static func main() throws {
        let args = CommandLine.arguments
        let root = URL(fileURLWithPath: args[2], isDirectory: true)
        guard let device = MTLCreateSystemDefaultDevice(),
              let studio = ReliefRenderer.Studio(device: device, library: try device.makeLibrary(URL: URL(fileURLWithPath: args[1]))),
              let artist = ReliefRenderer(studio: studio) else { throw RenderError.unavailable }
        let size = 576
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: size, height: size, mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead]
        desc.storageMode = .shared
        guard let target = device.makeTexture(descriptor: desc),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { throw RenderError.unavailable }
        let metadata: [String: Any] = ["author": "xcode", "version": 1]
        func writeContents(_ value: [String: Any], to folder: URL) throws {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
                .write(to: folder.appendingPathComponent("Contents.json"), options: .atomic)
        }
        try writeContents(["info": metadata], to: root)
        for scene in ReliefFrame.Scene.allCases {
            let pose: Double
            switch scene {
            case .hands: pose = 1.45
            case .feet: pose = 2.60
            case .sound: pose = 3.1
            case .sight: pose = 1.7
            case .breath: pose = 3.85
            case .emotion: pose = 4.8
            case .stillWater: pose = 1.6
            case .rain: pose = 3.3
            case .tide: pose = 1.4
            case .reeds: pose = 0.8
            }
            for night in [false, true] {
                let frame = ReliefFrame(scene: scene, seconds: pose, night: night)
                guard let commands = artist.encode(frame, into: target) else { throw RenderError.encoding }
                commands.commit()
                commands.waitUntilCompleted()
                if let error = commands.error { throw error }
                var bytes = Data(count: size * size * 4)
                bytes.withUnsafeMutableBytes { buffer in
                    target.getBytes(buffer.baseAddress!, bytesPerRow: size * 4,
                                    from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
                }
                let name = scene.imageName(night: night)
                let dir = root.appendingPathComponent(name + ".imageset")
                let filename = name + ".png"
                try writeContents(["info": metadata, "images": [["filename": filename, "idiom": "universal", "scale": "1x"]]], to: dir)
                let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
                guard let provider = CGDataProvider(data: bytes as CFData),
                      let image = CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32,
                                          bytesPerRow: size*4, space: space, bitmapInfo: CGBitmapInfo(rawValue: info),
                                          provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
                      let writer = CGImageDestinationCreateWithURL(dir.appendingPathComponent(filename) as CFURL,
                                                                  UTType.png.identifier as CFString, 1, nil)
                else { throw RenderError.writing }
                CGImageDestinationAddImage(writer, image, nil)
                guard CGImageDestinationFinalize(writer) else { throw RenderError.writing }
            }
        }
    }
}
