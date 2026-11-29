import Foundation
import DataDetection
import NaturalLanguage
func foot()->Double{ var i=task_vm_info_data_t(); var c=mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size/MemoryLayout<integer_t>.size)
 let r=withUnsafeMutablePointer(to:&i){ $0.withMemoryRebound(to:integer_t.self,capacity:Int(c)){ task_info(mach_task_self_,task_flavor_t(TASK_VM_INFO),$0,&c)}}
 return r==KERN_SUCCESS ? Double(i.phys_footprint)/1048576 : -1 }
let samples = [("en","Hi John, your invoice of $2,500.00 is due on March 12 at 3pm. Call 415-555-0134 or john@acme.com, 1 Infinite Loop, Cupertino CA 95014. Track 1Z999AA10123456784"),
("id","Halo Budi, tagihan Rp 2.500.000 jatuh tempo 12 Maret jam 15.00. Hubungi 0812-3456-7890, Jl. Sudirman No. 5, Jakarta"),
("de","Lieber Herr Schmidt, Ihre Rechnung über 1.250,50 € ist am 3. Juni fällig. Tel. 030 1234567, Hauptstraße 5, 10115 Berlin"),
("ja","田中様、請求書の金額は12,500円、支払期限は6月3日です。電話 03-1234-5678、東京都千代田区1-1"),
("es","Hola Marta, tu cita es el martes 5 de mayo a las 10:30. Importe 45,90 €. Calle Mayor 12, Madrid")]
@main struct M { static func main() async {
 for (l,t) in samples {
  let t0=Date()
  let d = try! NSDataDetector(types: NSTextCheckingAllTypes)
  let r = d.matches(in:t, range:NSRange(t.startIndex..., in:t))
  let ms=Date().timeIntervalSince(t0)*1000
  print("[NSDD \(l)] \(String(format:"%.0f",ms))ms", r.map{ "\((t as NSString).substring(with:$0.range))<\($0.resultType.rawValue)>" })
  let t1=Date(); var ms2:[String]=[]
  var o = DataDetector.Options(); o.documentLanguageCode = Locale.LanguageCode(l)
  for await m in t.dataDetectorMatches(.all, options:o) { if let rg=m.range { ms2.append("\(t[rg])<\(String(describing:m.details).prefix(18))>") } }
  print("[DD \(l)] \(String(format:"%.0f",Date().timeIntervalSince(t1)*1000))ms", ms2)
  let tg = NLTagger(tagSchemes:[.nameType]); tg.string=t; var ps:[String]=[]
  tg.enumerateTags(in:t.startIndex..<t.endIndex, unit:.word, scheme:.nameType, options:[.omitWhitespace,.omitPunctuation,.joinNames]){ tag,r in if let tag, tag != .otherWord { ps.append("\(t[r])=\(tag.rawValue)") }; return true }
  print("[tagger \(l)]", ps)
 }
 print("MB", foot())
}}
