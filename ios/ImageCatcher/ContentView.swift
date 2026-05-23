import SwiftUI

private enum Route: Hashable {
    case sorting
    case review
}

struct ContentView: View {
    @EnvironmentObject private var photoLibrary: PhotoLibraryManager
    @State private var session: SortingSession?
    @State private var path = NavigationPath()
    @State private var completionMessage: String?
    @State private var showCompletionAlert = false

    var body: some View {
        NavigationStack(path: $path) {
            AlbumPickerView { newSession in
                session = newSession
                path.append(Route.sorting)
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .sorting:
                    if let sessionBinding {
                        SwipeSessionView(session: sessionBinding) {
                            if session.rejected.isEmpty {
                                completionMessage = "All photos kept. No changes were made to the album."
                                showCompletionAlert = true
                            } else {
                                path.append(Route.review)
                            }
                        }
                    } else {
                        Text("No album selected")
                    }
                case .review:
                    if let session {
                        RejectedReviewView(
                            session: session,
                            onApprove: { approved in
                                if approved {
                                    await applyApprovedChanges()
                                } else {
                                    resetToHome()
                                }
                            },
                            onBack: {
                                if path.count > 0 {
                                    path.removeLast()
                                }
                            }
                        )
                    }
                }
            }
        }
        .alert("Album Updated", isPresented: $showCompletionAlert) {
            Button("OK", role: .cancel) {
                resetToHome()
            }
        } message: {
            Text(completionMessage ?? "")
        }
    }

    private var sessionBinding: Binding<SortingSession>? {
        guard let session else { return nil }
        return Binding(
            get: { session },
            set: { self.session = $0 }
        )
    }

    private func applyApprovedChanges() async {
        guard let session, !session.rejected.isEmpty else {
            resetToHome()
            return
        }

        do {
            try await photoLibrary.removeFromAlbum(session.rejected, album: session.album)
            let count = session.rejected.count
            completionMessage =
                "\(count) photo\(count == 1 ? "" : "s") removed from \"\(session.album.title)\"."
            showCompletionAlert = true
            await photoLibrary.loadAlbums()
        } catch {
            completionMessage = error.localizedDescription
            showCompletionAlert = true
        }
    }

    private func resetToHome() {
        session = nil
        path = NavigationPath()
    }
}
