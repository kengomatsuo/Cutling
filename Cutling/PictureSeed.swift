//
//  PictureSeed.swift
//  Cutling
//
//  `-PICTURES` seed for PictureShareUITests and the iphone-context captures (docs/plans/iphone-context/mocks/spec.json "seed"):
//  the three reply cutlings with blanks, and pictures drawn like the screens they stand for, at an iPhone's 402 x 874 points:
//  a chat with Budi Santoso, a group chat, a chat whose bar is a phone number, a Tamil chat, a shop's address page, an order
//  confirmation, a QR code and a photo. Every name, number and address is made up.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import CoreImage
import UIKit

extension CutlingStore {
    func seedPictures() {
        var seeded = [
            Cutling(name: "Order shipped", value: "Hi {\u{2060}Name}, thanks for your message. I’ve checked order {\u{2060}Order number}: it left our warehouse today and should reach you within three days.",
                    icon: "shippingbox.fill", sortOrder: 0, color: "blue"),
            Cutling(name: "Move delivery", value: "Hi {\u{2060}Name}, no problem. We’ve moved your delivery to {\u{2060}Delivery date}. The courier will message you that morning.",
                    icon: "calendar", sortOrder: 1, color: "orange"),
            Cutling(name: "Refund sent", value: "Hi {\u{2060}Name}, your refund of {\u{2060}Amount} for order {\u{2060}Order number} is on its way.",
                    icon: "banknote", sortOrder: 2, color: "green"),
        ]
        // `-PICTURE_ONLY <name>` seeds that one picture, so a test stays under the free limit (5).
        let only = UserDefaults.standard.string(forKey: "PICTURE_ONLY")
        for (name, data) in PictureSeed.all where only == nil || only == name {
            let id = UUID()
            if let filename = saveImageData(data, for: id) {
                seeded.append(Cutling(id: id, name: name, value: "", icon: "photo", kind: .image, imageFilename: filename, sortOrder: seeded.count))
            }
        }
        cutlings = seeded
        save()
        let group = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        group?.removeObject(forKey: FillInShared.enabledKey)
        group?.removeObject(forKey: ScreenFill.lastRunKey)
        group?.removeObject(forKey: ScreenFill.copiedKey)
        FillInShared.clear()
        // `-SCREENFILL` runs Fill from Screenshot on the chat, as one press would, so the keyboard holds its values.
        if ProcessInfo.processInfo.arguments.contains("-SCREENFILL"), let chat = PictureSeed.budi {
            Task { @MainActor in _ = await ScreenFill.run(chat) }
        }
    }
}

enum PictureSeed {
    static let size = CGSize(width: 402, height: 874)

    static var all: [(String, Data)] {
        [("Chat Budi", budi), ("Chat Group", group), ("Chat Number", number), ("Chat Tamil", tamil),
         ("Shop Address", address), ("Order Page", orderConfirmation), ("Pay Code", qr), ("Coffee", photo)].compactMap { name, data in data.map { (name, $0) } }
    }

    private static func draw(_ size: CGSize = size, _ body: (CGContext) -> Void) -> Data? {
        let format = UIGraphicsImageRendererFormat(); format.scale = 3
        return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.white.setFill(); context.fill(CGRect(origin: .zero, size: size))
            body(context.cgContext)
        }
    }

    private static func text(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat, bold: Bool = false, color: UIColor = .black) {
        let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
        s.draw(at: CGPoint(x: x, y: y), withAttributes: [.font: font, .foregroundColor: color])
    }

    private static func bubble(_ lines: [String], y: CGFloat, in ctx: CGContext) -> CGFloat {
        let height = CGFloat(lines.count) * 22 + 16
        ctx.setFillColor(UIColor(white: 0.91, alpha: 1).cgColor)
        ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 16, y: y, width: 280, height: height), cornerRadius: 18).cgPath); ctx.fillPath()
        for (i, line) in lines.enumerated() { text(line, 30, y + 8 + CGFloat(i) * 22, size: 17) }
        return y + height + 8
    }

    private static func chat(_ name: String, sub: String = "online", messages: [[String]]) -> Data? {
        draw { ctx in
            text("9:41", 46, 16, size: 17, bold: true)
            text("‹", 14, 56, size: 30)
            ctx.setFillColor(UIColor(white: 0.8, alpha: 1).cgColor); ctx.fillEllipse(in: CGRect(x: 40, y: 62, width: 36, height: 36))
            text(name, 86, 62, size: 17, bold: true)
            text(sub, 86, 84, size: 12, color: .gray)
            ctx.setFillColor(UIColor(white: 0.9, alpha: 1).cgColor); ctx.fill(CGRect(x: 0, y: 110, width: 402, height: 0.5))
            var y: CGFloat = 520
            for m in messages { y = bubble(m, y: y, in: ctx) }
            ctx.setStrokeColor(UIColor(white: 0.85, alpha: 1).cgColor)
            ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 50, y: 790, width: 336, height: 36), cornerRadius: 18).cgPath); ctx.strokePath()
            text("Message", 64, 798, size: 17, color: .lightGray)
        }
    }

    private static let messages: [[String]] = [["Hi, good afternoon"], ["My order A-20517 still hasn’t", "arrived. Could you send it before", "Friday, Dec 4?"]]
    static var budi: Data? { chat("Budi Santoso", messages: messages) }
    static var group: Data? { chat("Budi, Sari & Lia", sub: "3 people", messages: messages) }
    static var number: Data? { chat("+62 812-5550-142", messages: messages) }
    static var tamil: Data? { chat("ரவி குமார்", messages: [["வணக்கம், என் ஆர்டர் எங்கே?"], ["முகவரி: 12, காந்தி சாலை, சென்னை 600001"], ["+91 98400 12345"]]) }

    static var address: Data? {
        draw { ctx in
            text("9:41", 46, 16, size: 17, bold: true)
            ctx.setFillColor(UIColor(red: 0.88, green: 0.92, blue: 0.86, alpha: 1).cgColor); ctx.fill(CGRect(x: 0, y: 50, width: 402, height: 420))
            ctx.setFillColor(UIColor.systemRed.cgColor); ctx.fillEllipse(in: CGRect(x: 190, y: 240, width: 22, height: 22))
            text("Sari Bakery", 20, 490, size: 26, bold: true)
            text("Bakery · Open until 9 PM", 20, 526, size: 15, color: .gray)
            text("Address", 20, 580, size: 13, color: .gray)
            text("Jl. Melati No. 12, Jakarta Selatan 12730", 20, 598, size: 16)
            text("Phone", 20, 640, size: 13, color: .gray)
            text("+62 812-5550-142", 20, 658, size: 16)
            text("Website", 20, 700, size: 13, color: .gray)
            text("https://saribakery.example", 20, 718, size: 16)
        }
    }

    static var orderConfirmation: Data? {
        draw { _ in
            text("9:41", 46, 16, size: 17, bold: true)
            text("Nusa Market", 150, 70, size: 17, bold: true)
            text("Order confirmed", 20, 160, size: 28, bold: true)
            text("Thanks, Sari! We’re packing it now.", 20, 200, size: 16, color: .gray)
            let rows = [("Order number", "A-20481"), ("Arrives", "Fri, Dec 4"), ("Total", "Rp 185.000"), ("Tracking number", "JX88255501442")]
            for (i, r) in rows.enumerated() {
                text(r.0, 20, 260 + CGFloat(i) * 44, size: 16, color: .gray)
                text(r.1, 250, 260 + CGFloat(i) * 44, size: 16, bold: true)
            }
            text("Ship to", 20, 450, size: 13, color: .gray)
            text("Sari Wulandari", 20, 470, size: 16, bold: true)
            text("Jl. Melati No. 12, Jakarta Selatan 12730", 20, 494, size: 16)
        }
    }

    static var qr: Data? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data("https://pay.example/sari-bakery".utf8), forKey: "inputMessage")
        guard let output = filter.outputImage?.samplingNearest().transformed(by: CGAffineTransform(scaleX: 30, y: 30)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return draw(CGSize(width: 400, height: 500)) {
            text("Sari Bakery", 130, 30, size: 26, bold: true)
            text("Scan to pay", 150, 64, size: 15, color: .gray)
            // Modules stay hard-edged: smoothing blurs them and Vision no longer finds the code.
            $0.interpolationQuality = .none
            UIImage(cgImage: cg).draw(in: CGRect(x: 40, y: 100, width: 320, height: 320))
        }
    }

    static var photo: Data? {
        draw(CGSize(width: 533, height: 400)) { ctx in
            let colors = [UIColor.brown.cgColor, UIColor.black.cgColor] as CFArray
            if let g = unsafe CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: 266, y: 200), startRadius: 10, endCenter: CGPoint(x: 266, y: 200), endRadius: 340, options: [.drawsAfterEndLocation])
            }
            ctx.setFillColor(UIColor(white: 0.95, alpha: 1).cgColor); ctx.fillEllipse(in: CGRect(x: 170, y: 110, width: 190, height: 190))
            ctx.setFillColor(UIColor(red: 0.35, green: 0.2, blue: 0.1, alpha: 1).cgColor); ctx.fillEllipse(in: CGRect(x: 215, y: 155, width: 100, height: 100))
        }
    }
}
#endif
