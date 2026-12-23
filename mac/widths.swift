// How wide the Mac's own letters are, as page/widths.txt has them:
//   swift mac/widths.swift > page/widths.txt
import AppKit

let ranges: [ClosedRange<UInt32>] = [0x20...0x17f, 0x2b0...0x2ff, 0x370...0x45f, 0x1e00...0x1eff, 0x2010...0x205e, 0x20a0...0x20bf, 0x2100...0x214f, 0x2190...0x21ff, 0x2200...0x22ff, 0x2300...0x23ff, 0x25a0...0x26ff, 0x2700...0x27ff, 0x2a00...0x2a10]
let size: CGFloat = 15

func width(_ s: String, _ font: NSFont) -> CGFloat {
  CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font])), nil, nil, nil))
}

for face in 0..<4 {
  var font = NSFont.systemFont(ofSize: size, weight: face & 1 == 1 ? .bold : .regular)
  if face & 2 == 2 { font = NSFontManager.shared.convert(font, toHaveTrait: .italicFontMask) }
  for r in ranges {
    let all = r.map { c -> String in
      guard let u = UnicodeScalar(c) else { return "0" }
      // many of one, so that rounding does not show
      return String(Int((width(String(repeating: Character(u), count: 10), font) * 100 / size).rounded()))
    }
    print(face, r.lowerBound, all.joined(separator: " "))
  }
  // letters that stand closer, or further, beside each other
  let ascii = (0x20...0x7e).map { String(UnicodeScalar(UInt8($0))) }
  let alone = ascii.map { width($0, font) }
  for (i, a) in ascii.enumerated() {
    var pairs: [String] = []
    for (j, b) in ascii.enumerated() {
      let more = Int(((width(a + b, font) - alone[i] - alone[j]) * 1000 / size).rounded())
      if abs(more) >= 2 { pairs.append("\(j + 0x20) \(more)") }
    }
    if !pairs.isEmpty { print("pair", face, i + 0x20, pairs.joined(separator: " ")) }
  }
}
print("code", Int((width("xxxxxxxxxx", .monospacedSystemFont(ofSize: size, weight: .regular)) * 100 / size).rounded()))
let words = "The quick brown fox jumps over the lazy dog 0123456789"
let own = width(words, .systemFont(ofSize: size)) / size
for s in [7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 22, 24, 28, 34, 40, 60] {
  print("size", s, Int((width(words, .systemFont(ofSize: CGFloat(s))) / CGFloat(s) / own * 1000).rounded()))
}
