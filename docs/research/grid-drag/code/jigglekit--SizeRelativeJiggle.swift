// https://github.com/visfitness/JiggleKit/blob/e1a83c8f20defe225d789fcc902666ac1470cbd0/Sources/JiggleKit/SizeRelativeJiggle.swift  (licence MIT, fetched 2026-11-29)
import SwiftUI

@available(iOS 17.0, macOS 14.0, *)
struct SizeRelativeJiggleModifier: ViewModifier {
  let jiggling: Bool
  let rotationTravel: CGFloat
  let offset: CGFloat
  
  @State var size: CGSize = .zero
  
  func body(content: Content) -> some View {
    content
      .overlay {
        GeometryReader { geometry in
          Color.clear.onAppear {
            self.size = geometry.size
          }
        }
      }
      .modifier(JiggleModifier(jiggle: jiggling, size: size, rotationTravel: rotationTravel, offset: offset))
  }
}
