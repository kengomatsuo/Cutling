import Foundation
import NaturalLanguage
for l in ["en","de","es","fr","id","ja","zh-Hans","ko","ru","ar","hi","th","vi","tr","nb","sv","pt","it","nl","pl"] {
 if let c = NLContextualEmbedding(language:NLLanguage(rawValue:l)) { print(l, c.modelIdentifier.prefix(8), "dim",c.dimension,"maxSeq",c.maximumSequenceLength,"rev",c.revision,"assets",c.hasAvailableAssets, c.scripts.map{$0.rawValue}) } else { print(l,"none") } }
