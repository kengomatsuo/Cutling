import NaturalLanguage
func run(_ s: String, _ lang: NLLanguage?) {
    let tagger = NLTagger(tagSchemes: [.nameType]); tagger.string = s
    if let lang { tagger.setLanguage(lang, range: s.startIndex..<s.endIndex) }
    var out: [String] = []
    tagger.enumerateTags(in: s.startIndex..<s.endIndex, unit: .word, scheme: .nameType, options: [.omitWhitespace, .omitPunctuation, .joinNames]) { t, r in if let t, t != .otherWord { out.append("\(t.rawValue)[\(s[r])]") }; return true }
    print((lang?.rawValue ?? "auto"), "->", out.isEmpty ? "none" : out.joined(separator: " | "), "  <=", s.prefix(60))
}
run("Tim Cook visited Apple in Cupertino with Sundar Pichai.", .english)
run("Hi Bu Sari, this is Budi Santoso from PT Maju Jaya. Call me.", .english)
run("Hi Bu Sari, this is Budi Santoso from PT Maju Jaya. Call me.", nil)
run("Hi Sari, this is Budi Santoso. Call me tomorrow.", .english)
run("Selamat pagi Pak Andi, atas nama Rina Kusuma di Bandung.", .indonesian)
run("田中健二様、東京都港区に発送しました。", .japanese)
run("Hallo Herr Müller, hier ist Anna Schmidt aus Berlin.", .german)
