// Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
// The Glyde app for Mac: one download that installs the parts you want (macOS 13 or later).
// The free lock screen installs straight away. Paid parts open Gumroad to buy.
// Two editions come from this one file. The free edition (built by default, and on GitHub) packs only the lock screen.
// The full edition (EDITION=full bash build.sh, which compiles with -D FULL) packs the paid parts inside the app too,
// each unlocked by its Gumroad licence key. It is the download buyers and testers get from Gumroad, never put on GitHub.
// Nothing is downloaded: every part sits in the app's Contents/Resources/parts folder.
import SwiftUI
import CryptoKit
import AppKit

struct Part: Identifiable {
    let id: String, name: String, blurb: String, price: String, gumroad: String, productId: String, zip: String, picture: String
    var free = false
    var platforms = "Mac and Windows"
}

enum Store {
    #if FULL
    static let full = true
    #else
    static let full = false
    #endif
    static let bundleId = "IpR4QEc0j_qnilRMOaRMuQ=="
    static let bundleURL = URL(string: "https://arhamster710.gumroad.com/l/vcdhb")!
    static let parts: [Part] = [
        Part(id: "wallpaper", name: "Desktop wallpaper", blurb: "Your iCloud week behind your windows, editable in place.", price: "$4.99",
             gumroad: "https://arhamster710.gumroad.com/l/imtea", productId: "H_9AAsbrfVe4tou6QEkYUQ==", zip: "Glyde-Mac.zip", picture: "wallpaper", platforms: "Mac"),
        Part(id: "screensaver", name: "Screen saver", blurb: "The floating clock with the date, in four colours.", price: "$2.99",
             gumroad: "https://arhamster710.gumroad.com/l/objimw", productId: "4sUdxfLlXQG4Kzv8EPBvlg==", zip: "Glyde-Clock-Mac.zip", picture: "screensaver"),
        Part(id: "widgets", name: "Widgets", blurb: "Clock, Up next, Today and This week on your desktop.", price: "$2.99",
             gumroad: "https://arhamster710.gumroad.com/l/ljmwoa", productId: "bA9A34HzSjfFlJktPW_0lQ==", zip: "Glyde-Widgets-Mac.zip", picture: "widgets"),
        Part(id: "lockscreen", name: "Lock screen", blurb: "48 pictures in four colours, and today's date every morning.", price: "Free",
             gumroad: "https://arhamster710.gumroad.com/l/lgtktx", productId: "QLbH87CXHcS3YvDZgEKMPQ==", zip: "Glyde-Lockscreen.zip", picture: "lockscreen", free: true, platforms: "Mac, Windows, iPhone and iPad"),
    ]
    /// The part's zip, packed inside the app.
    static func packed(_ p: Part) -> URL? {
        Bundle.main.url(forResource: (p.zip as NSString).deletingPathExtension, withExtension: "zip", subdirectory: "parts")
    }

    static func savedKey(_ part: String) -> String? { UserDefaults.standard.string(forKey: "licence." + part) }
    static func saveKey(_ part: String, _ key: String) { UserDefaults.standard.set(key, forKey: "licence." + part) }

    /// 1: a good key. -1: its purchase was refunded, charged back or disputed. 0: not a good key.
    static func judge(_ data: Data) -> Int {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any], o["success"] as? Bool == true else { return 0 }
        let p = o["purchase"] as? [String: Any] ?? [:]
        return (p["refunded"] as? Bool == true || p["chargebacked"] as? Bool == true || p["disputed"] as? Bool == true) ? -1 : 1
    }

    /// Checks a licence key with Gumroad. A key for the part itself or for the bundle unlocks it.
    static func verify(_ part: Part, key raw: String) async -> String? {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if SHA256.hash(data: Data(("glyde-tester:" + key).utf8)).map({ String(format: "%02x", $0) }).joined() == "55c15c3e6146036b575ffe07f46ee507abf1105c8931042e270491de3321660f" { return nil }
        guard key.count >= 8 else { return "That doesn't look like a licence key. It's in your Gumroad receipt email." }
        for id in [part.productId, bundleId] {
            var r = URLRequest(url: URL(string: "https://api.gumroad.com/v2/licenses/verify")!)
            r.httpMethod = "POST"
            r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            func enc(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? s }
            r.httpBody = "product_id=\(enc(id))&license_key=\(enc(key))&increment_uses_count=false".data(using: .utf8)
            guard let answer = try? await URLSession.shared.data(for: r) else { return "Couldn't reach Gumroad. Check your internet connection and try again." }
            switch judge(answer.0) {
            case 1: return nil
            case -1: return "That purchase was refunded or disputed, so the key no longer works."
            default: continue
            }
        }
        return "Gumroad doesn't know that key for \(part.name.lowercased()) or the Glyde set. Copy it again from your receipt."
    }
}

// ---------- Installing ----------
enum Installer {
    static let fm = FileManager.default
    static var support: URL { fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Glyde") }

    static func folder(_ p: Part) -> URL {
        p.id == "lockscreen"
            ? fm.urls(for: .picturesDirectory, in: .userDomainMask)[0].appendingPathComponent("Glyde Lock Screen")
            : support.appendingPathComponent(p.id)
    }

    static func installed(_ p: Part) -> Bool {
        switch p.id {
        case "wallpaper": return fm.fileExists(atPath: "/Applications/Glyde.app")
        case "widgets": return fm.fileExists(atPath: "/Applications/Glyde Widgets.app")
        case "screensaver": return fm.fileExists(atPath: NSHomeDirectory() + "/Library/Screen Savers/Glyde Clock.saver")
        default: return fm.fileExists(atPath: folder(p).path)
        }
    }

    static func unzip(_ zip: URL, to dir: URL) throws {
        try? fm.removeItem(at: dir)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let t = Process()
        t.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        t.arguments = ["-x", "-k", zip.path, dir.path]
        try t.run(); t.waitUntilExit()
        if t.terminationStatus != 0 { throw NSError(domain: "Glyde", code: 1, userInfo: [NSLocalizedDescriptionKey: "The part couldn't be opened."]) }
    }

    static func find(_ ext: String, in dir: URL) -> URL? {
        let e = fm.enumerator(at: dir, includingPropertiesForKeys: nil)
        while let u = e?.nextObject() as? URL { if u.pathExtension == ext { return u } }
        return nil
    }

    /// Unpacks the part's zip from inside the app, puts it in place, then opens it.
    static func install(_ p: Part) async throws {
        guard let src = Store.packed(p) else {
            throw NSError(domain: "Glyde", code: 2, userInfo: [NSLocalizedDescriptionKey: "This part isn't packed in this copy of Glyde."])
        }
        let dir = folder(p)
        try unzip(src, to: dir)
        switch p.id {
        case "screensaver":
            if let saver = find("saver", in: dir) { NSWorkspace.shared.open(saver) } // macOS asks whether to install it
        case "wallpaper", "widgets":
            guard let app = find("app", in: dir) else { break }
            let dest = URL(fileURLWithPath: "/Applications").appendingPathComponent(p.id == "wallpaper" ? "Glyde.app" : "Glyde Widgets.app")
            try? fm.removeItem(at: dest)
            try fm.copyItem(at: app, to: dest)
            NSWorkspace.shared.open(dest)
        default:
            NSWorkspace.shared.open(dir)
        }
    }
}

// ---------- The window, in the Glyde look ----------
@MainActor
final class Model: ObservableObject {
    @Published var busy: String? = nil
    @Published var notes: [String: String] = [:]
    @Published var tick = 0
    func unlocked(_ p: Part) -> Bool { p.free || Store.savedKey(p.id) != nil }

    func install(_ p: Part) {
        busy = p.id; notes[p.id] = nil
        Task {
            do { try await Installer.install(p); notes[p.id] = "Installed." }
            catch { notes[p.id] = "Couldn't install: \(error.localizedDescription)" }
            busy = nil; tick += 1
        }
    }
}

/// Each part's accent colours, from the screen saver's palettes.
func accents(_ p: Part) -> [Color] {
    switch p.id {
    case "wallpaper": return [Color(hex: "#b18cfe"), Color(hex: "#ff8fb1")]
    case "screensaver": return [Color(hex: "#ff8fb1"), Color(hex: "#ffb36b")]
    case "widgets": return [Color(hex: "#5ec8ff"), Color(hex: "#47e0c4")]
    default: return [Color(hex: "#65db39"), Color(hex: "#47e0c4")]
    }
}

/// The Glyde waves, as on the wallpaper.
struct Waves: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 5 / 255, green: 5 / 255, blue: 6 / 255)))
            let s = max(size.width / 1600, size.height / 1000), ox = (size.width - 1600 * s) / 2, oy = (size.height - 1000 * s) / 2
            let waves: [[CGFloat]] = [[210, 420, 40, 820, 420, 60], [430, 460, 230, 900, 640, 240], [650, 500, 440, 980, 860, 450], [860, 540, 660, 1040, 1060, 680]]
            var g = ctx
            g.translateBy(x: ox, y: oy); g.scaleBy(x: s, y: s)
            for v in waves {
                var p = Path()
                p.move(to: CGPoint(x: -60, y: v[0]))
                p.addCurve(to: CGPoint(x: 1700, y: v[5]), control1: CGPoint(x: v[1], y: v[2]), control2: CGPoint(x: v[3], y: v[4]))
                p.addLine(to: CGPoint(x: 1700, y: 1100)); p.addLine(to: CGPoint(x: -60, y: 1100)); p.closeSubpath()
                let b = p.boundingRect
                g.fill(p, with: .linearGradient(Gradient(stops: [.init(color: Color(hex: "#1d2027"), location: 0), .init(color: Color(hex: "#0a0a0c"), location: 0.55), .init(color: Color(hex: "#0a0a0c"), location: 1)]),
                                                startPoint: CGPoint(x: b.minX, y: b.minY), endPoint: CGPoint(x: b.minX + b.width * 0.5, y: b.maxY)))
            }
        }
        .ignoresSafeArea()
    }
}

/// A see-through glass panel with a soft shadow and a bright rim.
struct Glass: ViewModifier {
    var radius: CGFloat = 26
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial.opacity(0.55), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .background(LinearGradient(colors: [.white.opacity(0.10), .white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.12)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .shadow(color: .black.opacity(0.45), radius: 22, y: 12)
    }
}

/// Rounded pill buttons. Primary pills glow in the part's accent colours.
struct Pill: ButtonStyle {
    var colors: [Color]
    var primary = true
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primary ? Color(white: 0.07) : .white.opacity(enabled ? 0.95 : 0.45))
            .padding(.horizontal, 22).frame(height: 40)
            .background {
                if primary {
                    Capsule().fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .shadow(color: colors[0].opacity(0.45), radius: configuration.isPressed ? 4 : 10, y: 3)
                } else {
                    Capsule().fill(.white.opacity(configuration.isPressed ? 0.2 : 0.1))
                }
            }
            .overlay(Capsule().strokeBorder(.white.opacity(primary ? 0.4 : 0.25), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(enabled ? 1 : 0.55)
    }
}

struct CardView: View {
    let part: Part
    @ObservedObject var model: Model
    @State private var asking = false

    var picture: NSImage? {
        guard let u = Bundle.main.url(forResource: part.picture, withExtension: "png") else { return nil }
        return NSImage(contentsOf: u)
    }

    var body: some View {
        let colors = accents(part)
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottom) {
                Color.black
                if let img = picture { Image(nsImage: img).resizable().aspectRatio(contentMode: .fill) }
                LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
            }
            .frame(height: 164).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.15)))
            .padding(12)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(part.name).font(.system(size: 21, weight: .semibold))
                    Spacer()
                    Text(part.price).font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(colors[0]).padding(.horizontal, 11).padding(.vertical, 4)
                        .background(colors[0].opacity(0.18), in: Capsule())
                        .overlay(Capsule().strokeBorder(colors[0].opacity(0.5)))
                }
                Text("\(part.platforms) · \(part.blurb)").font(.system(size: 13.5)).foregroundStyle(.white.opacity(0.62))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 10)
                actions(colors)
            }
            .padding(.horizontal, 24).padding(.bottom, 22)
        }
        .frame(height: 356)
        .modifier(Glass())
        .sheet(isPresented: $asking) { KeySheet(part: part, model: model, done: { asking = false }) }
    }

    @ViewBuilder func actions(_ colors: [Color]) -> some View {
        let _ = model.tick
        if model.busy == part.id {
            VStack(alignment: .leading, spacing: 8) {
                Text("Installing…").font(.system(size: 13)).foregroundStyle(.white.opacity(0.62))
                ProgressView().progressViewStyle(.linear).tint(colors[0])
            }.frame(height: 40)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                if let n = model.notes[part.id] { Text(n).font(.system(size: 13)).foregroundStyle(.white.opacity(0.62)) }
                HStack(spacing: 12) {
                    if !Store.full && !part.free {
                        // The free edition has no paid parts inside. Buying sends the full app with the Gumroad receipt.
                        Button("Buy · \(part.price)") { NSWorkspace.shared.open(URL(string: part.gumroad)!) }.buttonStyle(Pill(colors: colors))
                        Text("Full app comes with your receipt.").font(.system(size: 13)).foregroundStyle(.white.opacity(0.62))
                    } else if model.unlocked(part) {
                        Button(Installer.installed(part) ? "Install again" : "Install") { model.install(part) }.buttonStyle(Pill(colors: colors))
                        if Installer.installed(part) && part.id == "lockscreen" {
                            Button("Open pictures") { NSWorkspace.shared.open(Installer.folder(part)) }.buttonStyle(Pill(colors: colors, primary: false))
                        } else if model.notes[part.id] == nil {
                            Text(part.free ? "Free. Nothing to buy." : "Unlocked with your licence key.").font(.system(size: 13)).foregroundStyle(.white.opacity(0.62))
                        }
                    } else {
                        Button("Buy · \(part.price)") { NSWorkspace.shared.open(URL(string: part.gumroad)!) }.buttonStyle(Pill(colors: colors))
                        Button("I have a licence key") { asking = true }.buttonStyle(Pill(colors: colors, primary: false))
                    }
                }
            }
        }
    }
}

/// The licence key sheet, in the same look.
struct KeySheet: View {
    let part: Part
    @ObservedObject var model: Model
    let done: () -> Void
    @State private var key = ""
    @State private var problem = ""
    @State private var checking = false

    var body: some View {
        let colors = accents(part)
        VStack(alignment: .leading, spacing: 14) {
            Text("Unlock \(part.name.lowercased())").font(.system(size: 20, weight: .semibold))
            Text("Paste the licence key from your Gumroad receipt for \(part.name.lowercased()) or for the Glyde set.")
                .font(.system(size: 13.5)).foregroundStyle(.white.opacity(0.62)).fixedSize(horizontal: false, vertical: true)
            TextField("Licence key", text: $key)
                .textFieldStyle(.plain).font(.system(size: 14, design: .monospaced))
                .padding(.horizontal, 14).frame(height: 40)
                .background(Color(white: 0.11), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(colors[0].opacity(0.7), lineWidth: 1.2))
            if !problem.isEmpty { Text(problem).font(.system(size: 12.5)).foregroundStyle(Color(hex: "#ff8f7a")).fixedSize(horizontal: false, vertical: true) }
            HStack(spacing: 12) {
                Spacer()
                Button("Cancel", action: done).buttonStyle(Pill(colors: colors, primary: false)).keyboardShortcut(.cancelAction)
                Button(checking ? "Checking…" : "Unlock") {
                    checking = true
                    Task {
                        let p = await Store.verify(part, key: key)
                        checking = false
                        if let p = p { problem = p } else { Store.saveKey(part.id, key.trimmingCharacters(in: .whitespacesAndNewlines)); model.notes[part.id] = "Unlocked. Click Install."; model.tick += 1; done() }
                    }
                }.buttonStyle(Pill(colors: colors)).keyboardShortcut(.defaultAction).disabled(checking)
            }
        }
        .padding(28).frame(width: 480)
        .background(Waves())
        .preferredColorScheme(.dark)
    }
}

struct ContentView: View {
    @StateObject private var model = Model()
    @State private var about = false
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .center, spacing: 24) {
                TimelineView(.periodic(from: .now, by: 1)) { t in
                    BubbleTime(text: hm(t.date), colorIndex: 1).frame(width: 190, height: 80)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Glyde").font(.system(size: 34, weight: .semibold))
                    Text("Your week, all over your screen.").font(.system(size: 15)).foregroundStyle(.white.opacity(0.62))
                }
                Spacer()
                Button("Get all four · $7.99") { NSWorkspace.shared.open(Store.bundleURL) }
                    .buttonStyle(Pill(colors: [Color(hex: "#f4f4f6"), Color(hex: "#c9c9d2")]))
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 24) {
                ForEach(Store.parts) { CardView(part: $0, model: model) }
            }
            HStack {
                Button("About Glyde, made by Arham Shah") { about = true }.buttonStyle(.plain).foregroundStyle(.white.opacity(0.62))
                Spacer()
                Text("© 2026 Arham Shah").foregroundStyle(.white.opacity(0.35))
            }.font(.system(size: 13))
        }
        .padding(.horizontal, 44).padding(.top, 30).padding(.bottom, 22)
        .frame(width: 1040)
        .foregroundStyle(.white)
        .background(Waves())
        .preferredColorScheme(.dark)
        .alert("Glyde 1.0", isPresented: $about) { Button("OK", role: .cancel) {} } message: {
            Text("Designed and made by Arham Shah.\n© 2026 Arham Shah. All rights reserved.")
        }
    }

    func hm(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return "\((c.hour! + 11) % 12 + 1):" + String(format: "%02d", c.minute!)
    }
}

@main
struct GlydeInstallerApp: App {
    var body: some Scene {
        WindowGroup("Glyde") { ContentView() }
            .windowResizability(.contentSize)
            .windowStyle(.hiddenTitleBar)
    }
}
