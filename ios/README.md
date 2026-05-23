# Image Catcher — iOS App

Native **SwiftUI** app for sorting photos in an entire Apple Photos album. Swipe right to keep, left to reject, then review rejected photos and remove them from the album when you approve.

## Requirements

- Mac with **Xcode 15+**
- iPhone or simulator running **iOS 17+**
- Apple Developer account (for installing on a physical device)

## Open and run

1. Open `ios/ImageCatcher.xcodeproj` in Xcode.
2. Select the **ImageCatcher** scheme and your iPhone or a simulator.
3. Set your **Team** under Signing & Capabilities (target → ImageCatcher).
4. Press **Run** (⌘R).
5. On first launch, allow **Full Access** or **Limited Access** to Photos when prompted.

## How to use

1. **Pick an album** from the list (user-created albums and smart albums like Recents).
2. **Swipe through every photo** in that album:
   - Swipe **right** (or tap **Keep**) → keep in the album
   - Swipe **left** (or tap **Reject**) → mark for removal
3. When finished, open **Review Rejected** (automatic if any photos were rejected).
4. Check the grid of rejected photos.
5. Tap **Approve & Remove from Album** to remove them from that album, or **Cancel** to leave the album unchanged.

## Important notes

- **Album-only removal:** Approving removes photos from the **selected album**. They may still exist in your library or other albums unless you delete them separately in Photos.
- **Smart albums:** Some system smart albums (e.g. Recents) may not allow removal the same way as user-created albums. Prefer sorting a custom album you created in Photos.
- **Original list preserved:** During a session, the full photo list is kept in memory; only the album is changed after you approve.

## Project layout

```
ios/
├── ImageCatcher.xcodeproj
└── ImageCatcher/
    ├── ImageCatcherApp.swift
    ├── ContentView.swift
    ├── Models/PhotoAssetItem.swift
    ├── Services/PhotoLibraryManager.swift
    ├── Views/
    │   ├── AlbumPickerView.swift
    │   ├── SwipeSessionView.swift
    │   ├── SwipeCardView.swift
    │   └── RejectedReviewView.swift
    ├── Assets.xcassets
    └── Info.plist
```

## App icon

Add a 1024×1024 PNG in `Assets.xcassets/AppIcon.appiconset` before submitting to the App Store.

## Web version

The original browser-based app remains in the repo root (`index.html`, `app.js`) for desktop use.
