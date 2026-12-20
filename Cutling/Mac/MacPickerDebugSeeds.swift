//
//  MacPickerDebugSeeds.swift
//  Cutling: extra seeds for proof shots of the Mac picker (debug builds, -SNAPSHOT_MODE only).
//
//  `-SNAPSHOT_IMAGES` puts two picture cutlings (and a picture in History) first, `-SNAPSHOT_LONG` a long text cutling first,
//  `-SNAPSHOT_MANY <n>` pads Saved to n cutlings.
//

#if DEBUG && os(macOS)
import AppKit

extension CutlingStore {
    func seedForPickerShots(_ args: [String]) {
        var first: [Cutling] = []
        if args.contains("-SNAPSHOT_IMAGES") {
            for (name, size, art) in [("Signature", NSSize(width: 1200, height: 480), 0), ("Guest Wi-Fi QR", NSSize(width: 800, height: 800), 1)] {
                let id = UUID()
                guard let data = Self.pickerShotPNG(size: size, art: art), let file = saveImageData(data, for: id) else { continue }
                first.append(Cutling(id: id, name: name, value: "", icon: "photo", kind: .image, imageFilename: file,
                                     createdDate: Date().addingTimeInterval(art == 0 ? -21 * 86_400 : -60 * 86_400)))
            }
            if let data = Self.pickerShotPNG(size: NSSize(width: 1440, height: 900), art: 0) {
                appendHistoryImage(data, sourceFilename: "Screenshot 2026-11-29 at 10.31.07")
            }
        }
        if args.contains("-SNAPSHOT_LONG") {
            first.append(Cutling(name: "Refund Policy", value: "Thanks for getting in touch. You can return any order within 30 days of delivery for a full refund, as long as it is unused and in its original packaging.\n\nTo start a return, reply to this email with your order number and we will send a prepaid label. Refunds reach your original payment method 5 to 7 business days after the parcel arrives.", icon: "doc.text", color: "brown"))
        }
        // `-SNAPSHOT_DELETED <n>`: n recently deleted cutlings (5 by default with the flag alone): a name, a line, an image,
        // an empty text, and days left from 29 down to 1.
        if let at = args.firstIndex(of: "-SNAPSHOT_DELETED") {
            let count = args.indices.contains(at + 1) ? (Int(args[at + 1]) ?? 5) : 5
            let samples: [(String, String, String, String?, Int)] = [
                ("Home Address", "29 Main Street, Apt 4B New York, NY 10001", "house.fill", "blue", 29),
                ("Guest Wi-Fi QR", "", "photo", nil, 21),
                ("Old Signature", "Kind regards, Alex", "signature", "purple", 12),
                ("Promo Code", "AUTUMN-25", "tag.fill", "orange", 2),
                ("Untitled", "", "doc.text", nil, 1),
            ]
            var made: [DeletedCutling] = []
            for i in 0..<count {
                let sample = samples[i % samples.count]
                var cutling = Cutling(name: sample.0, value: sample.1, icon: sample.2, color: sample.3)
                if sample.0 == "Guest Wi-Fi QR", let data = Self.pickerShotPNG(size: NSSize(width: 800, height: 800), art: 1), let file = saveImageData(data, for: cutling.id) {
                    cutling = Cutling(id: cutling.id, name: sample.0, value: "", icon: "photo", kind: .image, imageFilename: file)
                }
                made.append(DeletedCutling(cutling: cutling, deletedAt: Date().addingTimeInterval(-Double(30 - sample.4) * 86_400 + 3_600)))
            }
            recentlyDeleted = made
        }
        // `-SNAPSHOT_FOLDERS`: the second and third cutlings in a folder Work, and an empty folder Travel.
        if args.contains("-SNAPSHOT_FOLDERS") {
            let order = cutlings.sorted { $0.sortOrder < $1.sortOrder }.map(\.id)
            move(Set(order.dropFirst().prefix(2)), to: addFolder(named: "Work").id)
            var travel = addFolder(named: "Travel")
            travel.icon = "airplane"
            travel.color = "orange"
            updateFolder(travel)
        }
        // `-SNAPSHOT_SYNCING`: the iCloud status row says Syncing…
        if args.contains("-SNAPSHOT_SYNCING") { isSyncing = true }
        // `-SNAPSHOT_ORPHAN`: a stray file in the image folder, for the Storage pane's orphaned segment.
        if args.contains("-SNAPSHOT_ORPHAN") {
            try? Data(count: 180_000).write(to: imagesDirectory.appendingPathComponent("stray-file.png"))
        }
        // `-SNAPSHOT_EDIT_KIND code|rich|sensitive|near|autodelete`: the cutling the editor screen opens first.
        if let at = args.firstIndex(of: "-SNAPSHOT_EDIT_KIND"), args.indices.contains(at + 1) {
            var edited: Cutling?
            switch args[at + 1] {
            case "code":
                edited = Cutling(name: "Swift greeting", value: "func greet(_ name: String) -> String {\n    let message = \"Hello, \\(name)!\"\n    return message\n}", icon: "chevron.left.forwardslash.chevron.right", color: "indigo", format: .code)
            case "rich":
                edited = Cutling(name: "Thank you note", value: "Thanks for **waiting**, and for your *patience* with us.", icon: "heart.fill", color: "pink", format: .rich)
            case "sensitive":
                edited = Cutling(name: "Visa", value: "4111 1111 1111 1111", icon: "creditcard.fill", color: "orange")
            case "near":
                edited = Cutling(name: "Long reply", value: String(repeating: "Thank you for your message. ", count: 347).prefix(9_712).description, icon: "text.alignleft", color: "teal")
            case "autodelete":
                edited = Cutling(name: "Event Wi-Fi", value: "Network: Guest, password: welcome2026", icon: "wifi", expiresAt: Date().addingTimeInterval(3 * 86_400), color: "blue")
            default: break
            }
            if let edited { first.append(edited) }
        }
        if !first.isEmpty {
            cutlings = first.enumerated().map { var c = $0.element; c.sortOrder = -100 + $0.offset; return c } + cutlings
        }
        if let at = args.firstIndex(of: "-SNAPSHOT_MANY"), args.indices.contains(at + 1), let n = Int(args[at + 1]) {
            let base = cutlings
            var i = 0
            while cutlings.count < n, !base.isEmpty {
                var copy = base[i % base.count]
                copy.id = UUID()
                copy.sortOrder = cutlings.count
                cutlings.append(copy)
                i += 1
            }
        }
    }

    private static func pickerShotPNG(size: NSSize, art: Int) -> Data? {
        let image = NSImage(size: size, flipped: false) { rect in
            NSGradient(colors: art == 0 ? [.systemTeal, .systemIndigo] : [.white, .lightGray])?.draw(in: rect, angle: 35)
            NSColor.black.withAlphaComponent(0.7).setStroke()
            let path = NSBezierPath()
            path.lineWidth = 6
            if art == 0 {
                path.move(to: NSPoint(x: rect.width * 0.1, y: rect.height * 0.3))
                path.curve(to: NSPoint(x: rect.width * 0.9, y: rect.height * 0.6), controlPoint1: NSPoint(x: rect.width * 0.4, y: rect.height * 0.9), controlPoint2: NSPoint(x: rect.width * 0.6, y: rect.height * 0.1))
            } else {
                for row in 0..<9 { for col in 0..<9 where (row * 7 + col * 3) % 4 < 2 { path.appendRect(NSRect(x: 80 + CGFloat(col) * 70, y: 80 + CGFloat(row) * 70, width: 60, height: 60)) } }
            }
            path.stroke()
            return true
        }
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}

/// A window that stays exactly where it is put (AppKit would pull it clear of the menu bar).
private final class UnconstrainedWindow: NSWindow {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// A picture in a window of the app's own, behind where the panel or popover opens, for a capture of the glass over something real.
/// The captures take only the picker's window (`screencapture -l`), never this one, and it goes with the run.
@MainActor
enum SnapshotBackdrop {
    private static var window: NSWindow?
    static var shiftX: CGFloat { CGFloat(UserDefaults.standard.double(forKey: "SNAPSHOT_SHIFT_X")) }

    static func showIfAsked() {
        guard let path = UserDefaults.standard.string(forKey: "SNAPSHOT_BACKDROP"), let image = NSImage(contentsOfFile: path),
              let screen = NSScreen.screens.first else { return }
        // Under the menu bar's right end, where the popover opens, and around the centred panel (400 by 560).
        let frame: NSRect
        if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "picker" || UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "fillin" {
            // `-SNAPSHOT_SHIFT_X n` moves the panel and its backdrop n points right (clear of a system alert in the middle of the screen).
            frame = NSRect(x: screen.frame.midX - 320 + SnapshotBackdrop.shiftX, y: screen.frame.maxY - 60 - 760, width: 640, height: 760)
        } else {
            frame = NSRect(x: screen.frame.maxX - 700, y: screen.frame.maxY - 800, width: 700, height: 800)
        }
        let backdrop = UnconstrainedWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        // The picture fills the window (cropped, not letterboxed: a letterbox would show what is behind the window).
        let view = NSView(frame: NSRect(origin: .zero, size: frame.size))
        view.wantsLayer = true
        view.layer?.contents = image
        view.layer?.contentsGravity = .resizeAspectFill
        view.layer?.masksToBounds = true
        backdrop.contentView = view
        // Above every app's ordinary windows, below the panel and popover.
        backdrop.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)
        backdrop.ignoresMouseEvents = true
        backdrop.hasShadow = false
        window = backdrop
        backdrop.orderFrontRegardless()
    }
}

/// A film take's script for a window a snapshot run cannot type into: `-SNAPSHOT_STEPS "pause:1500 gap:900 down down return"`.
/// Each token other than pause and gap goes to the window's `perform`, `gap` ms apart (900 unless set), and is logged as a
/// PICKERKEYS line so the recorder stamps when it landed. The owner's keyboard focus is never taken.
enum SnapshotSteps {
    @MainActor static func run(_ perform: (String) -> Void) async {
        guard CutlingStore.isMacSnapshotMode, let spec = UserDefaults.standard.string(forKey: "SNAPSHOT_STEPS") else { return }
        var gap = 900
        for token in spec.split(separator: " ").map(String.init) {
            if let ms = token.split(separator: ":").last.flatMap({ Int($0) }), token.hasPrefix("gap:") || token.hasPrefix("pause:") {
                if token.hasPrefix("gap:") { gap = ms } else { try? await Task.sleep(for: .milliseconds(ms)) }
                continue
            }
            perform(token)
            FileHandle.standardError.write(Data("PICKERKEYS \(token)\n".utf8))
            try? await Task.sleep(for: .milliseconds(gap))
        }
    }
}
#endif
