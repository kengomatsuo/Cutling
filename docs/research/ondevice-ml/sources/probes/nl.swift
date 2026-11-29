import Foundation
import NaturalLanguage
import Vision
func foot()->Double{ var i=task_vm_info_data_t(); var c=mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size/MemoryLayout<integer_t>.size)
 let r=withUnsafeMutablePointer(to:&i){ $0.withMemoryRebound(to:integer_t.self,capacity:Int(c)){ task_info(mach_task_self_,task_flavor_t(TASK_VM_INFO),$0,&c)}}
 return r==KERN_SUCCESS ? Double(i.phys_footprint)/1048576 : -1 }
func ms(_ f:()->Void)->Double{ let t=Date(); f(); return Date().timeIntervalSince(t)*1000 }
print("base MB", foot())
let langs = "am ar hy bn bg my ca chr hr cs da nl en fi fr ka de el gu he hi hu is id it ja kn km ko lo ms ml mr mn nb or fa pl pt pa ro ru zh-Hans si sk es sv ta te th bo zh-Hant tr uk ur vi kk".split(separator:" ").map{NLLanguage(rawValue:String($0))}
var sentLangs:[String]=[]; var wordLangs:[String]=[]
for l in langs {
  if NLEmbedding.supportedSentenceEmbeddingRevisions(for:l).count>0 { sentLangs.append("\(l.rawValue)r\(NLEmbedding.supportedSentenceEmbeddingRevisions(for:l).sorted())") }
  if NLEmbedding.supportedRevisions(for:l).count>0 { wordLangs.append("\(l.rawValue)r\(Array(NLEmbedding.supportedRevisions(for:l)))") }
}
print("SENT langs(\(sentLangs.count)):", sentLangs.sorted().joined(separator:" "))
print("WORD langs(\(wordLangs.count)):", wordLangs.sorted().joined(separator:" "))
print("current sent rev en:", NLEmbedding.currentSentenceEmbeddingRevision(for:.english), "word", NLEmbedding.currentRevision(for:.english))
var e:NLEmbedding?
let tl = ms{ e = NLEmbedding.sentenceEmbedding(for:.english) }
print("load sentence en ms", tl, "dim", e?.dimension ?? -1, "MB after", foot())
var v:[Double]?
let t1 = ms{ v = e?.vector(for:"Please send me the invoice for last month") }
print("first vector ms", t1, v?.count ?? -1, "MB", foot())
let t2 = ms{ for i in 0..<200 { _ = e?.vector(for:"Thanks for your message number \(i), I will get back soon") } }
print("200 vectors ms", t2, "per", t2/200, "MB", foot())
let w = NLEmbedding.wordEmbedding(for:.english); print("word en dim", w?.dimension ?? -1, "MB", foot())
// contextual
print("--- contextual")
var total=0
let all = NLContextualEmbedding.contextualEmbeddings(forValues:[:])
for ce in all { print(ce.modelIdentifier, "dim", ce.dimension, "langs", ce.languages.map{$0.rawValue}.sorted().joined(separator:","), "scripts", ce.scripts.map{$0.rawValue}.joined(separator:","), "rev", ce.revision, "maxSeq", ce.maximumSequenceLength, "assets", ce.hasAvailableAssets) }
if let c = NLContextualEmbedding(language:.english) {
  print("ctx en id", c.modelIdentifier, "assets", c.hasAvailableAssets)
  if c.hasAvailableAssets {
    let l = ms{ try? c.load() }
    print("ctx load ms", l, "MB", foot())
    let r = ms{ _ = try? c.embeddingResult(for:"Please send me the invoice for last month", language:.english) }
    print("ctx embed ms", r, "MB", foot())
    let r2 = ms{ for i in 0..<50 { _ = try? c.embeddingResult(for:"Thanks for your message number \(i), I will get back soon", language:.english) } }
    print("ctx 50 embed per ms", r2/50, "MB", foot())
  }
}
// tagger
print("--- tagger nameType")
var ok:[String]=[]
for l in langs { let s = NLTagger.availableTagSchemes(for:.word, language:l); if s.contains(.nameType) { ok.append(l.rawValue) } }
print("nameType word-unit langs(\(ok.count)):", ok.sorted().joined(separator:" "))
var ok2:[String]=[]
for l in langs { let s = NLTagger.availableTagSchemes(for:.word, language:l); if s.contains(.lexicalClass) { ok2.append(l.rawValue) } }
print("lexicalClass langs(\(ok2.count)):", ok2.sorted().joined(separator:" "))
let tg = NLTagger(tagSchemes:[.nameType]); let txt = "Hi Budi, please send it to Jakarta before Friday. Regards, Sari from Acme"; tg.string=txt
var ps:[String]=[]
let tt = ms{ tg.enumerateTags(in:txt.startIndex..<txt.endIndex, unit:.word, scheme:.nameType, options:[.omitWhitespace,.omitPunctuation,.joinNames]){ t,r in if let t { ps.append("\(txt[r])=\(t.rawValue)") }; return true } }
print("tagger ms", tt, ps, "MB", foot())
let rec = NLLanguageRecognizer(); print("recog", ms{ rec.processString("Selamat pagi, apa kabar?") }, rec.dominantLanguage?.rawValue ?? "-")
print("recognizer supported count", langs.count)
// vision
print("--- vision")
let rq = VNRecognizeTextRequest()
for lvl in [VNRequestTextRecognitionLevel.accurate,.fast] { rq.recognitionLevel=lvl; print(lvl.rawValue, (try? rq.supportedRecognitionLanguages()) ?? []) }
print("final MB", foot())
