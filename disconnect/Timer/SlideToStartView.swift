import SwiftUI

// MARK: - Slide to Start Component
struct SlideToStartView: View {
    @State private var dragOffset: CGFloat = 0
    let onThresholdReached: () -> Void
    
    private let thumbSize: CGFloat = 60
    private let trackPadding: CGFloat = 8

    var body: some View {
        GeometryReader { geometry in
            let maxDrag = geometry.size.width - thumbSize - trackPadding * 2
            
            ZStack(alignment: .leading) {
                // Slider Track
                Capsule().fill(Color.gray.opacity(0.3))
                
                // Revealed Gradient
                Capsule()
                    .fill(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing))
                    .frame(width: dragOffset + thumbSize / 2)
                
                // Slider Text
                Text("Slide to (DIS)CONNECT")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .foregroundColor(dragOffset > 20 ? .white.opacity(0.5) : .white)
                    .opacity(1 - Double(dragOffset / maxDrag * 2))

                // Draggable Thumb
                ZStack {
                    Circle().fill(.white)
                    Image(systemName: "chevron.right")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.black)
                }
                .frame(width: thumbSize, height: thumbSize)
                .offset(x: dragOffset)
                .padding(trackPadding)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let translationX = value.translation.width
                            dragOffset = max(0, min(translationX, maxDrag))
                        }
                        .onEnded { value in
                            if dragOffset > maxDrag * 0.8 {
                                onThresholdReached()
                            }
                            withAnimation(.spring()) {
                                dragOffset = 0
                            }
                        }
                )
            }
            .frame(height: thumbSize + trackPadding * 2)
        }
        .frame(height: thumbSize + trackPadding * 2)
    }
}

#Preview {
    // `onThresholdReached` には空のクロージャ {} を渡します。
    SlideToStartView(onThresholdReached: {})
        .padding() // プレビューで見やすくするためにパディングを追加
        .background(Color.black) // コンポーネントが白ベースなので、見やすくするために背景色を設定
}
