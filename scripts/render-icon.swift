import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Original "Receiving light" geometry. PNG and SVG share these exact curves.
// Usage: swift scripts/render-icon.swift [output.png|output.svg] [--dark] [--opaque] [--size=1024]
// No arguments retains the original AppIcon.png output. --dark defaults to a transparent
// foreground for the iOS dark appearance slot; --opaque adds the app's ground for proof.
let arguments = Array(CommandLine.arguments.dropFirst())
let dark = arguments.contains("--dark")
let transparent = dark && !arguments.contains("--opaque")
let defaultName = dark ? "AppIconDark.png" : "AppIcon.png"
let output = arguments.first { !$0.hasPrefix("--") }
    ?? "App/Assets.xcassets/AppIcon.appiconset/\(defaultName)"
let size = arguments.first { $0.hasPrefix("--size=") }
    .flatMap { Int($0.dropFirst(7)) } ?? 1024
precondition((1...4096).contains(size), "Invalid image size")
let ground = dark ? "#111A25" : "#F4F6F8"
struct Stop { let hex: String; let alpha: CGFloat; let at: CGFloat }
struct Face {
    let name: String
    let points: [CGFloat] // First pair is M, subsequent groups of six are cubic C coordinates.
    let start: CGPoint
    let end: CGPoint
    let stops: [Stop]
    let opacity: CGFloat
}
func stops(_ colors: [String], _ middle: CGFloat) -> [Stop] {
    [Stop(hex: colors[0], alpha: 1, at: 0), Stop(hex: colors[1], alpha: 1, at: middle), Stop(hex: colors[2], alpha: 1, at: 1)]
}
let faces = [
    Face(name: "far-cupped-petal", points: [249,385, 169,391,117,337,111,261, 104,185,139,126,197,105,
        230,93,259,101,278,128, 218,145,196,187,198,235, 201,303,232,342,265,368, 275,379,266,384,249,385],
        start: CGPoint(x:125,y:358), end: CGPoint(x:248,y:111),
        stops: stops(dark ? ["#4A79B4","#6B9CCB","#A3D5E3"] : ["#345F91","#537DB9","#8ABDD4"], 0.56), opacity:1),
    Face(name: "near-receiving-petal", points: [151,283, 194,318,241,332,281,315, 323,296,347,261,359,217,
        368,180,388,167,410,180, 443,224,424,292,387,339, 344,393,280,418,218,399, 183,389,159,353,151,283],
        start: CGPoint(x:211,y:403), end: CGPoint(x:382,y:178),
        stops: stops(dark ? ["#4778AF","#76BFCE","#B0DEE3"] : ["#345F91","#65B8CA","#9BD4D9"], 0.48), opacity:0.94),
    Face(name: "broad-turned-lip", points: [184,321, 220,347,265,351,308,330, 350,310,384,273,405,227,
        394,282,362,324,320,349, 277,375,225,374,184,321],
        start: CGPoint(x:210,y:366), end: CGPoint(x:391,y:226),
        stops: [Stop(hex:"#A8D4DF",alpha:0,at:0), Stop(hex:dark ? "#EDF6FB" : "#E8EFF5",alpha:dark ? 0.68 : 0.76,at:1)], opacity:1)
]
func number(_ value: CGFloat) -> String { value == value.rounded() ? String(Int(value)) : String(Double(value)) }
if output.lowercased().hasSuffix(".svg") {
    var svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 512 512\">\n  <defs>\n"
    for f in faces {
        svg += "    <linearGradient id=\"\(f.name)-light\" gradientUnits=\"userSpaceOnUse\" x1=\"\(number(f.start.x))\" y1=\"\(number(f.start.y))\" x2=\"\(number(f.end.x))\" y2=\"\(number(f.end.y))\">\n"
        for s in f.stops { svg += "      <stop offset=\"\(number(s.at))\" stop-color=\"\(s.hex)\" stop-opacity=\"\(number(s.alpha))\"/>\n" }
        svg += "    </linearGradient>\n"
    }
    svg += "  </defs>\n"
    if !transparent { svg += "  <g id=\"opaque-ground\"><rect x=\"0\" y=\"0\" width=\"512\" height=\"512\" fill=\"\(ground)\"/></g>\n" }
    svg += "  <g id=\"receiving-light\">\n"
    for f in faces {
        var d = "M \(number(f.points[0])) \(number(f.points[1]))"
        for i in stride(from:2,to:f.points.count,by:6) { d += " C " + f.points[i..<i+6].map(number).joined(separator:" ") }
        svg += "    <path id=\"\(f.name)\" d=\"\(d) Z\" fill=\"url(#\(f.name)-light)\" fill-opacity=\"\(number(f.opacity))\"/>\n"
    }
    try (svg + "  </g>\n</svg>\n").write(toFile:output,atomically:true,encoding:.utf8)
} else {
    let space = CGColorSpace(name:CGColorSpace.sRGB)!
    func color(_ hex:String, _ alpha:CGFloat=1) -> CGColor {
        let n=UInt32(hex.dropFirst(),radix:16)!
        return CGColor(colorSpace:space,components:[CGFloat((n>>16)&255)/255,CGFloat((n>>8)&255)/255,CGFloat(n&255)/255,alpha])!
    }
    let alpha:CGImageAlphaInfo = transparent ? .premultipliedLast : .noneSkipLast
    let context = CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:size*4,
                            space:space,bitmapInfo:alpha.rawValue)!
    context.translateBy(x:0,y:CGFloat(size)); context.scaleBy(x:CGFloat(size)/512,y:-CGFloat(size)/512)
    if !transparent { context.setFillColor(color(ground)); context.fill(CGRect(x:0,y:0,width:512,height:512)) }
    for f in faces {
        let p=CGMutablePath();p.move(to:CGPoint(x:f.points[0],y:f.points[1]))
        for i in stride(from:2,to:f.points.count,by:6) {
            p.addCurve(to:CGPoint(x:f.points[i+4],y:f.points[i+5]),
                       control1:CGPoint(x:f.points[i],y:f.points[i+1]),control2:CGPoint(x:f.points[i+2],y:f.points[i+3]))
        }
        p.closeSubpath();context.saveGState();context.setAlpha(f.opacity);context.addPath(p);context.clip()
        let gradient=CGGradient(colorsSpace:space,colors:f.stops.map{color($0.hex,$0.alpha)} as CFArray,locations:f.stops.map(\.at))!
        context.drawLinearGradient(gradient,start:f.start,end:f.end,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        context.restoreGState()
    }
    let destination=CGImageDestinationCreateWithURL(URL(fileURLWithPath:output) as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(destination,context.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(destination),"Cannot write icon")
}
print(output)
