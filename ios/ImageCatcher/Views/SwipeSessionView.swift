import Photos
import SwiftUI

struct SwipeSessionView: View {
    @EnvironmentObject private var photoLibrary: PhotoLibraryManager
    @Binding var session: SortingSession
    let onFinished: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var currentImage: UIImage?
    @State private var isAnimatingOut = false
    @State private var imageRequestID: PHImageRequestID?

    private let swipeThreshold: CGFloat = 100

    var body: some View {
        VStack(spacing: 16) {
            if session.isComplete {
                doneView(session: session)
            } else {
                sortingView(session: session)
            }
        }
        .padding()
        .navigationTitle(session.album.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: session.currentIndex) { _, _ in
            loadCurrentImage()
        }
        .onAppear {
            loadCurrentImage()
        }
        .onDisappear {
            cancelImageRequest()
        }
    }

    @ViewBuilder
    private func sortingView(session: SortingSession) -> some View {
        Text(session.progressText)
            .font(.subheadline)
            .foregroundStyle(.secondary)

        Text("Swipe right to keep · left to reject")
            .font(.caption)
            .foregroundStyle(.tertiary)

        SwipeCardView(
            image: currentImage,
            offset: dragOffset,
            keepOpacity: stampOpacity(for: dragOffset.width, positive: true),
            rejectOpacity: stampOpacity(for: dragOffset.width, positive: false)
        )
        .frame(maxHeight: min(UIScreen.main.bounds.height * 0.62, 520))
        .gesture(dragGesture)
        .allowsHitTesting(!isAnimatingOut)

        HStack(spacing: 32) {
            decisionButton(title: "Reject", color: .red, systemImage: "xmark") {
                performDecision(keep: false)
            }
            decisionButton(title: "Keep", color: .green, systemImage: "checkmark") {
                performDecision(keep: true)
            }
        }
        .padding(.top, 8)

        summaryRow(session: session)
    }

    private func doneView(session: SortingSession) -> some View {
        ContentUnavailableView {
            Label("All Done", systemImage: "checkmark.circle")
        } description: {
            Text("Kept \(session.kept.count) · Rejected \(session.rejected.count)")
        } actions: {
            Button(session.rejected.isEmpty ? "Finish" : "Review Rejected") {
                onFinished()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard !isAnimatingOut else { return }
                dragOffset = value.translation
            }
            .onEnded { value in
                guard !isAnimatingOut else { return }
                if value.translation.width >= swipeThreshold {
                    performDecision(keep: true)
                } else if value.translation.width <= -swipeThreshold {
                    performDecision(keep: false)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    private func decisionButton(
        title: String,
        color: Color,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(width: 120, height: 44)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .disabled(isAnimatingOut)
    }

    private func summaryRow(session: SortingSession) -> some View {
        Text("Kept: \(session.kept.count) · Rejected: \(session.rejected.count)")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    private func stampOpacity(for width: CGFloat, positive: Bool) -> Double {
        let value = positive ? width : -width
        guard value > 0 else { return 0 }
        return min(Double(value / swipeThreshold), 1)
    }

    private func performDecision(keep: Bool) {
        guard !isAnimatingOut else { return }
        isAnimatingOut = true

        let exitX: CGFloat = keep ? 500 : -500
        withAnimation(.easeOut(duration: 0.3)) {
            dragOffset = CGSize(width: exitX, height: dragOffset.height)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            var updated = session
            if keep {
                updated.keepCurrent()
            } else {
                updated.rejectCurrent()
            }
            session = updated
            dragOffset = .zero
            isAnimatingOut = false

            if updated.isComplete {
                onFinished()
            }
        }
    }

    private func loadCurrentImage() {
        cancelImageRequest()
        currentImage = nil
        guard let item = session.currentItem else { return }

        let scale = UIScreen.main.scale
        let width = min(UIScreen.main.bounds.width - 48, 400) * scale
        let size = CGSize(width: width, height: width)

        imageRequestID = photoLibrary.requestImage(for: item, targetSize: size) { image in
            currentImage = image
        }
    }

    private func cancelImageRequest() {
        if let imageRequestID {
            PHImageManager.default().cancelImageRequest(imageRequestID)
            self.imageRequestID = nil
        }
    }
}
