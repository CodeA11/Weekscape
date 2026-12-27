// Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
// The Weekscape app for Mac: one download that installs the parts you want (macOS 13 or later).
// The free lock screen installs straight away. Paid parts open Gumroad to buy, then unlock with the licence key from the receipt.
import SwiftUI
import AppKit

struct Part: Identifiable {
    let id: String, name: String, blurb: String, price: String, gumroad: String, productId: String, zip: String, picture: String
    var free = false
    var platforms = "Mac and Windows"
}

enum Store {
    // Where the files come from. The release workflow fills this in with the public repo's latest release.
    static let releaseBase = "__RELEASE_BASE__"
    static let bundleId = "IpR4QEc0j_qnilRMOaRMuQ=="
    static let bundleURL = URL(string: "https://arhamster710.gumroad.com/l/vcdhb")!
    static let parts: [Part] = [
        Part(id: "wallpaper", name: "Desktop wallpaper", blurb: "Your iCloud week behind your windows, editable in place.", price: "$4.99",
             gumroad: "https://arhamster710.gumroad.com/l/imtea", productId: "H_9AAsbrfVe4tou6QEkYUQ==", zip: "Weekscape-Mac.zip", picture: "wallpaper", platforms: "Mac"),
        Part(id: "screensaver", name: "Screen saver", blurb: "The floating clock with the date and your next event.", price: "$2.99",
             gumroad: "https://arhamster710.gumroad.com/l/objimw", productId: "4sUdxfLlXQG4Kzv8EPBvlg==", zip: "Weekscape-Clock-Mac.zip", picture: "screensaver"),
        Part(id: "widgets", name: "Widgets", blurb: "Clock, Up next, Today and This week on your desktop.", price: "$2.99",
             gumroad: "https://arhamster710.gumroad.com/l/ljmwoa", productId: "bA9A34HzSjfFlJktPW_0lQ==", zip: "Weekscape-Widgets-Mac.zip", picture: "widgets"),
        Part(id: "lockscreen", name: "Lock screen", blurb: "48 pictures in four colours, and today's date on demand.", price: "Free",
             gumroad: "https://arhamster710.gumroad.com/l/lgtktx", productId: "QLbH87CXHcS3YvDZgEKMPQ==", zip: "Weekscape-Lockscreen.zip", picture: "lockscreen", free: true, platforms: "Every device"),
    ]
    static var ready: Bool { releaseBase.hasPrefix("https://") }
    static func url(_ file: String) -> URL? { URL(string: releaseBase.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/" + file) }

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
        return "Gumroad doesn't know that key for \(part.name.lowercased()) or the Weekscape set. Copy it again from your receipt."
    }
}

// ---------- Installing ----------
enum Installer {
    static let fm = FileManager.default
    static var support: URL { fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Weekscape") }

    static func folder(_ p: Part) -> URL {
        p.id == "lockscreen"
            ? fm.urls(for: .picturesDirectory, in: .userDomainMask)[0].appendingPathComponent("Weekscape Lock Screen")
            : support.appendingPathComponent(p.id)
    }

    static func installed(_ p: Part) -> Bool {
        switch p.id {
        case "wallpaper": return fm.fileExists(atPath: "/Applications/Weekscape.app")
        case "widgets": return fm.fileExists(atPath: "/Applications/Weekscape Widgets.app")
        case "screensaver": return fm.fileExists(atPath: NSHomeDirectory() + "/Library/Screen Savers/Weekscape Clock.saver")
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
        if t.terminationStatus != 0 { throw NSError(domain: "Weekscape", code: 1, userInfo: [NSLocalizedDescriptionKey: "The download couldn't be opened."]) }
    }

    static func find(_ ext: String, in dir: URL) -> URL? {
        let e = fm.enumerator(at: dir, includingPropertiesForKeys: nil)
        while let u = e?.nextObject() as? URL { if u.pathExtension == ext { return u } }
        return nil
    }

    /// Downloads the part's zip and puts it in place, then opens it.
    static func install(_ p: Part) async throws {
        guard let src = Store.url(p.zip) else { throw NSError(domain: "Weekscape", code: 2) }
        let (tmp, resp) = try await URLSession.shared.download(from: src)
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
            throw NSError(domain: "Weekscape", code: h.statusCode, userInfo: [NSLocalizedDescriptionKey: "The file isn't available yet (error \(h.statusCode))."])
        }
        let dir = folder(p)
        try unzip(tmp, to: dir)
        try? fm.removeItem(at: tmp)
        switch p.id {
        case "screensaver":
            if let saver = find("saver", in: dir) { NSWorkspace.shared.open(saver) } // macOS asks whether to install it
        case "wallpaper", "widgets":
            guard let app = find("app", in: dir) else { break }
            let dest = URL(fileURLWithPath: "/Applications").appendingPathComponent(p.id == "wallpaper" ? "Weekscape.app" : "Weekscape Widgets.app")
            try? fm.removeItem(at: dest)
            try fm.copyItem(at: app, to: dest)
            NSWorkspace.shared.open(dest)
        default:
            NSWorkspace.shared.open(dir)
        }
    }
}

// ---------- The window ----------
@MainActor
final class Model: ObservableObject {
    @Published var busy: String? = nil
    @Published var notes: [String: String] = [:]
    @Published var tick = 0
    func unlocked(_ p: Part) -> Bool { p.free || Store.savedKey(p.id) != nil }

    func install(_ p: Part) {
        guard Store.ready else { notes[p.id] = "Downloads open when Weekscape launches."; return }
        busy = p.id; notes[p.id] = "Downloading…"
        Task {
            do { try await Installer.install(p); notes[p.id] = "Installed." }
            catch { notes[p.id] = "Couldn't install: \(error.localizedDescription)" }
            busy = nil; tick += 1
        }
    }
}

struct CardView: View {
    let part: Part
    @ObservedObject var model: Model
    @State private var asking = false
    @State private var key = ""
    @State private var keyNote = ""
    @State private var checking = false

    var picture: NSImage? {
        guard let u = Bundle.main.url(forResource: part.picture, withExtension: "png") else { return nil }
        return NSImage(contentsOf: u)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Group {
                if let img = picture { Image(nsImage: img).resizable().aspectRatio(contentMode: .fill) } else { Color.black }
            }
            .frame(width: 130, height: 178).clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 6) {
                Text(part.name).font(.system(size: 18, weight: .semibold))
                Text("\(part.price) · \(part.platforms)").foregroundStyle(.secondary)
                Text(part.blurb).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 6)
                if let n = model.notes[part.id] { Text(n).font(.callout).foregroundStyle(.secondary) }
                actions
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(white: 0.1)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.12)))
        .sheet(isPresented: $asking) { keySheet }
    }

    @ViewBuilder var actions: some View {
        let _ = model.tick
        if model.busy == part.id {
            ProgressView().controlSize(.small)
        } else if model.unlocked(part) {
            HStack {
                Button(Installer.installed(part) ? "Install again" : "Install") { model.install(part) }.buttonStyle(.borderedProminent)
                if Installer.installed(part) && part.id == "lockscreen" { Button("Open") { NSWorkspace.shared.open(Installer.folder(part)) } }
            }
        } else {
            HStack {
                Button("Buy · \(part.price)") { NSWorkspace.shared.open(URL(string: part.gumroad)!) }.buttonStyle(.borderedProminent)
                Button("Enter key") { asking = true }.help("Enter the licence key from your Gumroad receipt")
            }
        }
    }

    var keySheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Licence key · \(part.name)").font(.headline)
            Text("Paste the licence key from your Gumroad receipt for \(part.name.lowercased()) or for the Weekscape set.").fixedSize(horizontal: false, vertical: true)
            TextField("Licence key", text: $key).textFieldStyle(.roundedBorder)
            if !keyNote.isEmpty { Text(keyNote).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Spacer()
                Button("Cancel") { asking = false }
                Button(checking ? "Checking…" : "Unlock") {
                    checking = true
                    Task {
                        let problem = await Store.verify(part, key: key)
                        checking = false
                        if let problem = problem { keyNote = problem } else { Store.saveKey(part.id, key.trimmingCharacters(in: .whitespacesAndNewlines)); model.tick += 1; asking = false }
                    }
                }.keyboardShortcut(.defaultAction).disabled(checking)
            }
        }
        .padding(20).frame(width: 420)
    }
}

struct ContentView: View {
    @StateObject private var model = Model()
    @State private var about = false
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weekscape").font(.system(size: 32, weight: .semibold))
                    Text("Your week, all over your screen. Install the parts you want.").foregroundStyle(.secondary)
                }
                Spacer()
                Button("Get all four · $7.99") { NSWorkspace.shared.open(Store.bundleURL) }.buttonStyle(.borderedProminent).controlSize(.large)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(Store.parts) { CardView(part: $0, model: model) }
            }
            Button("About Weekscape, made by Arham Shah") { about = true }.buttonStyle(.link)
        }
        .padding(24)
        .frame(width: 880)
        .background(Color(white: 0.04))
        .preferredColorScheme(.dark)
        .alert("Weekscape 1.0", isPresented: $about) { Button("OK", role: .cancel) {} } message: {
            Text("Designed and made by Arham Shah.\n© 2026 Arham Shah. All rights reserved.")
        }
    }
}

@main
struct WeekscapeApp: App {
    var body: some Scene {
        WindowGroup("Weekscape") { ContentView() }
            .windowResizability(.contentSize)
    }
}
