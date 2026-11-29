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

nonisolated enum FillInValueKind: String, CaseIterable, Codable, Sendable {
    case name, phone, email, address, date, order, amount
    /// The person turned suggestions off for this blank (`suggest="none"`).
    case none

    /// The kinds a value can be found for.
    static var findable: [FillInValueKind] { allCases.filter { $0 != .none } }

    /// The kind a blank's label asks for; nil when the label names none. Each language's own words are tried first, the person's
    /// languages in order, then English, then every other language, so "petsa ng order" in Filipino is a date though English reads
    /// "order" in it. Within one language email and phone win over the rest ("email address" asks for an email); otherwise the
    /// word nearest the end wins ("order date" asks for a date), and of two ending together the longer ("fecha del pedido").
    static func infer(fromLabel label: String, languages: [String] = Locale.preferredLanguages) -> FillInValueKind? {
        let label = label.precomposedStringWithCanonicalMapping
        let plain = fold(" " + label.lowercased() + " ")
        var tried = Set<String>()
        for code in searchOrder(languages) where tried.insert(code).inserted {
            // Turkish lower-cases I to ı and İ to i, which the language-blind rule does not.
            let text = code == "tr" ? fold(" " + label.lowercased(with: Locale(identifier: "tr")) + " ") : plain
            if let words = labelWordsByLanguage[code], let kind = infer(text, words) { return kind }
        }
        return nil
    }

    /// Letters one language writes two ways: Greek's final sigma and its accents (dropped in capitals), and the Arabic and
    /// Persian yeh and kaf. The word lists are written folded the same way (scripts/label-words.py).
    static func fold(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: { (0x0370...0x03FF).contains($0.value) || (0x1F00...0x1FFF).contains($0.value) || (0x0600...0x06FF).contains($0.value) }) else { return text }
        let greek = text.unicodeScalars.contains { (0x0370...0x03FF).contains($0.value) || (0x1F00...0x1FFF).contains($0.value) }
        return (greek ? text.folding(options: .diacriticInsensitive, locale: nil) : text).replacingOccurrences(of: "ς", with: "σ").replacingOccurrences(of: "ي", with: "ی").replacingOccurrences(of: "ك", with: "ک")
    }

    /// Language codes of the lists, in the order they are tried.
    static func searchOrder(_ languages: [String]) -> [String] {
        let own = languages.map { id -> String in
            let locale = Locale(identifier: id)
            let base = locale.language.languageCode?.identifier ?? id
            if base == "zh" { return locale.language.script?.identifier == "Hant" || ["TW", "HK", "MO"].contains(locale.region?.identifier ?? "") ? "zh-Hant" : "zh-Hans" }
            if base == "no" || base == "nn" { return "nb" }
            if base == "tl" { return "fil" }
            return base
        }
        return own + ["en"] + labelWordsByLanguage.keys.sorted()
    }

    private static func infer(_ text: String, _ words: [FillInValueKind: [String]]) -> FillInValueKind? {
        var best: (kind: FillInValueKind, end: Int, length: Int)?
        for kind in findable {
            for word in words[kind] ?? [] {
                guard let end = lastEnd(of: word, in: text) else { continue }
                if kind == .email || kind == .phone { return kind }
                if best == nil || end > best!.end || (end == best!.end && word.count >= best!.length) { best = (kind, end, word.count) }
            }
        }
        return best?.kind
    }

    /// The offset after the last whole-word occurrence of `word` in `text` (spaces pad both ends); nil when absent.
    /// Words in Thai, Chinese and Japanese, written without spaces, and in Korean, whose labels join nouns (주문번호), match anywhere.
    private static func lastEnd(of word: String, in text: String) -> Int? {
        let spaced = !word.unicodeScalars.contains { s in
            switch s.value { case 0x0E00...0x0EFF, 0x1000...0x109F, 0x1780...0x17FF, 0x2E80...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF: true; default: false }
        }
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

    /// Label words by language and kind, lower case: docs/research/ondevice-ml/labels, one file per language with its back-check.
    // BEGIN GENERATED label words (scripts/label-words.py)
    static let labelWordsByLanguage: [String: [FillInValueKind: [String]]] = [
        "ar": [
            .name: ["الاسم", "اسم", "الأسم", "إسم", "أسم", "اسمک", "الاسم الکامل", "اسم العمیل", "اسم الزبون", "اسم المستلم", "اسم المرسل إلیه"],
            .phone: ["الهاتف", "هاتف", "هاتفک", "رقم الهاتف", "رقم هاتف", "الجوال", "جوال", "رقم الجوال", "الموبایل", "موبایل", "المحمول", "تلفون", "التلفون", "رقم التواصل", "رقم الاتصال", "واتساب", "الواتساب", "واتس", "واتس اب", "whatsapp"],
            .email: ["البرید الإلکترونی", "البرید الالکترونی", "برید إلکترونی", "برید الکترونی", "بریدک الإلکترونی", "بریدک الالکترونی", "الإیمیل", "الایمیل", "إیمیل", "ایمیل", "email", "e-mail"],
            .address: ["العنوان", "عنوان", "عنوانک", "عنوان التوصیل", "عنوان الشحن", "عنوان المستلم", "العنوان الوطنی", "الشارع", "شارع", "مکان التسلیم", "مکان التوصیل"],
            .date: ["التاریخ", "تاریخ", "تاریخ التسلیم", "تاریخ التوصیل", "تاریخ الاستحقاق", "الموعد", "موعد", "موعد التسلیم", "الموعد النهائی", "آخر موعد", "الیوم", "یوم", "متى"],
            .order: ["رقم الطلب", "رقم طلب", "رقم الطلبیة", "کود الطلب", "رقم الفاتورة", "رقم فاتورة", "رقم الحجز", "رقم حجز", "رمز الحجز", "رقم التتبع", "رقم تتبع", "رقم الشحنة", "رقم البولیصة", "بولیصة الشحن", "رقم التذکرة", "رقم الإیصال", "رقم الایصال", "الرقم المرجعی", "رقم المرجع", "رقم الشکوى"],
            .amount: ["المبلغ", "مبلغ", "المبلغ المستحق", "الإجمالی", "الاجمالی", "إجمالی", "اجمالی", "المجموع", "السعر", "سعر", "التکلفة", "تکلفة", "الرصید", "رصید", "الرسوم", "رسوم", "القیمة", "قیمة", "الخصم", "العربون"],
        ],
        "bg": [
            .name: ["име", "името", "вашето име", "имена", "три имена", "име и фамилия", "фамилия", "име на клиента", "име на клиент", "име на получателя", "лице за контакт"],
            .phone: ["телефон", "телефона", "телефонът", "тел", "телефонен номер", "номер на телефон", "телефон за връзка", "мобилен", "мобилен номер", "gsm", "viber", "вайбър", "whatsapp"],
            .email: ["email", "e-mail", "имейл", "имейла", "и-мейл", "мейл", "имейл адрес", "ел. поща", "ел.поща", "електронна поща"],
            .address: ["адрес", "адреса", "адресът", "адрес за доставка", "адрес на доставка", "улица", "ул", "офис на еконт", "офис на спиди", "офис на куриер"],
            .date: ["дата", "датата", "дата на доставка", "дата за доставка", "срок", "срокът", "краен срок", "падеж", "ден", "кога"],
            .order: ["номер на поръчка", "номер на поръчката", "№ на поръчка", "поръчка №", "поръчка номер", "номер на пратка", "номер на пратката", "товарителница", "номер на товарителница", "номер за проследяване", "номер на фактура", "фактура №", "номер на резервация", "номер на тикет", "номер на заявка"],
            .amount: ["сума", "сумата", "сума за плащане", "дължима сума", "обща сума", "общо", "цена", "цената", "стойност", "стойността", "баланс", "остатък", "сума за връщане", "възстановена сума", "наложен платеж", "такса", "отстъпка"],
        ],
        "bn": [
            .name: ["নাম", "গ্রাহক", "গ্রাহকের", "ক্রেতা", "ক্রেতার", "কাস্টমার", "কাস্টমারের", "ক্লায়েন্ট", "ক্লায়েন্টের", "প্রাপক", "প্রাপকের", "অতিথি", "যাত্রী"],
            .phone: ["ফোন", "ফোনের", "মোবাইল", "মোবাইলের", "হোয়াটসঅ্যাপ", "হোয়াটসআপ", "হোয়াটস্যাপ", "টেলিফোন", "দূরভাষ", "যোগাযোগ নম্বর", "যোগাযোগের নম্বর", "বিকাশ নম্বর"],
            .email: ["ইমেইল", "ই-মেইল", "ইমেল", "ই-মেল", "ইমেইলের", "মেইল আইডি", "জিমেইল"],
            .address: ["ঠিকানা", "ঠিকানায়", "ঠিকানার", "অ্যাড্রেস", "এড্রেস", "রাস্তা", "শিপিং", "গন্তব্য", "লোকেশন"],
            .date: ["তারিখ", "তারিখে", "তাং", "দিন", "ডেট", "সময়সীমা", "ডেডলাইন", "কবে"],
            .order: ["অর্ডার", "অর্ডারের", "ইনভয়েস", "ইনভয়েসের", "চালান", "বিল নম্বর", "বিল নং", "টিকিট", "টিকেট", "বুকিং", "বুকিংয়ের", "রিজার্ভেশন", "ট্র্যাকিং", "ট্রাকিং", "রসিদ", "রশিদ", "রেফারেন্স", "কেস", "কনসাইনমেন্ট", "পিএনআর"],
            .amount: ["টাকা", "টাকার", "মোট", "টোটাল", "অ্যামাউন্ট", "দাম", "মূল্য", "ফি", "চার্জ", "খরচ", "পেমেন্ট", "পরিশোধ", "বকেয়া", "ব্যালেন্স", "রিফান্ড", "ভাড়া"],
        ],
        "ca": [
            .name: ["nom", "cognom", "cognoms", "client", "clienta", "destinatari", "destinatària", "contacte", "comprador", "compradora", "hoste", "titular"],
            .phone: ["telèfon", "telefon", "tel", "tlf", "mòbil", "mobil", "whatsapp"],
            .email: ["correu", "correu electrònic", "correu electronic", "email", "e-mail", "mail", "adreça electrònica", "adreça electronica"],
            .address: ["adreça", "adreca", "adreça del client", "domicili", "carrer", "codi postal", "lliurar a", "punt de recollida"],
            .date: ["data", "dia", "termini", "venciment", "cita", "quan", "data de la comanda", "data de comanda", "data de la factura", "data de pagament", "data de la reserva"],
            .order: ["comanda", "factura", "tiquet", "ticket", "reserva", "número de seguiment", "codi de seguiment", "cas", "referència", "referencia", "ref", "rebut", "expedient", "incidència", "localitzador", "número de client", "pressupost"],
            .amount: ["import", "import de la comanda", "total", "total de la comanda", "preu", "suma", "saldo", "reemborsament", "cost", "tarifa", "pagament", "despeses", "quota", "comissió", "bestreta", "dipòsit", "a pagar"],
        ],
        "cs": [
            .name: ["jméno", "příjmení", "jméno a příjmení", "celé jméno", "zákazník", "zákaznice", "příjemce", "adresát", "kontaktní osoba", "kupující", "klient"],
            .phone: ["telefon", "telefonu", "telefonní", "telefonní číslo", "tel", "mobil", "mobilu", "mobilní číslo", "mobilní telefon", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-mailu", "e-mailová", "e-mailová adresa", "emailová"],
            .address: ["adresa", "adresu", "adresy", "doručovací adresa", "fakturační adresa", "adresa doručení", "adresa příjemce", "adresa zákazníka", "místo doručení", "ulice"],
            .date: ["datum", "termín", "termínu", "den", "dne", "lhůta", "splatnost", "datum splatnosti", "kdy", "do kdy", "deadline"],
            .order: ["objednávka", "objednávku", "číslo objednávky", "č. objednávky", "id objednávky", "faktura", "fakturu", "číslo faktury", "vstupenka", "jízdenka", "lístek", "číslo rezervace", "rezervační číslo", "tiket", "číslo zásilky", "sledovací číslo", "účtenka", "variabilní symbol", "vs", "číslo zákazníka"],
            .amount: ["částka", "částku", "částky", "cena", "cenu", "ceny", "celkem", "celková cena", "celková částka", "zůstatek", "vrácení peněz", "poplatek", "poplatku", "náklady", "platba", "platbu", "k úhradě", "k zaplacení"],
        ],
        "da": [
            .name: ["navn", "navnet", "fornavn", "efternavn", "kunde", "kunden", "kundens", "kundenavn", "modtager", "modtageren", "modtagerens", "kontaktperson", "kontakt", "køber", "gæst"],
            .phone: ["telefon", "telefonnummer", "telefonnr", "tlf", "tel", "mobil", "mobilnummer", "mobiltelefon", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-mailadresse", "emailadresse", "mailadresse"],
            .address: ["adresse", "adressen", "leveringsadresse", "postadresse", "faktureringsadresse", "vej", "vejnavn", "gade", "husnummer", "postnummer", "postnr"],
            .date: ["dato", "datoen", "dag", "deadline", "frist", "betalingsfrist", "forfaldsdato", "forfaldsdag", "leveringsdato", "leveringsdag", "ordredato", "fakturadato", "bestillingsdato", "hvornår"],
            .order: ["ordre", "ordren", "ordrenummer", "ordrenr", "bestilling", "bestillingsnummer", "faktura", "fakturaen", "fakturanummer", "billet", "sag", "sagsnummer", "booking", "bookingnummer", "reservation", "trackingnummer", "pakkenummer", "reference", "kvittering", "kundenummer"],
            .amount: ["beløb", "beløbet", "total", "totalbeløb", "i alt", "pris", "prisen", "saldo", "refusion", "tilbagebetaling", "gebyr", "omkostninger", "fragt", "betaling", "depositum", "fakturabeløb", "at betale"],
        ],
        "de": [
            .name: ["name", "vorname", "nachname", "familienname", "kundenname", "kunde", "kundin", "kunden", "empfänger", "empfängerin", "empfängers", "ansprechpartner", "ansprechpartnerin", "kontaktperson", "kontakt", "gast", "käufer", "käuferin"],
            .phone: ["telefon", "tel", "telefonnummer", "telefonnr", "rufnummer", "handy", "handynummer", "mobil", "mobilnummer", "mobiltelefon", "festnetz", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-mailadresse", "emailadresse", "mailadresse"],
            .address: ["adresse", "anschrift", "lieferadresse", "lieferanschrift", "versandadresse", "rechnungsadresse", "zustelladresse", "kundenadresse", "postanschrift", "straße", "strasse", "hausnummer", "plz", "postleitzahl", "wohnort", "lieferort"],
            .date: ["datum", "termin", "lieferdatum", "liefertermin", "zustelltermin", "bestelldatum", "rechnungsdatum", "buchungsdatum", "frist", "fällig", "fälligkeit", "fälligkeitsdatum", "zahlungsziel", "abgabetermin", "deadline", "wann", "anreise", "abreise", "wochentag", "stichtag"],
            .order: ["bestellung", "bestellnummer", "bestellnr", "bestell-nr", "auftragsnummer", "rechnung", "rechnungsnummer", "ticket", "ticketnummer", "buchung", "buchungsnummer", "reservierung", "reservierungsnummer", "sendungsnummer", "trackingnummer", "vorgangsnummer", "kundennummer", "referenz", "aktenzeichen", "nr"],
            .amount: ["betrag", "gesamtbetrag", "rechnungsbetrag", "endbetrag", "summe", "gesamtsumme", "gesamt", "preis", "gesamtpreis", "kosten", "versandkosten", "gebühr", "gebühren", "saldo", "erstattung", "rückerstattung", "zahlung", "anzahlung", "kaution"],
        ],
        "el": [
            .name: ["ονομα", "ονοματεπωνυμο", "επωνυμο", "πελατησ", "παραληπτησ", "αγοραστησ", "επαφη", "υπευθυνοσ επικοινωνιασ"],
            .phone: ["τηλεφωνο", "τηλεφωνου", "τηλ", "αριθμοσ τηλεφωνου", "τηλεφωνο επικοινωνιασ", "κινητο", "κινητου", "viber", "whatsapp"],
            .email: ["email", "e-mail", "mail", "μειλ", "ηλεκτρονικο ταχυδρομειο", "ηλεκτρονικου ταχυδρομειου", "ηλ. ταχυδρομειο"],
            .address: ["διευθυνση", "διευθυνσησ", "διευθυνση αποστολησ", "διευθυνση παραδοσησ", "οδοσ", "σημειο παραλαβησ"],
            .date: ["ημερομηνια", "ημερομηνιασ", "ημ/νια", "ημερομηνια παραδοσησ", "ημερομηνια αποστολησ", "προθεσμια", "ημερα", "μερα", "ποτε", "ραντεβου"],
            .order: ["παραγγελια", "αριθμοσ παραγγελιασ", "αρ. παραγγελιασ", "κωδικοσ παραγγελιασ", "τιμολογιο", "αριθμοσ τιμολογιου", "αποδειξη", "κρατηση", "αριθμοσ κρατησησ", "κωδικοσ κρατησησ", "voucher", "αριθμοσ αποστολησ", "tracking", "αριθμοσ αιτηματοσ", "ticket"],
            .amount: ["ποσο", "συνολικο ποσο", "συνολο", "τιμη", "κοστοσ", "υπολοιπο", "επιστροφη χρηματων", "επιστροφη ποσου", "χρεωση", "πληρωμη", "αντικαταβολη", "μεταφορικα", "εκπτωση", "οφειλη"],
        ],
        "en": [
            .name: ["name", "first name", "full name", "customer", "client", "recipient", "contact", "to", "guest", "buyer"],
            .phone: ["phone", "mobile", "cell", "telephone", "whatsapp", "number to call", "phone number", "mobile number"],
            .email: ["email", "e-mail", "mail", "email address"],
            .address: ["address", "street", "deliver to", "ship to", "shipping", "shipping address", "delivery address", "postcode", "zip code"],
            .date: ["date", "deadline", "due date", "when", "day", "order date", "delivery date", "appointment", "birthday", "date of birth", "birth date"],
            .order: ["order", "invoice", "ticket", "booking", "reservation", "reference", "ref", "tracking", "case", "receipt", "order number", "tracking number"],
            .amount: ["amount", "total", "price", "sum", "balance", "refund", "fee", "cost", "payment", "order total"],
        ],
        "es": [
            .name: ["nombre", "nombres", "apellido", "apellidos", "cliente", "clienta", "destinatario", "destinataria", "contacto", "comprador", "compradora", "huésped", "huesped", "titular"],
            .phone: ["teléfono", "telefono", "tel", "tlf", "tfno", "móvil", "movil", "celular", "cel", "whatsapp", "wsp"],
            .email: ["correo", "correo electrónico", "correo electronico", "email", "e-mail", "mail"],
            .address: ["dirección", "direccion", "dirección del cliente", "direccion del cliente", "domicilio", "calle", "código postal", "codigo postal", "colonia", "entregar en", "entrega en", "punto de recogida"],
            .date: ["fecha", "día", "dia", "plazo", "vencimiento", "cita", "cuándo", "cuando", "caducidad", "fecha del pedido", "fecha de pedido", "fecha de la factura", "fecha de factura", "fecha de la reserva", "fecha de reserva", "fecha de pago"],
            .order: ["pedido", "orden", "factura", "ticket", "boleto", "reserva", "reservación", "reservacion", "número de seguimiento", "código de seguimiento", "número de guía", "caso", "referencia", "ref", "recibo", "folio", "localizador", "incidencia", "número de cliente", "expediente"],
            .amount: ["importe", "importe del pedido", "monto", "total", "total del pedido", "precio", "suma", "saldo", "reembolso", "tarifa", "costo", "coste", "pago", "cuota", "comisión", "gastos", "anticipo", "depósito", "a pagar"],
        ],
        "et": [
            .name: ["nimi", "nime", "eesnimi", "perekonnanimi", "perenimi", "täisnimi", "klient", "kliendi", "kliendile", "saaja", "saaja nimi", "kontaktisik", "kontaktisiku", "ostja"],
            .phone: ["telefon", "telefoni", "telefoninumber", "telefoninr", "tel", "mobiil", "mobiilinumber", "mobiiltelefon", "whatsapp"],
            .email: ["e-post", "epost", "e-posti", "e-posti aadress", "e-mail", "email", "meili", "meiliaadress"],
            .address: ["aadress", "aadressi", "tarneaadress", "postiaadress", "saatmisaadress", "arveldusaadress", "kodune aadress", "tänav", "sihtkoht"],
            .date: ["kuupäev", "kuupäeva", "kuupäeval", "kp", "tarnekuupäev", "tähtaeg", "tähtpäev", "maksetähtaeg", "päev", "päeval", "millal"],
            .order: ["tellimus", "tellimuse", "tellimusnumber", "arve", "arvenumber", "pilet", "pileti", "broneering", "broneeringu", "broneeringunumber", "reserveering", "viide", "viitenumber", "jälgimisnumber", "saadetis", "saadetise", "pöördumine", "kviitung", "kliendi number", "kliendinumber"],
            .amount: ["summa", "kogusumma", "hind", "hinna", "kokku", "saldo", "jääk", "tagasimakse", "hüvitis", "tasu", "makse", "kulu", "kulud", "maksumus"],
        ],
        "fa": [
            .name: ["نام", "اسم", "نام شما", "اسم شما", "نام و نام خانوادگی", "نام خانوادگی", "نام کامل", "نام مشتری", "نام گیرنده", "نام تحویل گیرنده"],
            .phone: ["تلفن", "شماره تلفن", "تلفن همراه", "تلفن تماس", "شماره تماس", "شماره همراه", "موبایل", "شماره موبایل", "واتساپ", "واتس‌اپ", "واتس اپ", "شماره واتساپ", "whatsapp"],
            .email: ["ایمیل", "ای‌میل", "ای میل", "پست الکترونیک", "پست الکترونیکی", "رایانامه", "email", "e-mail"],
            .address: ["آدرس", "نشانی", "آدرس تحویل", "نشانی تحویل", "آدرس ارسال", "آدرس پستی", "آدرس گیرنده", "محل تحویل", "خیابان", "کوچه"],
            .date: ["تاریخ", "تاریخ تحویل", "تاریخ ارسال", "زمان تحویل", "مهلت", "مهلت پرداخت", "موعد", "سررسید", "تاریخ سررسید", "روز"],
            .order: ["شماره سفارش", "کد سفارش", "شماره فاکتور", "شماره صورتحساب", "شماره صورت‌حساب", "کد رهگیری", "شماره رهگیری", "کد پیگیری", "شماره پیگیری", "شماره رزرو", "کد رزرو", "شماره بلیت", "شماره بلیط", "شماره تیکت", "شماره مرسوله", "شماره بارنامه", "شماره رسید", "شماره درخواست"],
            .amount: ["مبلغ", "مبلغ کل", "مبلغ قابل پرداخت", "قابل پرداخت", "جمع کل", "جمع", "مجموع", "قیمت", "قیمت کل", "هزینه", "کارمزد", "مانده", "مانده حساب", "بیعانه", "بدهی", "تخفیف"],
        ],
        "fi": [
            .name: ["nimi", "nimen", "etunimi", "sukunimi", "koko nimi", "asiakas", "asiakkaan", "asiakkaalle", "vastaanottaja", "vastaanottajan", "saaja", "yhteyshenkilö", "yhteyshenkilön", "ostaja"],
            .phone: ["puhelin", "puhelimen", "puhelinnumero", "puhelinnumeron", "puhelinnro", "puh", "puhnro", "matkapuhelin", "matkapuhelinnumero", "kännykkä", "whatsapp"],
            .email: ["sähköposti", "sähköpostin", "sähköpostiosoite", "sähköpostiosoitteen", "s-posti", "sposti", "email", "e-mail", "meili"],
            .address: ["osoite", "osoitteen", "osoitteeseen", "toimitusosoite", "toimitusosoitteen", "postiosoite", "katuosoite", "laskutusosoite", "kotiosoite", "katu"],
            .date: ["päivämäärä", "päivämäärän", "pvm", "päivä", "päivänä", "toimituspäivä", "toimituspäivämäärä", "tilauspäivä", "noutopäivä", "eräpäivä", "eräpäivän", "määräpäivä", "takaraja", "aikaraja", "deadline", "milloin", "ajankohta"],
            .order: ["tilaus", "tilauksen", "tilausnumero", "tilausnro", "tilausnumeron", "lasku", "laskun", "laskunumero", "lippu", "varaus", "varauksen", "varausnumero", "varaustunnus", "viitenumero", "seurantanumero", "lähetystunnus", "tapausnumero", "kuitti", "asiakasnumero", "asiakkaan numero"],
            .amount: ["summa", "summan", "kokonaissumma", "loppusumma", "yhteensä", "hinta", "hinnan", "saldo", "hyvitys", "maksu", "maksun", "maksettava", "kulut", "kustannukset", "toimitusmaksu", "veloitus"],
        ],
        "fil": [
            .name: ["pangalan", "buong pangalan", "pangalan ng customer", "kustomer", "mamimili", "tatanggap", "pangalan ng tatanggap", "para kay", "suki"],
            .phone: ["telepono", "numero ng telepono", "cellphone", "cellphone number", "selpon", "cp", "cp no", "cp number", "mobile number", "contact number", "contact no", "gcash number", "viber"],
            .email: ["email", "e-mail", "imeyl", "email add", "gmail", "mail"],
            .address: ["tirahan", "adres", "address ng customer", "tirahan ng customer", "address ng tatanggap", "ihahatid sa", "kalye", "barangay", "brgy"],
            .date: ["petsa", "araw", "kailan", "takdang petsa", "takdang araw", "petsa ng padala", "petsa ng bayad", "araw ng delivery"],
            .order: ["numero ng order", "order no", "order number", "numero ng resibo", "resibo no", "numero ng tiket", "numero ng reserbasyon", "booking no", "tracking number", "tracking no", "waybill", "reference no", "ref no", "invoice no"],
            .amount: ["halaga", "kabuuan", "kabuuang halaga", "presyo", "babayaran", "singil", "sukli", "balanse", "shipping fee", "downpayment", "utang"],
        ],
        "fr": [
            .name: ["nom", "prénom", "prenom", "client", "cliente", "destinataire", "contact", "interlocuteur", "interlocutrice", "acheteur", "acheteuse", "invité", "voyageur", "titulaire"],
            .phone: ["téléphone", "telephone", "tél", "tel", "portable", "mobile", "gsm", "whatsapp", "natel"],
            .email: ["e-mail", "email", "mail", "courriel", "mél", "adresse électronique", "adresse electronique"],
            .address: ["adresse", "adresse du client", "adresse de la cliente", "rue", "avenue", "code postal", "ville", "domicile", "point relais", "lieu de livraison", "livrer à", "expédier à"],
            .date: ["date", "jour", "délai", "delai", "échéance", "echeance", "rendez-vous", "rdv", "quand", "créneau", "date de commande", "date de la commande", "date de facture", "date de réservation", "date de paiement", "date de remboursement"],
            .order: ["commande", "facture", "ticket", "billet", "réservation", "reservation", "numéro de suivi", "numero de suivi", "suivi colis", "numéro de colis", "dossier", "référence", "réf", "reçu", "numéro client", "n° client", "numéro de client", "devis"],
            .amount: ["montant", "montant de la commande", "total", "total de la commande", "prix", "somme", "solde", "remboursement", "frais", "coût", "cout", "tarif", "paiement", "acompte", "dépôt de garantie", "à payer"],
        ],
        "gu": [
            .name: ["નામ", "અટક", "ગ્રાહક", "ગ્રાહકનું", "કસ્ટમર", "ક્લાયન્ટ", "પ્રાપ્તકર્તા", "મેળવનાર", "મહેમાન", "મુસાફર", "પ્રવાસી"],
            .phone: ["ફોન", "મોબાઇલ", "મોબાઈલ", "મો", "વોટ્સએપ", "વૉટ્સએપ", "વ્હોટ્સએપ", "વોટ્સઅપ", "ટેલિફોન", "સંપર્ક નંબર"],
            .email: ["ઈમેલ", "ઇમેલ", "ઈ-મેલ", "ઇ-મેલ", "ઈમેઇલ", "ઇમેઇલ", "મેલ આઈડી", "જીમેલ"],
            .address: ["સરનામું", "સરનામા", "સરનામે", "એડ્રેસ", "ઍડ્રેસ", "શેરી", "રસ્તો", "શિપિંગ", "ઠેકાણું", "લોકેશન"],
            .date: ["તારીખ", "તારીખે", "દિવસ", "દિવસે", "ડેટ", "ડેડલાઇન", "ડેડલાઈન", "મુદત", "ક્યારે"],
            .order: ["ઓર્ડર", "ઑર્ડર", "ઓર્ડરનો", "ઇન્વોઇસ", "ઇન્વૉઇસ", "બિલ નંબર", "બિલ નં", "પાવતી", "રસીદ", "ટિકિટ", "બુકિંગ", "રિઝર્વેશન", "ટ્રેકિંગ", "ટ્રૅકિંગ", "રેફરન્સ", "કેસ", "ફરિયાદ નંબર", "પીએનઆર"],
            .amount: ["રકમ", "કુલ", "ટોટલ", "કિંમત", "ભાવ", "ફી", "ચાર્જ", "ખર્ચ", "ખર્ચો", "પેમેન્ટ", "ચુકવણી", "બાકી", "બેલેન્સ", "રિફંડ", "રૂપિયા", "ભાડું", "અમાઉન્ટ"],
        ],
        "he": [
            .name: ["שם", "השם", "שמך", "שם מלא", "שם פרטי", "שם משפחה", "שם הלקוח", "שם לקוח", "שם הנמען", "שם המקבל", "איש קשר", "לכבוד"],
            .phone: ["טלפון", "הטלפון", "מספר טלפון", "מספר הטלפון", "טלפון נייד", "טל", "נייד", "הנייד", "מספר נייד", "פלאפון", "סלולרי", "וואטסאפ", "ווטסאפ", "whatsapp"],
            .email: ["אימייל", "האימייל", "מייל", "המייל", "דוא\"ל", "דוא״ל", "דואל", "דואר אלקטרוני", "email", "e-mail"],
            .address: ["כתובת", "הכתובת", "כתובת למשלוח", "כתובת משלוח", "רחוב", "הרחוב", "יעד המשלוח", "נקודת איסוף", "לאן"],
            .date: ["תאריך", "התאריך", "תאריך אספקה", "תאריך משלוח", "תאריך יעד", "מועד", "המועד", "מועד אחרון", "דדליין", "יום", "היום", "מתי"],
            .order: ["מספר הזמנה", "מספר ההזמנה", "מס' הזמנה", "מס׳ הזמנה", "מספר חשבונית", "מס' חשבונית", "מס׳ חשבונית", "מספר משלוח", "מספר מעקב", "קוד מעקב", "אסמכתא", "מספר אסמכתא", "מספר קבלה", "מספר פנייה", "מספר אישור"],
            .amount: ["סכום", "הסכום", "סה\"כ", "סה״כ", "סך הכל", "סך הכול", "מחיר", "המחיר", "עלות", "העלות", "יתרה", "היתרה", "החזר כספי", "עמלה", "דמי משלוח", "חוב", "הנחה", "מקדמה"],
        ],
        "hi": [
            .name: ["नाम", "नेम", "ग्राहक", "कस्टमर", "क्लाइंट", "प्राप्तकर्ता", "पाने वाला", "पाने वाले", "संपर्क", "मेहमान", "अतिथि", "यात्री", "सरनेम"],
            .phone: ["फोन", "फ़ोन", "मोबाइल", "मोबाईल", "मो", "व्हाट्सएप", "व्हाट्सऐप", "वॉट्सऐप", "वॉट्सएप", "टेलीफोन", "टेलीफ़ोन", "दूरभाष", "संपर्क नंबर", "संपर्क सूत्र"],
            .email: ["ईमेल", "ई-मेल", "ई मेल", "इमेल", "मेल आईडी", "मेल आइडी", "जीमेल"],
            .address: ["पता", "पते", "एड्रेस", "ऐड्रेस", "शिपिंग", "गली", "सड़क", "ठिकाना", "गंतव्य", "लोकेशन"],
            .date: ["तारीख", "तारीख़", "तिथि", "तिथी", "दिनांक", "दिन", "डेट", "डेडलाइन", "समय सीमा", "समयसीमा", "कब"],
            .order: ["ऑर्डर", "आर्डर", "इनवॉइस", "इन्वॉइस", "इनवॉयस", "बिल नंबर", "बिल संख्या", "चालान", "टिकट", "बुकिंग", "आरक्षण", "ट्रैकिंग", "रसीद", "रेफरेंस", "संदर्भ", "केस", "शिकायत संख्या", "शिकायत नंबर", "पीएनआर"],
            .amount: ["राशि", "रकम", "कुल", "टोटल", "अमाउंट", "कीमत", "क़ीमत", "दाम", "मूल्य", "शुल्क", "फीस", "फ़ीस", "भुगतान", "पेमेंट", "बैलेंस", "बकाया", "रिफंड", "रिफ़ंड", "लागत", "रुपये"],
        ],
        "hr": [
            .name: ["ime", "ime i prezime", "prezime", "puno ime", "kupac", "klijent", "primatelj", "naručitelj", "narucitelj", "kontakt osoba", "kontakt"],
            .phone: ["telefon", "telefona", "tel", "broj telefona", "mobitel", "mobitela", "broj mobitela", "mob", "mobilni", "kontakt broj", "viber", "whatsapp"],
            .email: ["email", "e-mail", "e-maila", "e-pošta", "e-pošte", "e-posta", "elektronička pošta", "mail", "maila", "mejl", "mejla"],
            .address: ["adresa", "adresu", "adrese", "adresa dostave", "adresa za dostavu", "mjesto dostave", "ulica", "ulica i broj", "ul", "paketomat"],
            .date: ["datum", "datuma", "datum dostave", "datum isporuke", "rok", "rok isporuke", "rok plaćanja", "termin", "dan", "kada", "kad", "do kada"],
            .order: ["narudžba", "narudzba", "broj narudžbe", "broj narudzbe", "br. narudžbe", "faktura", "broj fakture", "rezervacija", "broj rezervacije", "pošiljka", "broj pošiljke", "broj za praćenje", "tracking", "tiket", "broj tiketa", "broj prijave", "broj potvrde"],
            .amount: ["iznos", "iznosa", "ukupno", "ukupan iznos", "cijena", "cijenu", "cijene", "saldo", "povrat", "povrat novca", "naknada", "trošak", "troškovi", "uplata", "plaćanje", "za uplatu", "za platiti", "dug", "popust"],
        ],
        "hu": [
            .name: ["név", "neve", "nevét", "vezetéknév", "keresztnév", "teljes név", "ügyfél", "vevő", "vásárló", "megrendelő", "címzett", "kapcsolattartó"],
            .phone: ["telefon", "telefonszám", "telefonszáma", "telefonszámot", "tel", "mobil", "mobilszám", "mobilszáma", "mobiltelefon", "whatsapp"],
            .email: ["e-mail", "email", "e-mail cím", "e-mail-cím", "e-mailcím", "emailcím", "ímél"],
            .address: ["cím", "címe", "címet", "címre", "szállítási cím", "kézbesítési cím", "számlázási cím", "lakcím", "lakcíme", "postacím", "utca"],
            .date: ["dátum", "dátuma", "dátumot", "nap", "napja", "napon", "időpont", "időpontja", "határidő", "határideje", "fizetési határidő", "esedékesség", "mikor"],
            .order: ["rendelés", "rendelést", "rendelésszám", "rendelési szám", "megrendelés", "megrendelésszám", "rendelésazonosító", "számla", "számla sorszáma", "jegy", "jegyszám", "foglalás", "foglalási szám", "hivatkozási szám", "azonosító", "nyomkövetési szám", "csomagszám", "ügyszám", "nyugta", "ügyfélszám"],
            .amount: ["összeg", "összege", "összegét", "végösszeg", "összesen", "ár", "ára", "árat", "egyenleg", "egyenlege", "visszatérítés", "díj", "díja", "költség", "költsége", "költségek", "fizetendő"],
        ],
        "id": [
            .name: ["nama", "nama lengkap", "pelanggan", "penerima", "kepada", "pembeli", "kontak"],
            .phone: ["telepon", "telp", "hp", "no hp", "nomor hp", "ponsel", "wa", "no wa", "nomor wa", "whatsapp"],
            .email: ["email", "e-mail", "surel"],
            .address: ["alamat", "alamat pengiriman", "alamat penerima", "jalan", "kode pos"],
            .date: ["tanggal", "tgl", "jatuh tempo", "batas waktu", "hari", "tanggal pesanan", "tanggal pengiriman"],
            .order: ["pesanan", "no pesanan", "nomor pesanan", "tagihan", "faktur", "invoice", "resi", "no resi", "nomor resi", "tiket", "booking", "kode booking"],
            .amount: ["jumlah", "harga", "saldo", "biaya", "total", "nominal", "ongkir", "pembayaran", "refund", "total pembayaran"],
        ],
        "it": [
            .name: ["nome", "cognome", "nominativo", "cliente", "destinatario", "destinataria", "contatto", "referente", "acquirente", "ospite", "intestatario"],
            .phone: ["telefono", "tel", "cellulare", "cell", "telefonico", "whatsapp", "mobile"],
            .email: ["email", "e-mail", "mail", "pec", "posta elettronica", "indirizzo email"],
            .address: ["indirizzo", "indirizzo cliente", "indirizzo del cliente", "via", "domicilio", "residenza", "cap", "civico", "località", "spedire a", "consegnare a"],
            .date: ["data", "giorno", "scadenza", "entro", "appuntamento", "quando", "termine ultimo", "data ordine", "data fattura", "data prenotazione", "data pagamento", "data di pagamento", "data rimborso"],
            .order: ["ordine", "ordinazione", "fattura", "biglietto", "ticket", "prenotazione", "tracking", "tracciamento", "numero di spedizione", "pratica", "riferimento", "rif", "ricevuta", "scontrino", "codice cliente", "preventivo"],
            .amount: ["importo", "importo ordine", "totale", "totale ordine", "prezzo", "somma", "saldo", "rimborso", "costo", "costi", "spese", "tariffa", "pagamento", "commissione", "acconto", "caparra", "cifra", "quota", "da pagare"],
        ],
        "ja": [
            .name: ["名前", "氏名", "お名前", "宛名", "お客様", "顧客名", "担当者"],
            .phone: ["電話", "電話番号", "携帯", "携帯番号"],
            .email: ["メール", "メールアドレス", "eメール"],
            .address: ["住所", "届け先", "お届け先", "宛先", "郵便番号"],
            .date: ["日付", "期日", "納期", "配達日", "お届け日", "日時", "注文日", "発送日"],
            .order: ["注文", "注文番号", "請求書", "予約", "予約番号", "追跡", "追跡番号", "伝票", "伝票番号", "問い合わせ番号"],
            .amount: ["金額", "合計", "料金", "価格", "返金", "代金", "送料", "請求額"],
        ],
        "kn": [
            .name: ["ಹೆಸರು", "ಗ್ರಾಹಕ", "ಗ್ರಾಹಕರು", "ಗ್ರಾಹಕರ", "ಕಸ್ಟಮರ್", "ಕ್ಲೈಂಟ್", "ಸ್ವೀಕರಿಸುವವರು", "ಸ್ವೀಕೃತದಾರ", "ಅತಿಥಿ", "ಪ್ರಯಾಣಿಕ", "ಪ್ರಯಾಣಿಕರ"],
            .phone: ["ಫೋನ್", "ದೂರವಾಣಿ", "ಮೊಬೈಲ್", "ವಾಟ್ಸಾಪ್", "ವಾಟ್ಸಪ್", "ವಾಟ್ಸ್‌ಆ್ಯಪ್", "ವಾಟ್ಸ್ಆ್ಯಪ್", "ಟೆಲಿಫೋನ್", "ಸಂಪರ್ಕ ಸಂಖ್ಯೆ", "ಸಂಪರ್ಕ ನಂಬರ್", "ಸೆಲ್ ನಂಬರ್"],
            .email: ["ಇಮೇಲ್", "ಈಮೇಲ್", "ಇ-ಮೇಲ್", "ಈ-ಮೇಲ್", "ಮಿಂಚಂಚೆ", "ಇ-ಅಂಚೆ", "ಮೇಲ್ ಐಡಿ", "ಜಿಮೇಲ್"],
            .address: ["ವಿಳಾಸ", "ವಿಳಾಸಕ್ಕೆ", "ಅಡ್ರೆಸ್", "ಅಡ್ರೆಸ್ಸ್", "ಬೀದಿ", "ರಸ್ತೆ", "ಶಿಪ್ಪಿಂಗ್", "ಲೊಕೇಶನ್", "ಲೋಕೇಶನ್"],
            .date: ["ದಿನಾಂಕ", "ದಿನಾಂಕದಂದು", "ದಿನ", "ತಾರೀಖು", "ತಾರೀಕು", "ಡೇಟ್", "ಗಡುವು", "ಡೆಡ್‌ಲೈನ್", "ಡೆಡ್ಲೈನ್", "ಯಾವಾಗ"],
            .order: ["ಆರ್ಡರ್", "ಇನ್‌ವಾಯ್ಸ್", "ಇನ್ವಾಯ್ಸ್", "ಬಿಲ್ ಸಂಖ್ಯೆ", "ಬಿಲ್ ನಂಬರ್", "ರಸೀದಿ", "ರಶೀದಿ", "ಟಿಕೆಟ್", "ಬುಕಿಂಗ್", "ಕಾಯ್ದಿರಿಸುವಿಕೆ", "ಟ್ರ್ಯಾಕಿಂಗ್", "ಟ್ರಾಕಿಂಗ್", "ಉಲ್ಲೇಖ ಸಂಖ್ಯೆ", "ರೆಫರೆನ್ಸ್", "ಕೇಸ್", "ದೂರು ಸಂಖ್ಯೆ", "ಪಿಎನ್‌ಆರ್", "ಪಿಎನ್ಆರ್"],
            .amount: ["ಮೊತ್ತ", "ಒಟ್ಟು", "ಟೋಟಲ್", "ಬೆಲೆ", "ದರ", "ಶುಲ್ಕ", "ಫೀಸ್", "ಚಾರ್ಜ್", "ವೆಚ್ಚ", "ಖರ್ಚು", "ಪಾವತಿ", "ಪೇಮೆಂಟ್", "ಬಾಕಿ", "ಬ್ಯಾಲೆನ್ಸ್", "ಮರುಪಾವತಿ", "ರೀಫಂಡ್", "ರೂಪಾಯಿ", "ಬಾಡಿಗೆ", "ಹಣ", "ಅಮೌಂಟ್"],
        ],
        "ko": [
            .name: ["이름", "성함", "성명", "고객", "고객명", "고객님", "받는 분", "받는분", "수령인", "수취인", "담당자", "주문자", "예약자", "구매자"],
            .phone: ["전화", "전화번호", "휴대폰", "핸드폰", "휴대전화", "연락처", "폰번호", "왓츠앱", "whatsapp", "tel"],
            .email: ["이메일", "메일", "전자우편", "e-mail", "email", "이메일 주소"],
            .address: ["주소", "배송지", "수령지", "도로명", "받는 곳", "받는곳", "거주지"],
            .date: ["날짜", "일자", "기한", "마감", "마감일", "납기", "배송일", "도착일", "출고일", "예약일", "방문일", "결제일", "주문일", "만료일", "요일", "언제"],
            .order: ["주문", "주문번호", "송장", "송장번호", "운송장", "인보이스", "티켓", "예약", "예약번호", "접수번호", "영수증", "참조번호", "청구서", "문의번호", "케이스 번호", "트래킹"],
            .amount: ["금액", "총액", "합계", "가격", "잔액", "환불", "수수료", "비용", "결제", "요금", "배송비", "입금액", "단가", "보증금"],
        ],
        "lt": [
            .name: ["vardas", "vardą", "vardo", "pavardė", "pavardę", "vardas pavardė", "klientas", "kliento", "klientui", "klientą", "gavėjas", "gavėjo", "gavėjui", "kontaktinis asmuo", "pirkėjas", "pirkėjo", "adresatas"],
            .phone: ["telefonas", "telefono", "telefoną", "tel", "mobilusis", "mobiliojo", "mob", "whatsapp"],
            .email: ["el. paštas", "el. pašto", "el. paštą", "el.paštas", "el.pašto", "el paštas", "el pašto", "elektroninis paštas", "elektroninio pašto", "e-paštas", "e-pašto", "email", "e-mail"],
            .address: ["adresas", "adresą", "adreso", "pristatymo adresas", "siuntimo adresas", "pašto adresas", "namų adresas", "gatvė", "gatvės"],
            .date: ["data", "datą", "datos", "terminas", "terminą", "termino", "galutinis terminas", "diena", "dieną", "dienos", "kada"],
            .order: ["užsakymas", "užsakymo", "užsakymą", "sąskaita", "sąskaita faktūra", "faktūra", "faktūros", "bilietas", "bilieto", "rezervacija", "rezervacijos", "siunta", "siuntos", "sekimo numeris", "užklausa", "užklausos", "kvitas", "čekis", "čekio", "kliento numeris"],
            .amount: ["suma", "sumą", "sumos", "bendra suma", "iš viso", "kaina", "kainą", "kainos", "likutis", "likutį", "pinigų grąžinimas", "mokestis", "mokesčio", "mokėjimas", "mokėjimo", "išlaidos"],
        ],
        "lv": [
            .name: ["vārds", "vārdu", "vārda", "uzvārds", "pilns vārds", "vārds uzvārds", "klients", "klienta", "klientam", "saņēmējs", "saņēmēja", "kontaktpersona", "kontaktpersonas", "pircējs", "pircēja", "adresāts"],
            .phone: ["tālrunis", "tālruņa", "tālr", "tel", "telefons", "telefona", "mobilais", "mob", "mobilā tālruņa", "whatsapp"],
            .email: ["e-pasts", "e-pasta", "e-pastu", "epasts", "epasta", "e-pasta adrese", "e-mail", "email"],
            .address: ["adrese", "adresi", "adreses", "piegādes adrese", "pasta adrese", "juridiskā adrese", "iela", "ielas", "galamērķis"],
            .date: ["datums", "datumu", "datuma", "datumā", "termiņš", "termiņu", "termiņa", "apmaksas termiņš", "diena", "dienā", "kad"],
            .order: ["pasūtījums", "pasūtījuma", "pasūtījumu", "rēķins", "rēķina", "biļete", "biļetes", "rezervācija", "rezervācijas", "atsauce", "atsauces numurs", "izsekošanas numurs", "sūtījums", "sūtījuma", "pieteikums", "pieteikuma", "čeks", "kvīts", "klienta numurs"],
            .amount: ["summa", "summu", "summas", "kopsumma", "kopā", "cena", "cenu", "cenas", "atlikums", "atmaksa", "atmaksas", "maksa", "maksājums", "maksājuma", "apmaksa", "izmaksas"],
        ],
        "ml": [
            .name: ["പേര്", "ഉപഭോക്താവ്", "ഉപഭോക്താവിന്റെ", "കസ്റ്റമർ", "കസ്റ്റമറുടെ", "ക്ലയന്റ്", "സ്വീകർത്താവ്", "അതിഥി", "യാത്രക്കാരൻ", "യാത്രക്കാരി"],
            .phone: ["ഫോൺ", "മൊബൈൽ", "വാട്സ്ആപ്പ്", "വാട്സാപ്പ്", "വാട്ട്സ്ആപ്പ്", "ടെലിഫോൺ", "ബന്ധപ്പെടേണ്ട നമ്പർ", "കോൺടാക്ട് നമ്പർ"],
            .email: ["ഇമെയിൽ", "ഈമെയിൽ", "ഇ-മെയിൽ", "ഇ മെയിൽ", "മെയിൽ", "മെയിൽ ഐഡി", "ജിമെയിൽ"],
            .address: ["വിലാസം", "മേൽവിലാസം", "വിലാസത്തിലേക്ക്", "അഡ്രസ്", "അഡ്രസ്സ്", "തെരുവ്", "റോഡ്", "ഷിപ്പിംഗ്", "ലൊക്കേഷൻ", "സ്ഥലം"],
            .date: ["തീയതി", "തീയ്യതി", "തിയതി", "തിയ്യതി", "ദിവസം", "ഡേറ്റ്", "സമയപരിധി", "ഡെഡ്‌ലൈൻ", "ഡെഡ്ലൈൻ", "എപ്പോൾ"],
            .order: ["ഓർഡർ", "ഇൻവോയ്സ്", "ഇൻവോയിസ്", "ബിൽ നമ്പർ", "രസീത്", "രശീത്", "ടിക്കറ്റ്", "ബുക്കിംഗ്", "ബുക്കിങ്", "റിസർവേഷൻ", "ട്രാക്കിംഗ്", "ട്രാക്കിങ്", "റഫറൻസ്", "കേസ്", "പരാതി നമ്പർ", "പിഎൻആർ"],
            .amount: ["തുക", "ആകെ", "ടോട്ടൽ", "വില", "നിരക്ക്", "ഫീസ്", "ചാർജ്", "ചെലവ്", "പണം", "പേയ്‌മെന്റ്", "പേയ്മെന്റ്", "കുടിശ്ശിക", "ബാക്കി", "ബാലൻസ്", "റീഫണ്ട്", "രൂപ", "വാടക", "അമൗണ്ട്"],
        ],
        "mr": [
            .name: ["नाव", "आडनाव", "ग्राहक", "ग्राहकाचे", "ग्राहकाचा", "कस्टमर", "क्लायंट", "प्राप्तकर्ता", "पाहुणे", "पाहुणा", "प्रवासी"],
            .phone: ["फोन", "फ़ोन", "मोबाईल", "मोबाइल", "मो", "भ्रमणध्वनी", "दूरध्वनी", "संपर्क क्रमांक", "संपर्क नंबर", "व्हॉट्सॲप", "व्हॉट्सअॅप", "व्हाट्सअप", "व्हाट्सएप"],
            .email: ["ईमेल", "ई-मेल", "इमेल", "ई मेल", "मेल आयडी", "जीमेल"],
            .address: ["पत्ता", "पत्त्यावर", "ॲड्रेस", "अॅड्रेस", "एड्रेस", "रस्ता", "गल्ली", "शिपिंग", "ठिकाण", "लोकेशन"],
            .date: ["तारीख", "तारखेला", "तारखेस", "दिनांक", "दिवस", "दिवशी", "डेट", "अंतिम मुदत", "डेडलाईन", "डेडलाइन", "कधी", "केव्हा"],
            .order: ["ऑर्डर", "ऑर्डरचा", "आर्डर", "इनव्हॉइस", "इन्व्हॉइस", "बिल क्रमांक", "बिल नंबर", "पावती", "तिकीट", "तिकिट", "बुकिंग", "आरक्षण", "ट्रॅकिंग", "संदर्भ क्रमांक", "रेफरन्स", "केस", "तक्रार क्रमांक", "पीएनआर"],
            .amount: ["रक्कम", "एकूण", "टोटल", "किंमत", "मूल्य", "शुल्क", "फी", "चार्ज", "खर्च", "पेमेंट", "देय", "थकबाकी", "बॅलन्स", "शिल्लक", "परतावा", "रिफंड", "रुपये", "भाडे", "अमाउंट"],
        ],
        "ms": [
            .name: ["nama", "nama penuh", "nama pelanggan", "pelanggan", "penerima", "nama penerima", "pembeli", "kepada"],
            .phone: ["telefon", "no. telefon", "no telefon", "nombor telefon", "no. tel", "no tel", "tel", "telefon bimbit", "handphone", "h/p", "hp", "nombor hp", "whatsapp", "wa"],
            .email: ["emel", "e-mel", "email", "e-mail", "mel", "alamat emel"],
            .address: ["alamat", "alamat penghantaran", "alamat pelanggan", "alamat penerima", "hantar ke", "jalan", "poskod"],
            .date: ["tarikh", "hari", "bila", "tarikh akhir", "tarikh tamat", "tarikh luput", "tarikh penghantaran", "tarikh bayaran", "tarikh tempahan", "temujanji"],
            .order: ["nombor pesanan", "no. pesanan", "no pesanan", "id pesanan", "order id", "nombor invois", "no. invois", "no invois", "nombor tempahan", "no. tempahan", "kod tempahan", "nombor tiket", "no. tiket", "no. resit", "nombor resit", "rujukan", "no. rujukan", "nombor penjejakan", "nombor tracking"],
            .amount: ["jumlah", "jumlah bayaran", "harga", "baki", "bayaran balik", "yuran", "kos", "kos penghantaran", "caj", "caj penghantaran", "deposit", "pulangan wang"],
        ],
        "nb": [
            .name: ["navn", "fornavn", "etternavn", "fullt navn", "kunde", "kunden", "kundenavn", "mottaker", "mottakeren", "kontaktperson", "kontakt", "klient", "kjøper", "kjøperen"],
            .phone: ["telefon", "telefonnummer", "telefonnr", "tlf", "tlfnr", "mobil", "mobilnummer", "mobilnr", "mobiltelefon", "whatsapp"],
            .email: ["e-post", "epost", "e-postadresse", "epostadresse", "e-mail", "email", "mail", "mailadresse"],
            .address: ["adresse", "adressen", "leveringsadresse", "postadresse", "gateadresse", "fakturaadresse", "hjemmeadresse", "gate", "gatenavn", "vei", "leveringssted", "sendes til", "leveres til"],
            .date: ["dato", "datoen", "leveringsdato", "bestillingsdato", "ordredato", "hentedato", "forfallsdato", "forfall", "frist", "tidsfrist", "betalingsfrist", "dag", "når", "tidspunkt", "ankomstdato", "avtaledato"],
            .order: ["ordre", "ordrenummer", "ordrenr", "bestilling", "bestillingen", "bestillingsnummer", "bestillingsnr", "faktura", "fakturanummer", "fakturanr", "billett", "booking", "bookingnummer", "reservasjon", "referanse", "ref", "referansenummer", "sporingsnummer", "saksnummer", "kvittering"],
            .amount: ["beløp", "beløpet", "totalbeløp", "sum", "summen", "total", "totalt", "pris", "prisen", "saldo", "refusjon", "tilbakebetaling", "gebyr", "avgift", "kostnad", "kostnader", "betaling", "å betale", "rabatt"],
        ],
        "nl": [
            .name: ["naam", "voornaam", "achternaam", "klant", "klantnaam", "ontvanger", "geadresseerde", "contactpersoon", "contact", "koper", "gast"],
            .phone: ["telefoon", "telefoonnummer", "telefoonnr", "tel", "telnr", "mobiel", "mobiele", "gsm", "06-nummer", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-mailadres", "emailadres", "mailadres"],
            .address: ["adres", "afleveradres", "bezorgadres", "verzendadres", "factuuradres", "postadres", "straat", "straatnaam", "huisnummer", "postcode", "woonplaats"],
            .date: ["datum", "dag", "deadline", "vervaldatum", "leverdatum", "afleverdatum", "bezorgdatum", "bezorgdag", "besteldatum", "factuurdatum", "betaaldatum", "afspraak", "wanneer"],
            .order: ["bestelling", "bestelnummer", "ordernummer", "order", "factuur", "factuurnummer", "ticket", "ticketnummer", "boeking", "boekingsnummer", "reservering", "reserveringsnummer", "trackingnummer", "track & trace", "zendingnummer", "dossiernummer", "referentie", "kenmerk", "klantnummer", "nr"],
            .amount: ["bedrag", "totaal", "totaalbedrag", "eindbedrag", "factuurbedrag", "prijs", "saldo", "terugbetaling", "restitutie", "kosten", "verzendkosten", "betaling", "tarief", "vergoeding", "aanbetaling", "te betalen"],
        ],
        "or": [
            .name: ["ନାମ", "ନାଁ", "ଗ୍ରାହକ", "ଗ୍ରାହକଙ୍କ", "କଷ୍ଟମର", "କଷ୍ଟମର୍", "କ୍ଲାଏଣ୍ଟ", "ପ୍ରାପକ", "ଗ୍ରହୀତା", "ଅତିଥି", "ଯାତ୍ରୀ"],
            .phone: ["ଫୋନ", "ଫୋନ୍", "ମୋବାଇଲ", "ମୋବାଇଲ୍", "ହ୍ୱାଟସଆପ", "ହ୍ୱାଟସଆପ୍", "ୱାଟସଆପ", "ଟେଲିଫୋନ", "ଦୂରଭାଷ", "ଯୋଗାଯୋଗ ନମ୍ବର"],
            .email: ["ଇମେଲ", "ଇମେଲ୍", "ଇ-ମେଲ", "ଇ-ମେଲ୍", "ଈମେଲ", "ମେଲ ଆଇଡି", "ଜିମେଲ"],
            .address: ["ଠିକଣା", "ଠିକଣାରେ", "ଆଡ୍ରେସ", "ଆଡ୍ରେସ୍", "ରାସ୍ତା", "ଗଳି", "ସିପିଂ", "ଶିପିଂ", "ଲୋକେସନ"],
            .date: ["ତାରିଖ", "ତାରିଖ୍", "ତାରିଖରେ", "ଦିନ", "ଡେଟ", "ସମୟସୀମା", "ଡେଡଲାଇନ", "କେବେ"],
            .order: ["ଅର୍ଡର", "ଅର୍ଡର୍", "ଇନଭଏସ", "ଇନଭଏସ୍", "ବିଲ ନମ୍ବର", "ବିଲ୍ ନମ୍ବର", "ରସିଦ", "ରସିଦ୍", "ଟିକେଟ", "ଟିକେଟ୍", "ବୁକିଂ", "ରିଜର୍ଭେସନ", "ଟ୍ରାକିଂ", "ରେଫରେନ୍ସ", "କେସ", "ଅଭିଯୋଗ ନମ୍ବର", "ପିଏନଆର"],
            .amount: ["ରାଶି", "ମୋଟ", "ଟୋଟାଲ", "ମୂଲ୍ୟ", "ଦାମ", "ଦର", "ଫି", "ଚାର୍ଜ", "ଖର୍ଚ୍ଚ", "ଦେୟ", "ପେମେଣ୍ଟ", "ପୈଠ", "ବାକି", "ବାଲାନ୍ସ", "ରିଫଣ୍ଡ", "ଟଙ୍କା", "ଭଡ଼ା"],
        ],
        "pa": [
            .name: ["ਨਾਮ", "ਨਾਂ", "ਗਾਹਕ", "ਕਸਟਮਰ", "ਕਲਾਇੰਟ", "ਪ੍ਰਾਪਤਕਰਤਾ", "ਮਹਿਮਾਨ", "ਯਾਤਰੀ", "ਮੁਸਾਫ਼ਰ", "ਮੁਸਾਫਰ"],
            .phone: ["ਫ਼ੋਨ", "ਫੋਨ", "ਮੋਬਾਈਲ", "ਮੋਬਾਇਲ", "ਵਟਸਐਪ", "ਵ੍ਹਟਸਐਪ", "ਵਟਸਅਪ", "ਟੈਲੀਫ਼ੋਨ", "ਟੈਲੀਫੋਨ", "ਸੰਪਰਕ ਨੰਬਰ"],
            .email: ["ਈਮੇਲ", "ਈ-ਮੇਲ", "ਈ ਮੇਲ", "ਇਮੇਲ", "ਮੇਲ ਆਈਡੀ", "ਜੀਮੇਲ"],
            .address: ["ਪਤਾ", "ਪਤੇ", "ਐਡਰੈੱਸ", "ਐਡਰੈਸ", "ਗਲੀ", "ਸੜਕ", "ਸ਼ਿਪਿੰਗ", "ਟਿਕਾਣਾ", "ਲੋਕੇਸ਼ਨ"],
            .date: ["ਤਾਰੀਖ਼", "ਤਾਰੀਖ", "ਤਰੀਕ", "ਤਾਰੀਕ", "ਮਿਤੀ", "ਦਿਨ", "ਡੇਟ", "ਡੈੱਡਲਾਈਨ", "ਡੈਡਲਾਈਨ", "ਕਦੋਂ"],
            .order: ["ਆਰਡਰ", "ਇਨਵੌਇਸ", "ਇਨਵਾਇਸ", "ਬਿੱਲ ਨੰਬਰ", "ਬਿਲ ਨੰਬਰ", "ਰਸੀਦ", "ਟਿਕਟ", "ਬੁਕਿੰਗ", "ਰਿਜ਼ਰਵੇਸ਼ਨ", "ਟਰੈਕਿੰਗ", "ਟ੍ਰੈਕਿੰਗ", "ਹਵਾਲਾ ਨੰਬਰ", "ਰੈਫਰੈਂਸ", "ਕੇਸ", "ਸ਼ਿਕਾਇਤ ਨੰਬਰ", "ਪੀਐਨਆਰ"],
            .amount: ["ਰਕਮ", "ਕੁੱਲ", "ਕੁਲ", "ਟੋਟਲ", "ਕੀਮਤ", "ਮੁੱਲ", "ਭਾਅ", "ਫ਼ੀਸ", "ਫੀਸ", "ਚਾਰਜ", "ਖ਼ਰਚਾ", "ਖਰਚਾ", "ਭੁਗਤਾਨ", "ਪੇਮੈਂਟ", "ਬਕਾਇਆ", "ਬੈਲੇਂਸ", "ਰਿਫੰਡ", "ਰੁਪਏ", "ਕਿਰਾਇਆ"],
        ],
        "pl": [
            .name: ["imię", "nazwisko", "imię i nazwisko", "klient", "klientka", "odbiorca", "adresat", "osoba kontaktowa", "kupujący"],
            .phone: ["telefon", "telefonu", "numer telefonu", "tel", "komórka", "komórki", "komórkowy", "numer komórkowy", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-maila", "maila", "mailowy", "e-mailowy", "poczta elektroniczna"],
            .address: ["adres", "adresu", "adresem", "adres dostawy", "adres do wysyłki", "adres wysyłki", "miejsce dostawy", "adres zamieszkania", "adres korespondencyjny", "ulica", "ul"],
            .date: ["data", "datę", "daty", "dzień", "dnia", "do dnia", "termin", "terminu", "kiedy", "deadline"],
            .order: ["zamówienie", "numer zamówienia", "nr zamówienia", "id zamówienia", "faktura", "numer faktury", "nr faktury", "bilet", "numer biletu", "rezerwacja", "numer rezerwacji", "nr rezerwacji", "zgłoszenie", "numer zgłoszenia", "numer przesyłki", "numer śledzenia", "paragon", "numer paragonu", "numer referencyjny", "numer klienta"],
            .amount: ["kwota", "kwotę", "kwoty", "suma", "cena", "cenę", "ceny", "razem", "łącznie", "do zapłaty", "saldo", "zwrot pieniędzy", "opłata", "opłaty", "koszt", "koszty", "płatność", "należność", "wartość"],
        ],
        "pt": [
            .name: ["nome", "sobrenome", "apelido", "cliente", "destinatário", "destinatario", "contato", "contacto", "comprador", "compradora", "hóspede", "hospede", "titular"],
            .phone: ["telefone", "tel", "telemóvel", "telemovel", "celular", "cel", "whatsapp", "whats", "wpp", "fone"],
            .email: ["email", "e-mail", "mail", "correio eletrónico", "correio eletrônico", "endereço eletrônico", "endereço eletrónico"],
            .address: ["endereço", "endereco", "endereço do cliente", "morada", "morada do cliente", "rua", "cep", "código postal", "codigo postal", "bairro", "logradouro", "entregar em"],
            .date: ["data", "dia", "prazo", "vencimento", "quando", "agendamento", "marcação", "marcacao", "previsão de entrega", "data do pedido", "data da encomenda", "data da fatura", "data de pagamento", "data do pagamento", "data da reserva"],
            .order: ["pedido", "encomenda", "fatura", "factura", "nota fiscal", "bilhete", "ticket", "reserva", "rastreio", "rastreamento", "protocolo", "caso", "referência", "referencia", "ref", "recibo", "comprovante", "chamado", "código do cliente"],
            .amount: ["valor", "valor do pedido", "valor da encomenda", "total", "total do pedido", "preço", "preco", "quantia", "montante", "saldo", "reembolso", "estorno", "taxa", "custo", "pagamento", "frete", "portes", "a pagar"],
        ],
        "ro": [
            .name: ["nume", "numele", "prenume", "client", "clientul", "clientului", "clienta", "destinatar", "destinatarul", "destinatarului", "contact", "cumpărător", "cumparator", "beneficiar"],
            .phone: ["telefon", "telefonul", "tel", "mobil", "mobilul", "celular", "whatsapp"],
            .email: ["email", "e-mail", "mail", "emailul", "e-mailul", "poștă electronică", "posta electronica"],
            .address: ["adresă", "adresa", "adresa clientului", "stradă", "strada", "str", "cod poștal", "cod poştal", "cod postal", "localitate", "localitatea", "domiciliu", "domiciliul"],
            .date: ["data", "dată", "ziua", "zi", "termen", "termenul", "scadență", "scadența", "scadenţă", "scadenta", "programare", "programarea", "când", "cand"],
            .order: ["comandă", "comanda", "numărul comenzii", "nr. comenzii", "factură", "factura", "numărul facturii", "bilet", "tichet", "ticket", "rezervare", "rezervarea", "awb", "număr de urmărire", "referință", "referinta", "ref", "chitanță", "cod client", "nr"],
            .amount: ["sumă", "suma", "total", "totalul", "preț", "pret", "prețul", "preţ", "soldul", "rambursare", "ramburs", "taxă", "taxa", "cost", "plată", "plata", "comision", "avans", "valoare", "valoarea"],
        ],
        "ru": [
            .name: ["имя", "ваше имя", "имя клиента", "фио", "ф.и.о.", "имя и фамилия", "фамилия", "клиент", "покупатель", "получатель", "заказчик", "контакт", "контактное лицо", "кому"],
            .phone: ["телефон", "телефона", "телефону", "тел", "номер телефона", "контактный номер", "моб", "мобильный", "мобильного", "сотовый", "whatsapp", "ватсап", "вотсап", "вацап"],
            .email: ["email", "e-mail", "эл. почта", "эл.почта", "электронная почта", "электронной почты", "почта", "имейл", "емейл", "мейл"],
            .address: ["адрес", "адреса", "адресу", "адрес доставки", "адрес получателя", "место доставки", "улица", "ул", "куда", "пункт выдачи", "пвз"],
            .date: ["дата", "дату", "дата доставки", "дата записи", "срок", "срок доставки", "срок оплаты", "дедлайн", "день", "день недели", "когда"],
            .order: ["заказ", "номер заказа", "№ заказа", "трек", "трек-номер", "номер отслеживания", "накладная", "номер накладной", "бронь", "номер брони", "бронирование", "номер бронирования", "заявка", "номер заявки", "тикет", "номер тикета", "номер обращения", "чек", "квитанция", "инвойс"],
            .amount: ["сумма", "сумму", "сумма возврата", "итого", "цена", "стоимость", "баланс", "остаток", "возврат", "комиссия", "оплата", "к оплате", "предоплата", "доплата", "долг", "задолженность", "руб"],
        ],
        "sk": [
            .name: ["meno", "priezvisko", "meno a priezvisko", "celé meno", "zákazník", "zákazníčka", "príjemca", "adresát", "kontaktná osoba", "kupujúci", "klient"],
            .phone: ["telefón", "telefónu", "telefónne číslo", "tel", "mobil", "mobilu", "mobilné číslo", "whatsapp"],
            .email: ["e-mail", "email", "mail", "e-mailu", "e-mailová", "e-mailová adresa", "emailová"],
            .address: ["adresa", "adresu", "adresy", "doručovacia adresa", "fakturačná adresa", "adresa doručenia", "adresa príjemcu", "adresa zákazníka", "miesto doručenia", "ulica"],
            .date: ["dátum", "termín", "termínu", "deň", "dňa", "lehota", "splatnosť", "dátum splatnosti", "kedy", "deadline"],
            .order: ["objednávka", "objednávku", "číslo objednávky", "č. objednávky", "id objednávky", "faktúra", "faktúru", "číslo faktúry", "vstupenka", "lístok", "rezervácia", "rezerváciu", "číslo rezervácie", "tiket", "číslo zásielky", "sledovacie číslo", "účtenka", "variabilný symbol", "vs", "číslo zákazníka"],
            .amount: ["suma", "sumu", "sumy", "čiastka", "čiastku", "cena", "cenu", "celkom", "celková suma", "celková cena", "zostatok", "vrátenie peňazí", "poplatok", "poplatku", "náklady", "platba", "platbu", "k úhrade", "k zaplateniu"],
        ],
        "sl": [
            .name: ["ime", "priimek", "ime in priimek", "polno ime", "stranka", "kupec", "prejemnik", "naslovnik", "kontaktna oseba", "naročnik"],
            .phone: ["telefon", "telefona", "telefonska številka", "tel", "gsm", "mobitel", "mobilna številka", "mobilni telefon", "whatsapp"],
            .email: ["e-pošta", "e-pošte", "e-poštni naslov", "epošta", "e-naslov", "elektronska pošta", "elektronske pošte", "e-mail", "email", "mail"],
            .address: ["naslov", "naslova", "naslov za dostavo", "dostavni naslov", "naslov dostave", "poštni naslov", "domači naslov", "kraj dostave", "ulica"],
            .date: ["datum", "datuma", "datum dostave", "rok", "rok plačila", "termin", "termina", "dan", "dne", "kdaj"],
            .order: ["naročilo", "številka naročila", "št. naročila", "račun", "vstopnica", "rezervacija", "številka rezervacije", "sklic", "referenca", "številka pošiljke", "sledilna številka", "številka sledenja", "zahtevek", "številka zahtevka", "potrdilo o nakupu", "številka stranke"],
            .amount: ["znesek", "zneska", "skupni znesek", "skupaj", "cena", "ceno", "cene", "vračilo denarja", "strošek", "stroški", "provizija", "pristojbina", "poštnina", "plačilo", "za plačilo"],
        ],
        "sr": [
            .name: ["име", "име и презиме", "презиме", "купац", "клијент", "прималац", "наручилац", "контакт особа", "контакт", "ime", "ime i prezime", "prezime", "kupac", "klijent", "primalac", "naručilac", "kontakt osoba", "kontakt"],
            .phone: ["телефон", "телефона", "тел", "број телефона", "мобилни", "мобилног", "моб", "вајбер", "telefon", "telefona", "tel", "broj telefona", "mobilni", "mobilnog", "mob", "viber", "whatsapp"],
            .email: ["имејл", "имејла", "мејл", "мејла", "е-пошта", "е-поште", "електронска пошта", "email", "e-mail", "imejl", "mejl", "mail", "e-pošta", "e-pošte", "e-posta", "elektronska pošta"],
            .address: ["адреса", "адресу", "адресе", "адреса испоруке", "адреса за доставу", "улица", "ул", "место испоруке", "adresa", "adresu", "adrese", "adresa isporuke", "adresa za dostavu", "ulica", "ul", "mesto isporuke"],
            .date: ["датум", "датум испоруке", "рок", "рок испоруке", "рок плаћања", "термин", "дан", "када", "datum", "datum isporuke", "rok", "rok isporuke", "rok plaćanja", "termin", "dan", "kada"],
            .order: ["поруџбина", "број поруџбине", "наруџбина", "број наруџбине", "фактура", "број фактуре", "резервација", "број резервације", "број пошиљке", "број за праћење", "porudžbina", "broj porudžbine", "narudžbina", "broj narudžbine", "faktura", "broj fakture", "rezervacija", "broj rezervacije", "broj pošiljke", "broj za praćenje"],
            .amount: ["износ", "укупно", "цена", "салдо", "повраћај новца", "накнада", "трошак", "уплата", "за уплату", "попуст", "iznos", "ukupno", "cena", "saldo", "povraćaj novca", "naknada", "trošak", "uplata", "za uplatu", "popust"],
        ],
        "sv": [
            .name: ["namn", "namnet", "förnamn", "efternamn", "kund", "kunden", "kundens", "kundnamn", "mottagare", "mottagaren", "mottagarens", "kontaktperson", "kontakt", "köpare", "gäst"],
            .phone: ["telefon", "telefonnummer", "tel", "tfn", "telnr", "mobil", "mobilnummer", "mobilnr", "mobiltelefon", "whatsapp"],
            .email: ["e-post", "epost", "e-postadress", "epostadress", "mejl", "mejladress", "mail", "mailadress", "email", "e-mail"],
            .address: ["adress", "adressen", "leveransadress", "postadress", "gatuadress", "faktureringsadress", "fakturaadress", "hemadress", "utdelningsadress", "gata", "postnummer", "postnr"],
            .date: ["datum", "datumet", "dag", "deadline", "förfallodag", "förfallodatum", "leveransdatum", "leveransdag", "orderdatum", "fakturadatum", "beställningsdatum", "bokningsdatum", "sista betalningsdag", "när"],
            .order: ["order", "ordern", "ordernummer", "ordernr", "beställning", "beställningsnummer", "faktura", "fakturan", "fakturanummer", "biljett", "ärende", "ärendenummer", "bokning", "bokningsnummer", "reservation", "spårningsnummer", "kollinummer", "referens", "kvitto", "kundnummer"],
            .amount: ["belopp", "beloppet", "summa", "summan", "totalt", "totalbelopp", "pris", "priset", "totalpris", "saldo", "återbetalning", "kostnad", "avgift", "fraktkostnad", "betalning", "att betala", "fakturabelopp"],
        ],
        "sw": [
            .name: ["jina", "majina", "jina kamili", "jina la mteja", "mteja", "wateja", "mpokeaji", "jina la mpokeaji", "mnunuzi"],
            .phone: ["simu", "namba ya simu", "nambari ya simu", "simu ya mkononi", "rununu", "whatsapp", "namba ya whatsapp", "namba ya m-pesa", "namba ya mpesa"],
            .email: ["barua pepe", "baruapepe", "barua-pepe", "imeli", "email", "e-mail"],
            .address: ["anwani", "anwani ya mteja", "anwani ya mpokeaji", "mahali", "mahali pa kupeleka", "mahali pa kufikisha", "eneo", "mtaa", "s.l.p"],
            .date: ["tarehe", "siku", "lini", "tarehe ya mwisho", "tarehe ya kufikisha", "tarehe ya malipo", "tarehe ya oda", "muda wa mwisho"],
            .order: ["namba ya oda", "nambari ya oda", "oda namba", "namba ya ankara", "ankara namba", "namba ya risiti", "risiti namba", "namba ya tiketi", "namba ya uhifadhi", "namba ya kumbukumbu", "kumb. na", "namba ya ufuatiliaji", "namba ya muamala", "namba ya kesi"],
            .amount: ["kiasi", "kiasi cha malipo", "kiasi cha pesa", "jumla", "bei", "salio", "ada", "gharama", "gharama ya usafiri", "nauli", "marejesho ya pesa", "kurejeshewa pesa", "pesa"],
        ],
        "ta": [
            .name: ["பெயர்", "பேர்", "வாடிக்கையாளர்", "வாடிக்கையாளரின்", "கஸ்டமர்", "கிளையன்ட்", "க்ளையன்ட்", "பெறுநர்", "பெறுபவர்", "விருந்தினர்", "பயணி"],
            .phone: ["தொலைபேசி", "போன்", "ஃபோன்", "கைபேசி", "கைப்பேசி", "அலைபேசி", "மொபைல்", "செல்போன்", "வாட்ஸ்அப்", "வாட்ஸ்ஆப்", "வாட்சப்", "தொடர்பு எண்"],
            .email: ["மின்னஞ்சல்", "மின்அஞ்சல்", "இமெயில்", "ஈமெயில்", "இ-மெயில்", "மெயில்", "ஜிமெயில்"],
            .address: ["முகவரி", "முகவரிக்கு", "விலாசம்", "அட்ரஸ்", "அட்ரெஸ்", "தெரு", "சாலை", "ஷிப்பிங்", "இருப்பிடம்", "லொகேஷன்", "லோகேஷன்"],
            .date: ["தேதி", "திகதி", "நாள்", "டேட்", "காலக்கெடு", "டெட்லைன்", "எப்போது"],
            .order: ["ஆர்டர்", "இன்வாய்ஸ்", "விலைப்பட்டியல்", "பில் எண்", "பில் நம்பர்", "ரசீது", "டிக்கெட்", "டிக்கட்", "புக்கிங்", "முன்பதிவு", "டிராக்கிங்", "ட்ராக்கிங்", "குறிப்பு எண்", "ரெஃபரன்ஸ்", "கேஸ்", "புகார் எண்", "பிஎன்ஆர்"],
            .amount: ["தொகை", "மொத்தம்", "டோட்டல்", "விலை", "கட்டணம்", "கட்டணங்கள்", "சார்ஜ்", "செலவு", "பணம்", "பேமெண்ட்", "நிலுவை", "பாக்கி", "பேலன்ஸ்", "ரீஃபண்ட்", "ரிஃபண்ட்", "ரூபாய்", "வாடகை", "அமவுண்ட்"],
        ],
        "te": [
            .name: ["పేరు", "కస్టమర్", "వినియోగదారు", "వినియోగదారుడు", "ఖాతాదారు", "క్లయింట్", "గ్రహీత", "స్వీకర్త", "అతిథి", "ప్రయాణికుడు", "ప్రయాణీకుడు"],
            .phone: ["ఫోన్", "ఫోను", "మొబైల్", "సెల్ నంబర్", "సెల్ నెంబర్", "వాట్సాప్", "వాట్సప్", "టెలిఫోన్", "సంప్రదింపు నంబర్", "కాంటాక్ట్ నంబర్"],
            .email: ["ఈమెయిల్", "ఇమెయిల్", "ఈ-మెయిల్", "ఇ-మెయిల్", "మెయిల్", "మెయిల్ ఐడి", "జీమెయిల్"],
            .address: ["చిరునామా", "చిరునామాకు", "అడ్రస్", "అడ్రెస్", "వీధి", "రోడ్డు", "షిప్పింగ్", "లొకేషన్", "లోకేషన్"],
            .date: ["తేదీ", "తేది", "తారీఖు", "తారీకు", "రోజు", "డేట్", "గడువు", "డెడ్‌లైన్", "డెడ్లైన్", "ఎప్పుడు"],
            .order: ["ఆర్డర్", "ఆర్డరు", "ఇన్‌వాయిస్", "ఇన్వాయిస్", "బిల్లు నంబర్", "బిల్ నంబర్", "రసీదు", "టికెట్", "టిక్కెట్", "బుకింగ్", "రిజర్వేషన్", "ట్రాకింగ్", "రిఫరెన్స్", "కేసు", "కేస్", "ఫిర్యాదు నంబర్", "పీఎన్‌ఆర్", "పీఎన్ఆర్"],
            .amount: ["మొత్తం", "టోటల్", "ధర", "రేటు", "ఫీజు", "ఛార్జీ", "ఛార్జీలు", "చార్జ్", "ఖర్చు", "చెల్లింపు", "పేమెంట్", "బాకీ", "బ్యాలెన్స్", "రీఫండ్", "రిఫండ్", "రూపాయలు", "అద్దె", "డబ్బు", "అమౌంట్"],
        ],
        "th": [
            .name: ["ชื่อ", "ชื่อลูกค้า", "ลูกค้า", "คุณลูกค้า", "ผู้รับ", "ชื่อผู้รับ", "นามสกุล", "ชื่อ-นามสกุล", "ชื่อเล่น", "ผู้ติดต่อ"],
            .phone: ["โทร", "เบอร์โทร", "เบอร์โทรศัพท์", "โทรศัพท์", "เบอร์มือถือ", "เบอร์ติดต่อ", "หมายเลขโทรศัพท์"],
            .email: ["อีเมล", "อีเมล์", "อีเมลล์", "ไปรษณีย์อิเล็กทรอนิกส์", "email", "e-mail"],
            .address: ["ที่อยู่", "ที่อยู่จัดส่ง", "ที่อยู่ลูกค้า", "ที่อยู่ผู้รับ", "สถานที่จัดส่ง", "บ้านเลขที่", "ถนน"],
            .date: ["วันที่", "วันส่ง", "วันจัดส่ง", "กำหนดส่ง", "ครบกำหนด", "วันครบกำหนด", "กำหนดชำระ", "วันชำระ", "วันนัด", "วันจอง", "วันหมดอายุ", "เดดไลน์"],
            .order: ["เลขคำสั่งซื้อ", "หมายเลขคำสั่งซื้อ", "รหัสคำสั่งซื้อ", "เลขออเดอร์", "เลขที่ออเดอร์", "เลขที่ใบแจ้งหนี้", "เลขที่ใบเสร็จ", "เลขที่ใบกำกับภาษี", "เลขพัสดุ", "เลขแทร็ก", "เลขติดตามพัสดุ", "รหัสการจอง", "หมายเลขการจอง", "เลขที่การจอง", "เลขที่ตั๋ว", "หมายเลขตั๋ว", "เลขอ้างอิง", "เลขที่อ้างอิง"],
            .amount: ["ยอดรวม", "ยอดเงิน", "ยอดชำระ", "ยอดโอน", "ยอดออเดอร์", "ยอดคงเหลือ", "จำนวนเงิน", "ราคา", "ราคารวม", "ค่าส่ง", "ค่าจัดส่ง", "ค่าธรรมเนียม", "ค่าใช้จ่าย", "คืนเงิน", "เงินคืน", "มัดจำ"],
        ],
        "tr": [
            .name: ["ad", "adı", "ad soyad", "adı soyadı", "isim", "ismi", "i̇sim", "i̇smi", "soyad", "soyadı", "müşteri", "alıcı", "yetkili", "ilgili kişi", "i̇lgili kişi"],
            .phone: ["telefon", "telefonu", "telefon numarası", "tel", "tel no", "cep", "cep telefonu", "cep no", "gsm", "gsm no", "whatsapp", "irtibat numarası", "i̇rtibat numarası", "iletişim numarası", "i̇letişim numarası"],
            .email: ["e-posta", "eposta", "e-posta adresi", "elektronik posta", "e-mail", "email", "mail", "mail adresi"],
            .address: ["adres", "adresi", "adresiniz", "açık adres", "teslimat adresi", "teslim yeri", "sokak", "sok", "cadde", "cad", "mahalle", "mah"],
            .date: ["tarih", "tarihi", "teslim tarihi", "teslimat tarihi", "son tarih", "son ödeme tarihi", "vade", "vade tarihi", "termin", "randevu", "randevu tarihi", "gün", "günü", "ne zaman"],
            .order: ["sipariş", "sipariş no", "sipariş numarası", "sipariş kodu", "fatura", "fatura no", "fatura numarası", "takip no", "takip numarası", "kargo takip", "gönderi kodu", "rezervasyon", "rezervasyon no", "rezervasyon kodu", "pnr", "talep no", "talep numarası", "fiş no", "dekont", "bilet no"],
            .amount: ["tutar", "tutarı", "toplam", "toplam tutar", "fiyat", "fiyatı", "ücret", "ücreti", "bakiye", "borç", "ödeme", "ödenecek", "indirim", "kapora", "komisyon", "masraf", "tl"],
        ],
        "uk": [
            .name: ["ім'я", "ім’я", "імʼя", "піб", "п.і.б.", "прізвище", "клієнт", "покупець", "отримувач", "замовник", "контакт", "контактна особа", "кому"],
            .phone: ["телефон", "телефону", "тел", "номер телефону", "контактний номер", "моб", "мобільний", "мобільного", "viber", "вайбер", "whatsapp", "вотсап", "ватсап"],
            .email: ["email", "e-mail", "ел. пошта", "ел.пошта", "електронна пошта", "електронної пошти", "електронна адреса", "імейл", "емейл", "мейл"],
            .address: ["адреса", "адресу", "адреса доставки", "адреса отримувача", "місце доставки", "вулиця", "вул", "куди", "відділення", "відділення нп", "поштомат"],
            .date: ["дата", "дату", "дата доставки", "дата відправки", "дата запису", "термін", "строк", "термін оплати", "дедлайн", "день", "коли"],
            .order: ["номер замовлення", "№ замовлення", "замовлення №", "ттн", "номер ттн", "трек", "трек-номер", "номер відстеження", "накладна", "номер накладної", "бронь", "номер броні", "номер бронювання", "заявка", "номер заявки", "тікет", "номер звернення", "чек", "квитанція", "інвойс"],
            .amount: ["сума", "суму", "сума повернення", "разом", "ціна", "ціну", "вартість", "баланс", "залишок", "комісія", "оплата", "до сплати", "до оплати", "передоплата", "доплата", "борг", "заборгованість", "грн"],
        ],
        "ur": [
            .name: ["نام", "گاہک", "کسٹمر", "کلائنٹ", "خریدار", "صارف", "وصول کنندہ", "مہمان", "مسافر"],
            .phone: ["فون", "موبائل", "واٹس ایپ", "واٹس اپ", "واٹساپ", "وٹس ایپ", "ٹیلیفون", "ٹیلی فون", "رابطہ نمبر", "سیل نمبر", "ایزی پیسہ نمبر", "جاز کیش نمبر"],
            .email: ["ای میل", "ای-میل", "ایمیل", "ای میل آئی ڈی", "میل آئی ڈی", "جی میل"],
            .address: ["پتہ", "پتا", "پتے", "ایڈریس", "ایڈرس", "گلی", "سڑک", "شپنگ", "لوکیشن"],
            .date: ["تاریخ", "تاریخِ", "دن", "ڈیٹ", "ڈیڈ لائن", "ڈیڈلائن", "کب"],
            .order: ["آرڈر", "انوائس", "بل نمبر", "رسید", "ٹکٹ", "بکنگ", "ریزرویشن", "ٹریکنگ", "حوالہ نمبر", "ریفرنس", "کیس", "شکایت نمبر", "کنسائنمنٹ"],
            .amount: ["رقم", "ٹوٹل", "قیمت", "ریٹ", "فیس", "چارجز", "چارج", "خرچ", "لاگت", "ادائیگی", "پیمنٹ", "بیلنس", "بقایا", "ریفنڈ", "روپے", "کرایہ"],
        ],
        "vi": [
            .name: ["tên", "họ tên", "họ và tên", "khách hàng", "tên khách", "quý khách", "người nhận", "tên người nhận", "người liên hệ", "người đặt", "người đặt hàng"],
            .phone: ["số điện thoại", "điện thoại", "sđt", "sdt", "đt", "di động", "số di động", "zalo", "số zalo", "hotline", "whatsapp"],
            .email: ["email", "e-mail", "mail", "gmail", "thư điện tử", "địa chỉ email"],
            .address: ["địa chỉ", "địa chỉ giao hàng", "địa chỉ nhận hàng", "địa chỉ khách hàng", "địa chỉ người nhận", "nơi nhận", "nơi giao", "số nhà"],
            .date: ["ngày", "ngày giao", "ngày giao hàng", "ngày nhận hàng", "ngày hẹn", "lịch hẹn", "hạn chót", "thời hạn", "hạn thanh toán", "khi nào"],
            .order: ["mã đơn", "mã đơn hàng", "số đơn hàng", "đơn hàng số", "số hóa đơn", "số hoá đơn", "mã hóa đơn", "mã hoá đơn", "mã vé", "số vé", "mã đặt chỗ", "mã đặt phòng", "mã booking", "mã vận đơn", "vận đơn", "số biên lai", "mã tham chiếu", "mã giao dịch"],
            .amount: ["số tiền", "tổng tiền", "tổng cộng", "tổng số tiền", "tổng đơn", "tổng thanh toán", "tiền", "giá", "giá tiền", "số dư", "hoàn tiền", "tiền hoàn", "phí", "phí ship", "phí vận chuyển", "cước phí", "chi phí", "tiền cọc", "tiền thanh toán"],
        ],
        "zh-Hans": [
            .name: ["姓名", "名字", "客户", "顾客", "收货人", "收件人", "联系人", "称呼", "订购人", "下单人", "预订人"],
            .phone: ["电话", "手机", "手机号", "电话号码", "联系电话", "座机", "whatsapp"],
            .email: ["邮箱", "电子邮件", "电子邮箱", "邮件", "email", "e-mail"],
            .address: ["地址", "收货地址", "收件地址", "送货地址", "配送地址", "寄送地址", "街道"],
            .date: ["日期", "截止日期", "到期日", "期限", "交期", "交货日期", "发货日期", "送达日期", "预约日期", "哪天"],
            .order: ["订单", "订单号", "单号", "发票", "发票号", "工单", "预订", "预约号", "快递单号", "运单号", "物流单号", "收据", "编号", "参考号", "追踪号", "取件码"],
            .amount: ["金额", "总额", "总价", "总计", "合计", "价格", "价钱", "余额", "退款", "费用", "运费", "邮费", "付款", "实付", "应付", "单价", "售价", "定金", "订金"],
        ],
        "zh-Hant": [
            .name: ["姓名", "名字", "客戶", "顧客", "收件人", "收貨人", "聯絡人", "稱呼", "貴姓", "訂購人", "訂位人", "預約人"],
            .phone: ["電話", "手機", "手機號碼", "電話號碼", "行動電話", "聯絡電話", "市話", "whatsapp"],
            .email: ["電子郵件", "電郵", "郵件", "電子信箱", "信箱", "email", "e-mail"],
            .address: ["地址", "收件地址", "收貨地址", "送貨地址", "寄送地址", "配送地址", "通訊地址", "街道"],
            .date: ["日期", "截止日期", "到期日", "期限", "交期", "交貨日期", "出貨日", "到貨日", "取貨日", "預約日", "哪天"],
            .order: ["訂單", "訂單編號", "單號", "發票", "發票號碼", "工單", "預訂", "預約", "訂位", "追蹤號碼", "貨運單號", "物流單號", "收據", "編號", "案件編號"],
            .amount: ["金額", "總額", "總價", "總計", "合計", "價格", "價錢", "餘額", "退款", "費用", "運費", "付款", "實付", "應付", "單價", "售價", "訂金"],
        ],
    ]
    // END GENERATED label words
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
