// Draws Resources/AppIcon.icns. Run from the project root: swift scripts/icon.swift
import AppKit

let iconset = ".tmp/AppIcon.iconset"
try FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)

func draw(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    // The drawing uses a 1024-point canvas.
    NSAffineTransform(transform: AffineTransform(scale: CGFloat(pixels) / 1024)).concat()

    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: NSColor(red: 1, green: 0.55, blue: 0.3, alpha: 1),
               ending: NSColor(red: 0.85, green: 0.2, blue: 0.3, alpha: 1))!.draw(in: tile, angle: -90)

    NSColor.white.set()
    NSBezierPath(roundedRect: NSRect(x: 427, y: 450, width: 170, height: 320), xRadius: 85, yRadius: 85).fill()
    let stand = NSBezierPath()
    stand.appendArc(withCenter: NSPoint(x: 512, y: 530), radius: 155, startAngle: 180, endAngle: 360)
    stand.move(to: NSPoint(x: 512, y: 375))
    stand.line(to: NSPoint(x: 512, y: 270))
    stand.move(to: NSPoint(x: 412, y: 270))
    stand.line(to: NSPoint(x: 612, y: 270))
    stand.lineWidth = 44
    stand.lineCapStyle = .round
    stand.stroke()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: URL(fileURLWithPath: "\(iconset)/icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: URL(fileURLWithPath: "\(iconset)/icon_\(size)x\(size)@2x.png"))
}
let iconutil = try Process.run(
    URL(fileURLWithPath: "/usr/bin/iconutil"), arguments: ["-c", "icns", iconset, "-o", "Resources/AppIcon.icns"])
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
