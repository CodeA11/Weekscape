// Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
// The wallpaper's digit drawings for SwiftUI (shared with the Glyde widgets).
// Digits are drawn at width 100 and height 162, as one thick round line each, like the wallpaper.
import SwiftUI

enum Glyphs {
    static let height: CGFloat = 162, pen: CGFloat = 40, overlap: CGFloat = 0.14
    static let paths: [Character: String] = [
        "0": "M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 L 80 112 C 80 128.569 66.569 142 50 142 C 33.431 142 20 128.569 20 112 Z",
        "1": "M 20 36.8 L 48 20 L 48 142",
        "2": "M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 C 80 87.1 20 95.64 20 142 L 80 142",
        "3": "M 20 44.4 C 22.902 28.94 37.331 18.366 53.008 20.211 C 68.684 22.055 80.244 35.688 79.451 51.396 C 78.658 67.104 65.783 79.512 50 79.78 C 65.63 80.163 78.356 92.928 79.244 109.114 C 80.132 125.301 68.884 139.481 53.397 141.699 C 37.91 143.917 23.376 133.43 20 117.6",
        "4": "M 33.6 20 L 20 95.64 L 80 95.64 M 72 56.6 L 72 142",
        "5": "M 80 20 L 20 20 L 20 72.46 C 60 66.767 80 78.967 80 109.06 C 80 127.252 66.569 142 50 142 C 32.667 142 22.667 139.153 20 133.46",
        "6": "M 76 20 C 38.667 36.267 20 66.933 20 112 C 20 128.569 33.431 142 50 142 C 66.569 142 80 128.569 80 112 L 80 109.78 C 80 93.211 66.569 79.78 50 79.78 C 33.431 79.78 20 93.211 20 109.78",
        "7": "M 20 20 L 80 20 C 60 56.6 48.667 97.267 46 142",
        "8": "M 50 20 C 66.569 20 80 33.382 80 49.89 C 80 66.398 66.569 79.78 50 79.78 C 33.431 79.78 20 66.398 20 49.89 C 20 33.382 33.431 20 50 20 M 50 79.78 C 66.569 79.78 80 93.708 80 110.89 C 80 128.072 66.569 142 50 142 C 33.431 142 20 128.072 20 110.89 C 20 93.708 33.431 79.78 50 79.78",
        "9": "M 24 142 C 61.333 125.733 80 95.067 80 50 C 80 33.431 66.569 20 50 20 C 33.431 20 20 33.431 20 50 L 20 49.78 C 20 66.349 33.431 79.78 50 79.78 C 66.569 79.78 80 66.349 80 49.78",
    ]
    static let tilt: [Double] = [-5, 4, -3, 6]
    static let lift: [CGFloat] = [-0.03, 0.025, -0.02, 0.03]
    static let palettes: [[Color]?] = [
        nil,
        ["#e2e2e6", "#9c9ca4", "#c4c4ca", "#7d7d86"].map(Color.init(hex:)),
        ["#ff8fb1", "#ffb36b", "#ffe066", "#c79bff"].map(Color.init(hex:)),
        ["#5ec8ff", "#3f7cff", "#47e0c4", "#8fb4ff"].map(Color.init(hex:)),
        ["#ff6a52", "#ff9e45", "#ffcf5a", "#ff5fa2"].map(Color.init(hex:)),
    ]
    static let names = ["Glass", "Grey", "Candy", "Ocean", "Sunset"]

    static func width(_ c: Character) -> CGFloat { c == ":" ? 30 : c == "1" ? 68 : 100 }

    static func measure(_ t: String) -> CGFloat {
        let a = Array(t); var u: CGFloat = 0
        for i in a.indices { u += width(a[i]) - (overlaps(a, i) ? 100 * overlap : 0) }
        return u
    }
    static func overlaps(_ a: [Character], _ i: Int) -> Bool { i < a.count - 1 && a[i] != ":" && a[i + 1] != ":" }

    static func path(_ c: Character) -> Path {
        var p = Path()
        guard let s = paths[c] else { return p }
        let t = s.split(separator: " ").map(String.init)
        var i = 0
        func n() -> CGFloat { defer { i += 1 }; return CGFloat(Double(t[i]) ?? 0) }
        while i < t.count {
            let cmd = t[i]; i += 1
            switch cmd {
            case "M": p.move(to: CGPoint(x: n(), y: n()))
            case "L": p.addLine(to: CGPoint(x: n(), y: n()))
            case "C":
                let a = CGPoint(x: n(), y: n()), b = CGPoint(x: n(), y: n()), e = CGPoint(x: n(), y: n())
                p.addCurve(to: e, control1: a, control2: b)
            case "Z": p.closeSubpath()
            default: break
            }
        }
        return p
    }
}

extension Color {
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }
}

/// The time in the wallpaper's floating digits, fitted into whatever space it gets.
struct BubbleTime: View {
    let text: String
    var colorIndex = 0

    var body: some View {
        Canvas { ctx, size in
            let chars = Array(text)
            let units = Glyphs.measure(text)
            let scale = min(size.width / units, size.height / Glyphs.height)
            var x = (size.width - units * scale) / 2
            let top = (size.height - Glyphs.height * scale) / 2
            let pal = Glyphs.palettes[min(max(colorIndex, 0), Glyphs.palettes.count - 1)]
            var shade = 0
            let round = StrokeStyle(lineWidth: Glyphs.pen, lineCap: .round, lineJoin: .round)
            for (i, c) in chars.enumerated() {
                let cw = Glyphs.width(c) * scale
                if c == ":" {
                    let d = Glyphs.pen * 0.6 * scale, cx = x + cw / 2, h = (Glyphs.height - Glyphs.pen) * scale, t = Glyphs.pen / 2 * scale
                    let dot = Color.white.opacity(pal == nil ? 0.6 : 0.85)
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - d / 2, y: top + t + h * 0.24 - d / 2, width: d, height: d)), with: .color(dot))
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - d / 2, y: top + t + h * 0.76 - d / 2, width: d, height: d)), with: .color(dot))
                } else if c.isNumber {
                    let k = shade; shade += 1
                    var g = ctx
                    g.translateBy(x: x + cw / 2, y: top + Glyphs.height * scale / 2 + Glyphs.lift[k % 4] * Glyphs.height * scale)
                    g.rotate(by: .degrees(Glyphs.tilt[k % 4]))
                    g.translateBy(x: -cw / 2, y: -Glyphs.height * scale / 2)
                    g.scaleBy(x: scale, y: scale)
                    let p = Glyphs.path(c)
                    if let pal = pal {
                        g.stroke(p, with: .color(pal[k % pal.count].opacity(0.8)), style: round)
                    } else {
                        // Glass: a soft see-through grey body, a faint light edge, a bright line through the middle.
                        var s = g; s.translateBy(x: 0, y: 4)
                        s.stroke(p, with: .color(.black.opacity(0.22)), style: StrokeStyle(lineWidth: Glyphs.pen + 4, lineCap: .round, lineJoin: .round))
                        g.stroke(p, with: .color(.white.opacity(0.28)), style: StrokeStyle(lineWidth: Glyphs.pen + 2, lineCap: .round, lineJoin: .round))
                        g.stroke(p, with: .color(Color(white: 0.55).opacity(0.78)), style: round)
                        g.stroke(p, with: .color(Color(white: 0.95).opacity(0.38)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                    }
                }
                x += cw - (Glyphs.overlaps(chars, i) ? 100 * Glyphs.overlap * scale : 0)
            }
        }
        .accessibilityLabel(text)
    }
}
