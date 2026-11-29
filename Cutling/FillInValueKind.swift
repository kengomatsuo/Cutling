//
//  FillInValueKind.swift
//  Cutling
//
//  What a blank asks for (a name, a phone number, an order number ...), so Cutling can offer a value found in
//  what the person is doing. A blank stores it in its token as `suggest="order"`; a blank without it is Automatic,
//  and Cutling works the kind out from the blank's label here. Foundation only.
//  Full account: docs/plans/smart-fill-ins/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

enum FillInValueKind: String, CaseIterable, Codable, Sendable {
    case name, phone, email, address, date, order, amount
    /// The person turned suggestions off for this blank (`suggest="none"`).
    case none

    /// The kinds a value can be found for.
    static var findable: [FillInValueKind] { allCases.filter { $0 != .none } }

    /// The kind a blank's label asks for, in the languages whose label words are written so far; nil when the
    /// label names none. Email and phone win over the rest ("email address" asks for an email); otherwise the
    /// word nearest the end wins ("order date" asks for a date, "refund order number" for an order number).
    static func infer(fromLabel label: String) -> FillInValueKind? {
        let text = " " + label.lowercased() + " "
        var best: (kind: FillInValueKind, end: Int)?
        for kind in findable {
            for word in labelWords[kind] ?? [] {
                guard let end = lastEnd(of: word, in: text) else { continue }
                if kind == .email || kind == .phone { return kind }
                if best == nil || end >= best!.end { best = (kind, end) }
            }
        }
        return best?.kind
    }

    /// The offset after the last whole-word occurrence of `word` in `text` (spaces pad both ends); nil when absent.
    /// Words written without spaces (Japanese) match anywhere.
    private static func lastEnd(of word: String, in text: String) -> Int? {
        let spaced = word.unicodeScalars.allSatisfy { $0.value < 0x2E80 }
        var searchEnd = text.endIndex
        while let range = text.range(of: word, options: .backwards, range: text.startIndex..<searchEnd) {
            if !spaced { return text.distance(from: text.startIndex, to: range.upperBound) }
            let before = range.lowerBound == text.startIndex ? " " : text[text.index(before: range.lowerBound)]
            let after = range.upperBound == text.endIndex ? " " : text[range.upperBound]
            if !before.isLetter && !before.isNumber && !after.isLetter && !after.isNumber {
                return text.distance(from: text.startIndex, to: range.upperBound)
            }
            searchEnd = range.lowerBound
        }
        return nil
    }

    /// Label words by kind, lower case. English, Indonesian and Japanese; the other languages' words are SF10's.
    static let labelWords: [FillInValueKind: [String]] = [
        .name: ["name", "first name", "customer", "client", "recipient", "contact", "to", "nama", "pelanggan", "penerima", "kepada",
                "名前", "氏名", "お名前", "宛名", "お客様"],
        .phone: ["phone", "mobile", "cell", "telephone", "whatsapp", "number to call", "telepon", "telp", "hp", "ponsel", "wa",
                 "電話", "携帯"],
        .email: ["email", "e-mail", "mail", "surel", "メール"],
        .address: ["address", "street", "deliver to", "ship to", "shipping", "alamat", "jalan", "住所", "届け先", "宛先"],
        .date: ["date", "deadline", "due date", "when", "day", "tanggal", "tgl", "jatuh tempo", "batas waktu",
                "日付", "期日", "納期", "配達日", "お届け日"],
        .order: ["order", "invoice", "ticket", "booking", "reservation", "reference", "ref", "tracking", "case", "receipt",
                 "pesanan", "tagihan", "resi", "tiket", "注文", "請求書", "予約", "追跡", "伝票"],
        .amount: ["amount", "total", "price", "sum", "balance", "refund", "fee", "cost", "payment",
                  "jumlah", "harga", "saldo", "biaya", "金額", "合計", "料金", "価格", "返金"],
    ]
}

extension FillInValueKind {
    var title: String {
        switch self {
        case .name: String(localized: "Name")
        case .phone: String(localized: "Phone Number")
        case .email: String(localized: "Email")
        case .address: String(localized: "Address")
        case .date: String(localized: "Date")
        case .order: String(localized: "Order Number")
        case .amount: String(localized: "Amount")
        case .none: String(localized: "Nothing")
        }
    }

    /// The SF Symbol on a row or menu entry of this kind.
    var icon: String {
        switch self {
        case .name: "person.fill"
        case .phone: "phone"
        case .email: "at"
        case .address: "mappin.and.ellipse"
        case .date: "calendar"
        case .order: "number"
        case .amount: "banknote"
        case .none: "minus"
        }
    }

    /// A value of this kind, shown beside its name in the editor's menu.
    var sample: String {
        switch self {
        case .name: "Sari"
        case .phone: "+62 812 5550 142"
        case .email: "sari@example.com"
        case .address: "Jl. Melati 5, Bandung"
        case .date: Date(timeIntervalSince1970: 1_796_342_400).formatted(.dateTime.day().month(.abbreviated).year())
        case .order: "A-20481"
        case .amount: "Rp 1.500.000"
        case .none: ""
        }
    }
}
