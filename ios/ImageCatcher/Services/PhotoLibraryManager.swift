import Photos
import UIKit

enum PhotoLibraryError: LocalizedError {
    case denied
    case restricted
    case albumNotFound
    case removeFailed(String)

    var errorDescription: String? {
        switch self {
        case .denied:
            return "Photo library access was denied. Enable it in Settings > Privacy > Photos."
        case .restricted:
            return "Photo library access is restricted on this device."
        case .albumNotFound:
            return "The selected album could not be found."
        case .removeFailed(let message):
            return "Could not update the album: \(message)"
        }
    }
}

@MainActor
final class PhotoLibraryManager: ObservableObject {
    @Published private(set) var authorizationStatus: PHAuthorizationStatus = .notDetermined
    @Published private(set) var albums: [AlbumInfo] = []
    @Published var errorMessage: String?

    private let imageManager = PHCachingImageManager()

    func refreshAuthorization() {
        authorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        authorizationStatus = status
        return status == .authorized || status == .limited
    }

    func loadAlbums() async {
        refreshAuthorization()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            albums = []
            return
        }

        var results: [AlbumInfo] = []
        let imagePredicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)

        let userCollections = PHAssetCollection.fetchAssetCollections(
            with: .album,
            subtype: .any,
            options: nil
        )
        userCollections.enumerateObjects { collection, _, _ in
            if let info = self.albumInfo(for: collection, predicate: imagePredicate) {
                results.append(info)
            }
        }

        let smartCollections = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .any,
            options: nil
        )
        smartCollections.enumerateObjects { collection, _, _ in
            if let info = self.albumInfo(for: collection, predicate: imagePredicate) {
                results.append(info)
            }
        }

        albums = results.sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    func assets(in album: AlbumInfo) -> [PhotoAssetItem] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)

        let fetchResult = PHAsset.fetchAssets(in: album.collection, options: options)
        var items: [PhotoAssetItem] = []
        fetchResult.enumerateObjects { asset, _, _ in
            items.append(PhotoAssetItem(asset: asset))
        }
        return items
    }

    func requestImage(
        for item: PhotoAssetItem,
        targetSize: CGSize,
        completion: @escaping (UIImage?) -> Void
    ) -> PHImageRequestID {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true

        return imageManager.requestImage(
            for: item.asset,
            targetSize: targetSize,
            contentMode: .aspectFit,
            options: options
        ) { image, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }

    func removeFromAlbum(_ items: [PhotoAssetItem], album: AlbumInfo) async throws {
        guard !items.isEmpty else { return }

        let assets = items.map(\.asset)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                guard let request = PHAssetCollectionChangeRequest(for: album.collection) else {
                    return
                }
                request.removeAssets(assets as NSArray)
            } completionHandler: { success, error in
                if let error {
                    continuation.resume(throwing: PhotoLibraryError.removeFailed(error.localizedDescription))
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: PhotoLibraryError.removeFailed("Unknown error"))
                }
            }
        }
    }

    private func albumInfo(for collection: PHAssetCollection, predicate: NSPredicate) -> AlbumInfo? {
        let options = PHFetchOptions()
        options.predicate = predicate
        let count = PHAsset.fetchAssets(in: collection, options: options).count
        guard count > 0 else { return nil }
        return AlbumInfo(collection: collection, photoCount: count)
    }
}
