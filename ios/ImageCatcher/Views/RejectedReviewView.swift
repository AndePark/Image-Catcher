import SwiftUI

struct RejectedReviewView: View {
    let session: SortingSession
    let onApprove: (Bool) async -> Void
    let onBack: () -> Void

    @State private var isApplying = false
    @State private var showConfirm = false

    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 8),
    ]

    var body: some View {
        Group {
            if session.rejected.isEmpty {
                ContentUnavailableView {
                    Label("Nothing Rejected", systemImage: "hand.thumbsup")
                } description: {
                    Text("You kept every photo in this album.")
                } actions: {
                    Button("Done") {
                        Task { await onApprove(false) }
                    }
                }
            } else {
                reviewContent
            }
        }
        .navigationTitle("Rejected Photos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back") { onBack() }
                    .disabled(isApplying)
            }
        }
        .confirmationDialog(
            "Remove \(session.rejected.count) photo\(session.rejected.count == 1 ? "" : "s") from \"\(session.album.title)\"?",
            isPresented: $showConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove from Album", role: .destructive) {
                applyChanges()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Photos will be removed from this album only. They may still appear in other albums or your library.")
        }
    }

    private var reviewContent: some View {
        VStack(spacing: 0) {
            Text("\(session.rejected.count) rejected · \(session.kept.count) kept")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding()

            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(session.rejected) { item in
                        RejectedThumbnailView(item: item)
                    }
                }
                .padding(.horizontal)
            }

            VStack(spacing: 12) {
                Button {
                    showConfirm = true
                } label: {
                    if isApplying {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Approve & Remove from Album")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(isApplying)

                Button("Cancel — Keep Album Unchanged") {
                    Task { await onApprove(false) }
                }
                .disabled(isApplying)
            }
            .padding()
            .background(.bar)
        }
    }

    private func applyChanges() {
        isApplying = true
        Task {
            await onApprove(true)
            isApplying = false
        }
    }
}

private struct RejectedThumbnailView: View {
    @EnvironmentObject private var photoLibrary: PhotoLibraryManager
    let item: PhotoAssetItem

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.secondarySystemBackground))

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ProgressView()
            }
        }
        .frame(height: 110)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .task {
            let size = CGSize(width: 220, height: 220)
            _ = photoLibrary.requestImage(for: item, targetSize: size) { loaded in
                image = loaded
            }
        }
    }
}
