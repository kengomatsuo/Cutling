import Foundation
import FoundationModels
import NaturalLanguage
func foot()->Double{ var i=task_vm_info_data_t(); var c=mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size/MemoryLayout<integer_t>.size)
 let r=withUnsafeMutablePointer(to:&i){ $0.withMemoryRebound(to:integer_t.self,capacity:Int(c)){ task_info(mach_task_self_,task_flavor_t(TASK_VM_INFO),$0,&c)}}
 return r==KERN_SUCCESS ? Double(i.phys_footprint)/1048576 : -1 }
@Generable struct Blanks { @Guide(description:"Spans in the text that change per use: names, dates, amounts, addresses") var spans:[Span] }
@Generable struct Span { var text:String; var label:String }
@main struct M { static func main() async throws {
 print("base", foot())
 let m = SystemLanguageModel(useCase:.contentTagging)
 let s = LanguageModelSession(model:m, instructions:"Find the parts of a saved reply that must be replaced each time it is sent.")
 print("session MB", foot())
 let texts = ["Hi Budi, your invoice 2024-118 of Rp 2.500.000 is due on 12 March. Thanks, Sari","Hola Marta, tu cita es el martes 5 de mayo a las 10:30 en Calle Mayor 12.","Lieber Herr Schmidt, Ihre Bestellung 5531 wird am 3. Juni geliefert."]
 for t in texts {
  let t0=Date()
  do { let r = try await s.respond(to:t, generating:Blanks.self); print(String(format:"%.0f ms", Date().timeIntervalSince(t0)*1000), r.content.spans.map{"\($0.text)=\($0.label)"}) } catch { print("ERR", error) }
  print(" MB", foot())
 }
 // tokenCount
 print("tokens:", try await m.tokenCount(for: texts[0]))
 // second session for warm latency
 let s2 = LanguageModelSession(model:m); s2.prewarm()
 let t0=Date(); let r = try await s2.respond(to:"Reply with one word: ok"); print("warm trivial ms", Date().timeIntervalSince(t0)*1000, r.content)
 print("final MB", foot())
}}
