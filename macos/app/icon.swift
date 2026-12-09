import AppKit
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
// rounded square background with gradient
let bg = NSBezierPath(roundedRect: NSRect(x: 40, y: 40, width: 944, height: 944), xRadius: 215, yRadius: 215)
bg.addClip()
NSGradient(colors: [NSColor(red: 0.06, green: 0.09, blue: 0.20, alpha: 1), NSColor(red: 0.08, green: 0.45, blue: 0.62, alpha: 1)])!.draw(in: bg.bounds, angle: -60)
// globe
let c = CGPoint(x: 512, y: 540), r: CGFloat = 300
ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.95).cgColor); ctx.setLineWidth(26)
ctx.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
ctx.setLineWidth(18); ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.55).cgColor)
ctx.strokeEllipse(in: CGRect(x: c.x - r * 0.45, y: c.y - r, width: r * 0.9, height: 2 * r))
ctx.move(to: CGPoint(x: c.x - r, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + r, y: c.y)); ctx.strokePath()
for dy in [-r * 0.5, r * 0.5] {
    let w = sqrt(r * r - dy * dy)
    ctx.move(to: CGPoint(x: c.x - w, y: c.y + dy)); ctx.addLine(to: CGPoint(x: c.x + w, y: c.y + dy)); ctx.strokePath()
}
// "only this app" highlight: a bright pink-cyan dot (the single app) on the globe edge with a ring
let dot = CGPoint(x: c.x + r * 0.72, y: c.y + r * 0.72)
ctx.setFillColor(NSColor(red: 1.0, green: 0.18, blue: 0.40, alpha: 1).cgColor)
ctx.fillEllipse(in: CGRect(x: dot.x - 85, y: dot.y - 85, width: 170, height: 170))
ctx.setStrokeColor(NSColor(red: 0.2, green: 0.95, blue: 0.95, alpha: 1).cgColor); ctx.setLineWidth(18)
ctx.strokeEllipse(in: CGRect(x: dot.x - 105, y: dot.y - 105, width: 210, height: 210))
// play triangle inside the dot (live)
ctx.setFillColor(NSColor.white.cgColor)
ctx.move(to: CGPoint(x: dot.x - 28, y: dot.y - 42)); ctx.addLine(to: CGPoint(x: dot.x - 28, y: dot.y + 42)); ctx.addLine(to: CGPoint(x: dot.x + 48, y: dot.y)); ctx.fillPath()
// bottom label bar
let bar = NSBezierPath(roundedRect: NSRect(x: 272, y: 140, width: 480, height: 90), xRadius: 45, yRadius: 45)
NSColor.white.withAlphaComponent(0.92).setFill(); bar.fill()
let st = NSMutableParagraphStyle(); st.alignment = .center
("ONLY LIVE" as NSString).draw(in: NSRect(x: 272, y: 152, width: 480, height: 70), withAttributes: [.font: NSFont.systemFont(ofSize: 56, weight: .heavy), .foregroundColor: NSColor(red: 0.06, green: 0.09, blue: 0.20, alpha: 1), .paragraphStyle: st])
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "icon1024.png"))
