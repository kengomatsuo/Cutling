import Foundation
import FoundationModels
let m = SystemLanguageModel.default
print("availability:", m.availability)
print("contextSize:", m.contextSize)
print("variant:", m.variant.displayName)
print("caps vision/guided/reason/tool:", m.capabilities.contains(.vision), m.capabilities.contains(.guidedGeneration), m.capabilities.contains(.reasoning), m.capabilities.contains(.toolCalling))
let langs = m.supportedLanguages.map{ $0.minimalIdentifier }.sorted()
print("supportedLanguages(\(langs.count)):", langs.joined(separator:" "))
let t = SystemLanguageModel(useCase: .contentTagging)
print("tagging avail:", t.availability, "ctx", t.contextSize)
print(uname_machine())
func uname_machine()->String{ var u=utsname(); uname(&u); return withUnsafePointer(to:&u.machine){ $0.withMemoryRebound(to:CChar.self,capacity:256){String(cString:$0)}}}
