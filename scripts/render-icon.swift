import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Original vector mark: an open field of attention around a single present point.
// This is code-authored artwork, not an edited or externally sourced image.
let output = CommandLine.arguments.dropFirst().first ?? "App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
let size = 1024
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
context.setFillColor(CGColor(red: 0.208, green: 0.329, blue: 0.255, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: size, height: size))
context.setLineCap(.round)
context.setLineWidth(27)
context.setStrokeColor(CGColor(red: 0.951, green: 0.949, blue: 0.890, alpha: 1))
context.addArc(center: CGPoint(x: 512, y: 512), radius: 276,
               startAngle: -.pi / 4, endAngle: .pi * 1.13, clockwise: false)
context.strokePath()
context.setLineWidth(19)
context.setStrokeColor(CGColor(red: 0.741, green: 0.816, blue: 0.694, alpha: 1))
context.addArc(center: CGPoint(x: 512, y: 512), radius: 184,
               startAngle: .pi * 0.10, endAngle: .pi * 1.59, clockwise: false)
context.strokePath()
context.setFillColor(CGColor(red: 0.886, green: 0.765, blue: 0.557, alpha: 1))
context.fillEllipse(in: CGRect(x: 479, y: 479, width: 66, height: 66))
let image = context.makeImage()!
let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: output) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("Cannot write icon") }
print(output)
