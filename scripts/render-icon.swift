import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Draw the mark directly at export resolution. The same four folded ellipses
// form the little signature on the title page. Never pre-mask iOS corners.
// Usage: xcrun swift scripts/render-icon.swift [file.png] [--dark] [--size=1024]
let args = Array(CommandLine.arguments.dropFirst())
let dark = args.contains("--dark")
let size = args.first { $0.hasPrefix("--size=") }.flatMap { Int($0.dropFirst(7)) } ?? 1024
let name = dark ? "AppIconDark.png" : "AppIcon.png"
let file = args.first { !$0.hasPrefix("--") } ?? "App/Assets.xcassets/AppIcon.appiconset/" + name
guard size > 0, size < 4097 else { exit(1) }
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let c = CGContext(data:nil, width:size, height:size, bitsPerComponent:8, bytesPerRow:0,
                  space:space, bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ rgb: Int, _ alpha: Double = 1) -> CGColor {
    let channels = [16, 8, 0].map { CGFloat((rgb >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: channels + [CGFloat(alpha)])!
}
func paint(_ colors: [CGColor], _ from: CGPoint, _ to: CGPoint) {
    let gradient = CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil)!
    c.drawLinearGradient(gradient,start:from,end:to,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
}
c.translateBy(x:Double(size)/2,y:Double(size)/2)
c.scaleBy(x:Double(size)/1024,y:Double(size)/1024)
let ink = dark ? 0xFFE3C8 : 0xA56758
let shellLight = dark ? [0xF1AC9D,0xFBC8A6,0xB1DADB,0xB4DDDF] : [0xBF746E,0xDE8E7D,0x68A8BA,0x7AB1BA]
let shellShade = dark ? [0xB6DEE4,0x9EC5D2,0xFFDEB8,0xF5AC9F] : [0x6291A5,0x72A2B4,0xDC9973,0xCC8078]
paint([color(dark ? 0x383434 : 0xFFF9EF),color(dark ? 0x1B292E : 0xF6F5F1)],
      CGPoint(x:-345,y:462),CGPoint(x:350,y:-472))
for i in 0..<4 {
    c.saveGState()
    c.rotate(by: (0.135 + Double(i) * .pi / 4))
    let shell = CGPath(ellipseIn:CGRect(x:-381,y:-248,width:762,height:496),transform:nil)
    let lining = CGPath(ellipseIn:CGRect(x:-322,y:-220,width:644,height:440),transform:nil)
    c.addPath(shell)
    c.addPath(lining)
    c.clip(using:.evenOdd)
    paint([color(shellLight[i],0.96),color(dark ? 0xFFEDDB : 0xF1C89F,0.54),color(shellShade[i],0.98)],
          CGPoint(x:-322,y:52),CGPoint(x:320,y:-58))
    c.restoreGState()
}
c.setFillColor(color(ink,0.94))
c.fillEllipse(in:CGRect(x:-44,y:-44,width:88,height:88))
let output = URL(fileURLWithPath:file)
guard let image = c.makeImage(),
      let writer = CGImageDestinationCreateWithURL(output as CFURL,UTType.png.identifier as CFString,1,nil) else { exit(2) }
CGImageDestinationAddImage(writer,image,nil)
guard CGImageDestinationFinalize(writer) else { exit(3) }
