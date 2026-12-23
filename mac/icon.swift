// The app's icon, a heading mark and the text cursor, as an iconset: swift mac/icon.swift OUT.iconset
import AppKit

let out = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func gray(_ v: CGFloat) -> NSColor { NSColor(red: v, green: v, blue: v, alpha: 1) }

// the Mac's icon tile: 824 of 1024 points, its corners eased into the sides
func tilePath() -> NSBezierPath {
  let (lo, hi, r) = (100.0, 924.0, 185.0)
  // each corner by how far a point is from it along the side coming in and the side going out
  let corners: [(CGFloat, CGFloat) -> NSPoint] = [
    { NSPoint(x: hi - $0 * r, y: hi - $1 * r) },
    { NSPoint(x: hi - $1 * r, y: lo + $0 * r) },
    { NSPoint(x: lo + $0 * r, y: lo + $1 * r) },
    { NSPoint(x: lo + $1 * r, y: hi - $0 * r) },
  ]
  let p = NSBezierPath()
  p.move(to: NSPoint(x: 512, y: hi))
  for at in corners {
    p.line(to: at(1.5287, 0))
    p.curve(to: at(0.6699, 0.0655), controlPoint1: at(1.0885, 0), controlPoint2: at(0.8684, 0))
    p.line(to: at(0.6315, 0.0749))
    p.curve(to: at(0.0749, 0.6315), controlPoint1: at(0.3728, 0.1691), controlPoint2: at(0.1691, 0.3728))
    p.curve(to: at(0, 1.5287), controlPoint1: at(0, 0.8684), controlPoint2: at(0, 1.0885))
  }
  p.close()
  return p
}

func draw(_ px: Int) -> Data {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let s = CGFloat(px) / 1024
  let t = NSAffineTransform()
  t.scale(by: s)
  t.concat()
  let tile = tilePath()
  tile.addClip()
  NSGradient(starting: gray(1), ending: gray(0.925))!.draw(in: tile, angle: -90)
  // the heading mark
  gray(0.04).setFill()
  for side in [-88.0, 88.0] {
    NSRect(x: 426 + side - 31, y: 286, width: 62, height: 452).fill()
    NSRect(x: 200, y: 512 + side - 31, width: 452, height: 62).fill()
  }
  // the text cursor after it
  NSColor(red: 0, green: 0.624, blue: 1, alpha: 1).setFill()
  NSRect(x: 724, y: 286, width: 60, height: 452).fill()
  // a hairline, so the white tile holds its shape on a white window
  NSColor(white: 0, alpha: 0.1).setStroke()
  tile.lineWidth = 8
  tile.stroke()
  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
  try! draw(size).write(to: URL(fileURLWithPath: "\(out)/icon_\(size)x\(size).png"))
  try! draw(size * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(size)x\(size)@2x.png"))
}
