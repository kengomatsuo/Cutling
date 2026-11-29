//
//  StressSeedData.swift
//  Cutling
//
//  Content that breaks layouts, for checking every surface that draws a cutling (docs/stress-test.md).
//  iOS: launch with `-STRESS_TEST` (the app's own store; `-STRESS_MAX` adds filler up to the store's caps).
//  Mac: `-SNAPSHOT_MODE -SNAPSHOT_STRESS` (throwaway store; `-STRESS_MAX` as on iOS).
//  Debug builds only.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

#if DEBUG
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

extension CutlingStore {

    /// The hostile texts, each named for what it does to a layout. Values stay within `maxTextLength`.
    static var stressTexts: [(name: String, value: String, format: TextFormat?)] {
        let marker = "\u{2060}"
        let prose = "Thanks for getting in touch about your order. "
        let long = String(String(repeating: prose, count: 300).prefix(maxTextLength))
        let zalgo = "Z" + String(repeating: "\u{0300}\u{0301}\u{0302}\u{0303}\u{0304}\u{0305}\u{0306}\u{0307}\u{0308}\u{0309}\u{030A}\u{030B}", count: 12)
            + "a" + String(repeating: "\u{0316}\u{0317}\u{0318}\u{0319}\u{031A}\u{031B}", count: 12) + "lgo text that stacks above and below"
        let fillIns = (1...300).map { "{\(marker)Blank \($0)}" }.joined(separator: " ")
        return [
            ("Ten thousand characters", long, nil),
            ("One unbroken word", String(repeating: "Abcdefghij", count: 1000), nil),
            ("One unbroken URL", "https://example.com/" + String(repeating: "path/segment-", count: 760) + "end?q=1", nil),
            ("Thousands of newlines", String(repeating: "line\n", count: 2000), nil),
            ("Only newlines", String(repeating: "\n", count: 9999), nil),
            ("Only whitespace", "   \t \u{00A0}\u{2003}  \t\n  \u{3000} ", nil),
            ("Zalgo", zalgo, nil),
            ("Right-to-left override", "\u{202E}gnp.exe.txt \u{202D}forced\u{202C} then \u{202B}embedded\u{202C} \u{2067}isolated\u{2069}", nil),
            ("Mixed bidi", "Total: 1,250 שקל for שלום עולם and مرحبا بالعالم (order #4471) 100% done", nil),
            ("שם ארוך בעברית עם מילים רבות מאוד שממשיכות", "هذا نص عربي طويل جدا يستمر عبر عدة أسطر لاختبار الاتجاه من اليمين إلى اليسار في البطاقات والمعاينات. " + String(repeating: "שלום עולם, זה טקסט ארוך בעברית. ", count: 20), nil),
            ("ZWJ and flags", "👨‍👩‍👧‍👦 👩🏽‍💻 🏳️‍🌈 🏴󠁧󠁢󠁥󠁮󠁧󠁿 🇮🇩🇯🇵🇳🇴🇺🇸 🧑🏿‍🤝‍🧑🏻 " + String(repeating: "👨‍👩‍👧‍👦", count: 200), nil),
            ("Tibetan", "བོད་ཡིག་ནི་བོད་ཀྱི་སྐད་ཡིག་ཡིན། " + String(repeating: "ཨོཾ་མ་ཎི་པདྨེ་ཧཱུྃ། བཀྲ་ཤིས་བདེ་ལེགས། ", count: 40), nil),
            ("ไทย ภาษาไทยไม่มีช่องว่างระหว่างคำ", String(repeating: "ภาษาไทยเขียนติดกันโดยไม่มีช่องว่างระหว่างคำและมีสระซ้อนวรรณยุกต์ที่สูง ", count: 40), nil),
            ("देवनागरी संयुक्ताक्षर", String(repeating: "क्षत्रिय श्रीमान् द्वारा ज्ञानप्रकाश कार्यक्रम्। ", count: 60), nil),
            ("မြန်မာ ဗမာစာ", String(repeating: "မြန်မာဘာသာစကားသည် မြန်မာနိုင်ငံ၏ ရုံးသုံးဘာသာဖြစ်သည်။ ", count: 50), nil),
            ("中文日本語한국어", String(repeating: "漢字かな交じり文、そして한국어 텍스트가 길게 이어집니다。", count: 60), nil),
            ("Control characters", "A\u{0007}B\u{0008}C\u{001B}[31mD\u{007F}E\u{0085}F\u{200B}G\u{FEFF}H\u{2028}I\u{2029}J\u{FFFC}K\u{FFFD}L", nil),
            ("NUL byte", "before\u{0000}after\u{0000}\u{0000}end", nil),
            ("Tabs", "col1\tcol2\tcol3\n" + String(repeating: "a\t\t\t\t\t\t\t\t\t\t\t\tb\n", count: 20), nil),
            (String(repeating: "A very long name that never ends ", count: 15), "The name above is 500 characters", nil),
            (String(repeating: "NoSpacesInThisNameAtAll", count: 20), "An unbroken name", nil),
            ("Name\nwith\nnewlines\u{2028}and separators", "The name holds line breaks", nil),
            ("", "A cutling with no name", nil),
            ("Hundreds of blanks", fillIns, nil),
            ("Malformed blanks", "{\(marker)} {\(marker)Unclosed {\(marker)A | } {\(marker)B: | | } }}{{ {\(marker)date +999999999d} {\(marker)Choice: " + String(repeating: "Option | ", count: 80) + "} {\(marker)" + String(repeating: "L", count: 400) + "}", nil),
            ("Rich markdown", "# " + String(repeating: "Heading ", count: 40) + "\n**" + String(repeating: "bold ", count: 200) + "** [" + String(repeating: "link ", count: 100) + "](https://example.com/" + String(repeating: "x", count: 500) + ")\n^[underlined highlight](underline: true, highlight: true)", .rich),
            ("Unterminated rich", "**bold never closed [link](  ^[x](underline: ) *a **b _c `d", .rich),
            ("Code line", "let " + String(repeating: "veryLongIdentifier", count: 200) + " = 1\n" + String(repeating: "    nested(\n", count: 40), .code),
            ("Emoji name 🧑‍🧑‍🧒‍🧒", "👩🏽‍🚀", nil),
            ("Short", "x", nil),
        ]
    }

    /// The hostile pictures: (name, filename extension, bytes, whether to write the file). Dimensions are in the names.
    static var stressImages: [(name: String, ext: String, data: Data?, writeFile: Bool)] {
        [
            ("1 by 20000", "png", stressPNG(width: 1, height: 20000), true),
            ("20000 by 1", "png", stressPNG(width: 20000, height: 1), true),
            ("Screenshot 1170 by 30000", "png", stressPNG(width: 1170, height: 30000), true),
            ("Panorama 30000 by 1170", "png", stressPNG(width: 30000, height: 1170), true),
            ("Huge 12000 square", "png", stressPNG(width: 12000, height: 12000, gray: true), true),
            ("1 by 1", "png", stressPNG(width: 1, height: 1), true),
            ("Transparent", "png", stressPNG(width: 800, height: 800, transparent: true), true),
            ("HEIC", "heic", stressEncoded(width: 1600, height: 1200, type: "public.heic"), true),
            ("Animated GIF", "gif", stressGIF(), true),
            ("Corrupt file", "png", Data((0..<4096).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }), true),
            ("Empty file", "png", Data(), true),
            ("File is missing", "png", nil, false),
            ("Photo with a very long name that has to be cut somewhere " + String(repeating: "x", count: 200), "png", stressPNG(width: 1200, height: 800), true),
        ]
    }

    /// Replaces the store's cutlings with the stress set (and, on Mac, its history). `max` fills up to the store's caps.
    func seedForStress(max: Bool) {
        // A relaunch finds the set in place: rendering the pictures again takes a minute.
        if cutlings.contains(where: { $0.name == "File is missing" }), !max || cutlings.count >= Self.maxTotalCutlings { return }
        for filename in cutlings.compactMap(\.imageFilename) { deleteImageFile(named: filename) }
        var seeded: [Cutling] = []
        let colors: [String?] = [nil, "blue", "red", "orange", "purple", "pink", "teal", "brown"]
        for (index, text) in Self.stressTexts.enumerated() {
            seeded.append(Cutling(name: text.name, value: text.value, icon: "doc.text", sortOrder: seeded.count,
                                  color: colors[index % colors.count], format: text.format))
        }
        for (index, image) in Self.stressImages.enumerated() {
            let id = UUID()
            let filename = id.uuidString + "." + image.ext
            if image.writeFile, let data = image.data { storeImage(data, named: filename) }
            seeded.append(Cutling(id: id, name: image.name, value: "", icon: "photo", kind: .image, imageFilename: filename,
                                  sortOrder: seeded.count, color: colors[index % colors.count]))
        }
        if max {
            // The caps: filler text up to 5,000 and clones of one small photo up to 500 (APFS clones write no data).
            let photo = Self.stressPNG(width: 1200, height: 800)
            let photoID = UUID()
            let photoName = photoID.uuidString + ".png"
            if let photo { storeImage(photo, named: photoName) }
            // 5,000 texts that together stay inside the store's 5,000,000-character cap, as a real full store does (the add paths
            // refuse more); a store of 5,000 full-length texts is 10 times the cap.
            let used = seeded.reduce(0) { $0 + ($1.kind == .text ? $1.value.count : 0) }
            let fillerCount = Self.maxTextCutlings - seeded.filter({ $0.kind == .text }).count
            let fillerLength = Swift.max(1, (Self.maxTotalTextCharacters - used) / Swift.max(1, fillerCount) - 1)
            let words = String(String(repeating: "Filler text for the store's caps. ", count: fillerLength / 34 + 1).prefix(fillerLength))
            while seeded.filter({ $0.kind == .text }).count < Self.maxTextCutlings {
                let n = seeded.count
                seeded.append(Cutling(name: "Filler \(n)", value: String(words) + "\(n % 10)", icon: "doc.text", sortOrder: n))
            }
            while seeded.filter({ $0.kind == .image }).count < Self.maxImageCutlings {
                let id = UUID(), name = id.uuidString + ".png"
                storeImage(copying: imagesDirectory.appendingPathComponent(photoName), named: name)
                seeded.append(Cutling(id: id, name: "Photo \(seeded.count)", value: "", icon: "photo", kind: .image, imageFilename: name, sortOrder: seeded.count))
            }
        }
        cutlings = seeded
        save()
        // Recently Deleted holds the nastiest of each kind, days left from 29 down to 1.
        #if MAIN_APP
        let nasty = [0, 1, 6, 7, 10, 11, 19, 23, 30, 32, 33, 39, 40, 41]
        recentlyDeleted = nasty.enumerated().compactMap { offset, index in
            guard seeded.indices.contains(index) else { return nil }
            var copy = seeded[index]
            copy.id = UUID()
            return DeletedCutling(cutling: copy, deletedAt: Date().addingTimeInterval(-Double(offset * 2) * 86_400 - 3_600))
        }
        saveRecentlyDeletedFromSync()
        #endif
        #if os(macOS)
        historyCutlings = Self.stressTexts.prefix(Self.maxHistoryCutlings).map {
            Cutling(name: "", value: String($0.value.prefix(Self.maxTextLength)), icon: "doc.on.clipboard", format: $0.format)
        }
        if let data = Self.stressPNG(width: 1170, height: 30000) { appendHistoryImage(data, sourceFilename: String(repeating: "Screenshot 2026-11-29 at 10.31.07 ", count: 8)) }
        #endif
    }

    // MARK: Image writers

    /// A PNG with bands and a diagonal, so a crop or a stretch shows. `gray` is one byte a pixel for the huge ones.
    nonisolated static func stressPNG(width: Int, height: Int, gray: Bool = false, transparent: Bool = false) -> Data? {
        guard let image = stressImage(width: width, height: height, gray: gray, transparent: transparent) else { return nil }
        return encode(image, type: UTType.png.identifier)
    }

    nonisolated static func stressEncoded(width: Int, height: Int, type: String) -> Data? {
        guard let image = stressImage(width: width, height: height, gray: false, transparent: false) else { return nil }
        return encode(image, type: type)
    }

    nonisolated private static func stressImage(width: Int, height: Int, gray: Bool, transparent: Bool) -> CGImage? {
        let space = gray ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB()
        let info = gray ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info) else { return nil }
        let w = CGFloat(width), h = CGFloat(height), band = Swift.max(1, Swift.min(w, h) / 8)
        var offset: CGFloat = 0, toggle = 0
        let long = Swift.max(w, h)
        while offset < long {
            let hue = CGFloat(toggle % 7) / 7
            context.setFillColor(gray ? CGColor(gray: hue, alpha: 1) : CGColor(red: hue, green: 1 - hue, blue: 0.5 + hue / 2, alpha: transparent ? 0.35 : 1))
            context.fill(w > h ? CGRect(x: offset, y: 0, width: band, height: h) : CGRect(x: 0, y: offset, width: w, height: band))
            offset += band; toggle += 1
        }
        context.setStrokeColor(CGColor(gray: 0, alpha: 1))
        context.setLineWidth(Swift.max(1, Swift.min(w, h) / 40))
        context.move(to: .zero); context.addLine(to: CGPoint(x: w, y: h)); context.strokePath()
        return context.makeImage()
    }

    nonisolated private static func encode(_ image: CGImage, type: String) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    nonisolated private static func stressGIF() -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.gif.identifier as CFString, 3, nil) else { return nil }
        for (index, size) in [(300, 200), (300, 200), (300, 200)].enumerated() {
            guard let frame = stressImage(width: size.0 + index, height: size.1, gray: false, transparent: false) else { return nil }
            CGImageDestinationAddImage(destination, frame, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.3]] as CFDictionary)
        }
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }
}
#endif
