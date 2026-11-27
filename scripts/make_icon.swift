// Renders the 1024×1024 app icon. Run: swift scripts/make_icon.swift
import AppKit

let size = 1024.0
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
func c(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let space = CGColorSpace(name: CGColorSpace.sRGB)!
// Black, with ocean blue light falling from the surface.
ctx.setFillColor(c(0x000000)); ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
let light = CGGradient(colorsSpace: space, colors: [c(0x1E90FF, 0.55), c(0x1E90FF, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(light, startCenter: CGPoint(x: 512, y: 1100), startRadius: 0, endCenter: CGPoint(x: 512, y: 1100), endRadius: 900, options: [])

// Chunky wave across the top, with a darker lip.
func wave(_ y: CGFloat, _ color: CGColor) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: 0, y: size))
    p.addLine(to: CGPoint(x: 0, y: y))
    for x in stride(from: 0.0, through: size, by: 8) {
        p.addLine(to: CGPoint(x: x, y: y + sin(x / size * 2 * .pi * 1.5) * 34))
    }
    p.addLine(to: CGPoint(x: size, y: size))
    p.closeSubpath()
    ctx.addPath(p); ctx.setFillColor(color); ctx.fillPath()
}
wave(760, c(0x0F5FC2))
wave(800, c(0x1E90FF))

// A big bubble with a shine, rising from a trail of smaller ones.
func bubble(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ w: CGFloat) {
    ctx.setStrokeColor(c(0x8CC8FF)); ctx.setLineWidth(w)
    ctx.strokeEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    ctx.setFillColor(c(0x1E90FF, 0.18)); ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    ctx.setFillColor(c(0xFFFFFF, 0.8))
    ctx.fillEllipse(in: CGRect(x: x - r * 0.55, y: y + r * 0.2, width: r * 0.34, height: r * 0.34))
}
bubble(560, 500, 170, 34)
bubble(400, 255, 70, 22)
bubble(500, 120, 40, 16)
img.unlockFocus()

let rep = NSBitmapImageRep(cgImage: img.cgImage(forProposedRect: nil, context: nil, hints: nil)!)  // then: sips -z 1024 1024 on Retina Macs
rep.size = NSSize(width: size, height: size)
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Deep/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
try! rep.representation(using: .png, properties: [:])!.write(to: out)
print("wrote", out.path)
