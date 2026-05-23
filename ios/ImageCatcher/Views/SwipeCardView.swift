import SwiftUI

struct SwipeCardView: View {
    let image: UIImage?
    let offset: CGSize
    let keepOpacity: Double
    let rejectOpacity: Double

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: .black.opacity(0.2), radius: 16, y: 8)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ProgressView()
                    .controlSize(.large)
            }

            VStack {
                HStack {
                    stamp(text: "KEEP", color: .green, opacity: keepOpacity)
                    Spacer()
                    stamp(text: "NOPE", color: .red, opacity: rejectOpacity)
                }
                .padding(20)
                Spacer()
            }
        }
        .frame(maxWidth: 400)
        .offset(offset)
        .rotationEffect(.degrees(Double(offset.width / 18)))
    }

    private func stamp(text: String, color: Color, opacity: Double) -> some View {
        Text(text)
            .font(.title2.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(color, lineWidth: 3)
            )
            .foregroundStyle(color)
            .opacity(opacity)
    }
}
