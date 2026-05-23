import SwiftUI

struct AlbumPickerView: View {
    @EnvironmentObject private var photoLibrary: PhotoLibraryManager
    let onSelectAlbum: (SortingSession) -> Void

    @State private var isLoading = false

    var body: some View {
        Group {
            switch photoLibrary.authorizationStatus {
            case .authorized, .limited:
                albumList
            case .notDetermined:
                permissionPrompt
            case .denied, .restricted:
                permissionDenied
            @unknown default:
                permissionDenied
            }
        }
        .navigationTitle("Image Catcher")
        .task {
            await ensureAccessAndLoad()
        }
        .refreshable {
            await photoLibrary.loadAlbums()
        }
    }

    private var permissionPrompt: some View {
        ContentUnavailableView {
            Label("Photos Access", systemImage: "photo.on.rectangle.angled")
        } description: {
            Text("Allow access to your photo library so you can sort entire albums.")
        } actions: {
            Button("Continue") {
                Task { await ensureAccessAndLoad() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var permissionDenied: some View {
        ContentUnavailableView {
            Label("Photos Access Required", systemImage: "lock.fill")
        } description: {
            Text(PhotoLibraryError.denied.errorDescription ?? "Access denied.")
        } actions: {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
    }

    private var albumList: some View {
        List {
            Section {
                Text("Pick an album to review every photo. Swipe right to keep, left to reject. Rejected photos can be removed from the album when you approve.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if isLoading && photoLibrary.albums.isEmpty {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            } else if photoLibrary.albums.isEmpty {
                Section {
                    Text("No albums with photos were found.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("Your Albums") {
                    ForEach(photoLibrary.albums) { album in
                        Button {
                            startSession(with: album)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(album.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text("\(album.photoCount) photos")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
        }
        .overlay {
            if let error = photoLibrary.errorMessage {
                Text(error)
                    .font(.footnote)
                    .padding(8)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding()
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }

    private func ensureAccessAndLoad() async {
        isLoading = true
        let granted = await photoLibrary.requestAccess()
        if granted {
            await photoLibrary.loadAlbums()
        }
        isLoading = false
    }

    private func startSession(with album: AlbumInfo) {
        let items = photoLibrary.assets(in: album)
        guard !items.isEmpty else { return }
        onSelectAlbum(SortingSession(album: album, items: items))
    }
}
