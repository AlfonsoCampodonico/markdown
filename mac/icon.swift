// The app's icon, as an iconset: swift mac/icon.swift OUT.iconset
import AppKit

let out = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func draw(_ px: Int) -> Data {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let s = CGFloat(px) / 1024
  let tile = NSBezierPath(roundedRect: NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s), xRadius: 185 * s, yRadius: 185 * s)
  NSGradient(starting: NSColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1), ending: NSColor(red: 0.10, green: 0.11, blue: 0.15, alpha: 1))!.draw(in: tile, angle: -90)
  let font = NSFont.systemFont(ofSize: 430 * s, weight: .bold)
  let hash = NSAttributedString(string: "#", attributes: [.font: font, .foregroundColor: NSColor(red: 0.45, green: 0.68, blue: 1, alpha: 1)])
  let m = NSAttributedString(string: "M", attributes: [.font: font, .foregroundColor: NSColor.white])
  let (a, b) = (hash.size(), m.size())
  let x = (1024 * s - a.width - b.width) / 2, y = 512 * s - font.capHeight / 2 + font.descender
  hash.draw(at: NSPoint(x: x, y: y))
  m.draw(at: NSPoint(x: x + a.width, y: y))
  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
  try! draw(size).write(to: URL(fileURLWithPath: "\(out)/icon_\(size)x\(size).png"))
  try! draw(size * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(size)x\(size)@2x.png"))
}
