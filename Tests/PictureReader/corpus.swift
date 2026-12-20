import AppKit
import CoreImage

/// Pictures drawn like the screens they stand for, at an iPhone 17 Pro's 1206 x 2622 pixels (3x of 402 x 874 points).
enum Corpus {
    static let w: CGFloat = 1206, h: CGFloat = 2622

    /// Draws with the origin at the top left, in points of a 402-point-wide screen.
    static func draw(width: CGFloat = w, height: CGFloat = h, _ body: (CGContext) -> Void) -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height), bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext(bitmapImageRep: rep)!
        NSGraphicsContext.current = ctx
        let cg = ctx.cgContext
        cg.translateBy(x: 0, y: height); cg.scaleBy(x: 3, y: -3)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: width, height: height).fill()
        body(cg)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])!
    }

    static func text(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat, bold: Bool = false, color: NSColor = .black) {
        let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        let attr = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color])
        NSGraphicsContext.current!.cgContext.saveGState()
        // Text draws upright in a flipped context only when the context says it is flipped.
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.translateBy(x: x, y: y + size); ctx.scaleBy(x: 1, y: -1)
        attr.draw(at: .zero)
        ctx.restoreGState()
    }

    static func bubble(_ lines: [String], y: CGFloat, mine: Bool = false) -> CGFloat {
        let ctx = NSGraphicsContext.current!.cgContext
        let height = CGFloat(lines.count) * 22 + 16
        let width: CGFloat = 270
        let x: CGFloat = mine ? 402 - 16 - width : 16
        ctx.setFillColor(mine ? NSColor.systemBlue.cgColor : NSColor(white: 0.91, alpha: 1).cgColor)
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerWidth: 18, cornerHeight: 18, transform: nil)); ctx.fillPath()
        for (i, line) in lines.enumerated() { text(line, x + 14, y + 8 + CGFloat(i) * 22, size: 17, color: mine ? .white : .black) }
        return y + height + 8
    }

    static func statusBar() { text("9:41", 46, 16, size: 17, bold: true) }

    static func header(_ title: String, sub: String = "online") {
        statusBar()
        text("‹", 14, 60, size: 30)
        NSGraphicsContext.current!.cgContext.setFillColor(NSColor(white: 0.8, alpha: 1).cgColor)
        NSGraphicsContext.current!.cgContext.fillEllipse(in: CGRect(x: 40, y: 62, width: 36, height: 36))
        text(title, 86, 62, size: 17, bold: true)
        text(sub, 86, 84, size: 12, color: .gray)
    }

    static func chat(name: String, messages: [[String]]) -> Data {
        draw { _ in
            header(name)
            var y: CGFloat = 520
            for m in messages { y = bubble(m, y: y) }
            text("Message", 60, 800, size: 17, color: .lightGray)
        }
    }

    static var budi: Data {
        chat(name: "Budi Santoso", messages: [["Hi, good afternoon"], ["My order A-20517 still hasn’t", "arrived. Could you send it before", "\(friday)?"]])
    }
    /// The Friday of next week, as the messages name it: a day already gone this year is no date to the system's detector.
    static let fridayDay = Calendar(identifier: .gregorian).nextDate(after: Date().addingTimeInterval(7 * 86_400), matching: DateComponents(weekday: 6), matchingPolicy: .nextTime)!
    static let friday: String = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: fridayDay)
    }()
    static var group: Data {
        chat(name: "Budi, Sari & Lia", messages: [["Hi, good afternoon"], ["My order A-20517 still hasn’t", "arrived. Could you send it before", "\(friday)?"]])
    }
    static var numberBar: Data {
        chat(name: "+62 812-5550-142", messages: [["Hi, good afternoon"], ["My order A-20517 still hasn’t", "arrived. Could you send it before", "\(friday)?"]])
    }
    static var tamil: Data {
        chat(name: "ரவி குமார்", messages: [["வணக்கம், என் ஆர்டர் எங்கே?"], ["முகவரி: 12, காந்தி சாலை, சென்னை 600001"], ["+91 98400 12345"]])
    }

    static var address: Data {
        draw { ctx in
            statusBar()
            ctx.setFillColor(NSColor(calibratedRed: 0.88, green: 0.92, blue: 0.86, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 0, y: 50, width: 402, height: 420))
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

    static var order: Data {
        draw { _ in
            statusBar()
            text("Nusa Market", 150, 70, size: 17, bold: true)
            text("Order confirmed", 20, 160, size: 28, bold: true)
            text("Thanks, Sari! We’re packing it now.", 20, 200, size: 16, color: .gray)
            let rows = [("Order number", "A-20481"), ("Arrives", "Fri, Dec 4"), ("Total", "Rp 185.000"), ("Tracking number", "JX88255501442")]
            for (i, r) in rows.enumerated() { text(r.0, 20, 260 + CGFloat(i) * 44, size: 16, color: .gray); text(r.1, 250, 260 + CGFloat(i) * 44, size: 16, bold: true) }
            text("Ship to", 20, 450, size: 13, color: .gray)
            text("Sari Wulandari", 20, 470, size: 16, bold: true)
            text("Jl. Melati No. 12, Jakarta Selatan 12730", 20, 494, size: 16)
        }
    }

    static var qr: Data {
        let filter = CIFilter(name: "CIQRCodeGenerator")!
        filter.setValue("https://pay.example/sari-bakery".data(using: .utf8), forKey: "inputMessage")
        let code = filter.outputImage!.transformed(by: CGAffineTransform(scaleX: 30, y: 30))
        let cg = CIContext().createCGImage(code, from: code.extent)!
        return draw(width: 1200, height: 1500) { ctx in
            text("Sari Bakery", 130, 30, size: 26, bold: true)
            text("Scan to pay", 150, 64, size: 15, color: .gray)
            ctx.saveGState(); ctx.translateBy(x: 40, y: 100 + 320); ctx.scaleBy(x: 1, y: -1)
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 320, height: 320)); ctx.restoreGState()
        }
    }

    static var photo: Data {
        draw(width: 1600, height: 1200) { ctx in
            let colors = [NSColor.brown.cgColor, NSColor.black.cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: 266, y: 200), startRadius: 10, endCenter: CGPoint(x: 266, y: 200), endRadius: 300, options: [])
            ctx.setFillColor(NSColor(white: 0.95, alpha: 1).cgColor); ctx.fillEllipse(in: CGRect(x: 170, y: 110, width: 190, height: 190))
            ctx.setFillColor(NSColor(calibratedRed: 0.35, green: 0.2, blue: 0.1, alpha: 1).cgColor); ctx.fillEllipse(in: CGRect(x: 215, y: 155, width: 100, height: 100))
        }
    }
}
