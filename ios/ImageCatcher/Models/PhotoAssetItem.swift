import Photos

struct PhotoAssetItem: Identifiable, Hashable {
    let id: String
    let asset: PHAsset

    init(asset: PHAsset) {
        self.id = asset.localIdentifier
        self.asset = asset
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: PhotoAssetItem, rhs: PhotoAssetItem) -> Bool {
        lhs.id == rhs.id
    }
}

struct AlbumInfo: Identifiable, Hashable {
    let id: String
    let title: String
    let collection: PHAssetCollection
    let photoCount: Int

    init(collection: PHAssetCollection, photoCount: Int) {
        self.id = collection.localIdentifier
        self.title = collection.localizedTitle ?? "Untitled Album"
        self.collection = collection
        self.photoCount = photoCount
    }
}

struct SortingSession {
    let album: AlbumInfo
    let items: [PhotoAssetItem]
    var kept: [PhotoAssetItem] = []
    var rejected: [PhotoAssetItem] = []
    var currentIndex: Int = 0

    var isComplete: Bool {
        currentIndex >= items.count
    }

    var currentItem: PhotoAssetItem? {
        guard currentIndex < items.count else { return nil }
        return items[currentIndex]
    }

    var progressText: String {
        guard !items.isEmpty else { return "No images" }
        return "Image \(min(currentIndex + 1, items.count)) of \(items.count)"
    }

    mutating func keepCurrent() {
        guard let item = currentItem else { return }
        kept.append(item)
        currentIndex += 1
    }

    mutating func rejectCurrent() {
        guard let item = currentItem else { return }
        rejected.append(item)
        currentIndex += 1
    }
}
