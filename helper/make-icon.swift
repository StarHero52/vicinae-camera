import AppKit
let size = NSSize(width: 512, height: 512)
let img = NSImage(size: size)
img.lockFocus()
let rect = NSRect(origin: .zero, size: size).insetBy(dx: 24, dy: 24)
let path = NSBezierPath(roundedRect: rect, xRadius: 110, yRadius: 110)
NSGradient(starting: NSColor(red: 0.20, green: 0.55, blue: 1.0, alpha: 1), ending: NSColor(red: 0.45, green: 0.25, blue: 0.95, alpha: 1))!.draw(in: path, angle: -60)
let cfg = NSImage.SymbolConfiguration(pointSize: 250, weight: .semibold).applying(.init(paletteColors: [.white]))
if let sym = NSImage(systemSymbolName: "camera.fill", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
  let s = sym.size
  sym.draw(in: NSRect(x: (512 - s.width) / 2, y: (512 - s.height) / 2, width: s.width, height: s.height))
}
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
