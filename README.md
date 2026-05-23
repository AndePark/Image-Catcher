# Image Catcher

A Tinder-style app for sorting photos. Swipe right to keep, left to reject, then clean up what you rejected.

This repo includes:

| Platform | Location | Best for |
|----------|----------|----------|
| **iOS app** (recommended) | [`ios/`](ios/) | Full photo albums in Apple Photos, review rejected shots, remove from album on approve |
| **Web app** | `index.html`, `app.js` | Desktop (Chrome/Edge) with files on disk |

## iOS app

Native SwiftUI app — pick an album, swipe through all photos, review rejected images, then approve to remove them from that album.

**Build on a Mac:** open [`ios/ImageCatcher.xcodeproj`](ios/ImageCatcher.xcodeproj) in Xcode 15+, set your signing team, run on iPhone or simulator (iOS 17+).

See **[ios/README.md](ios/README.md)** for full setup and usage.

---

## Web app

Built with **HTML, CSS, and vanilla JavaScript** — no build step, no frameworks, no dependencies.

## Quick start

1. Serve the folder locally (required for deleting files from disk):

   ```bash
   npx serve .
   ```

   Then open the URL shown (e.g. `http://localhost:3000`). Opening `index.html` directly from File Explorer may block file deletion.

2. Open the site in **Chrome** or **Edge**.
3. Click **Choose images from your computer** and select files (allow write access when prompted).
4. Swipe, drag, or use the keyboard on each card:
   - **Right** / **→** → Keep
   - **Left** / **←** → Reject (deletes the file from disk when using the main picker)
5. Continue until you see **No more images**. Rejected files are removed from the folder you picked them from.

No install required beyond a local static server for disk deletion. Everything runs in the browser.

**Deleting rejected files:** Browsers cannot delete files chosen through a normal file input. Use the main upload button, which uses the [File System Access API](https://developer.mozilla.org/en-US/docs/Web/API/File_System_Access_API) with read/write permission. Rejected images are then removed from the folder where you picked them (e.g. File Explorer). The fallback upload under “Preview only” does not delete files.

## Features

- Multi-image upload from your computer
- One image shown at a time on a centered card (max 400px wide, rounded corners, shadow)
- Swipe gestures via mouse drag and touch
- Keyboard: **→** keep, **←** reject
- Rejected images deleted from disk when opened via the main file picker (Chrome / Edge)
- ~100px swipe threshold before a decision registers
- Progress label: `Image X of Y`
- Separate **kept** and **rejected** lists (original upload list is unchanged)
- Fly-off animations and smooth transitions between images
- Responsive layout for mobile and desktop

## Controls

| Action | How |
|--------|-----|
| Keep | Swipe/drag right, or **→** |
| Reject | Swipe/drag left, or **←** (deletes file if using main picker) |
| Cancel swipe | Release before the threshold — card snaps back |
| Debug navigation | **Prev** / **Next** at the bottom (browse without deciding) |

## Project structure

```
.
├── ios/                    # Native iOS app (SwiftUI)
│   ├── ImageCatcher.xcodeproj
│   └── ImageCatcher/
├── index.html              # Web markup and styles
├── app.js                  # Web app logic
├── prompt.txt
└── README.md
```

## How it works

- Uploaded files are stored in an `images` array as `{ file, url }` objects (`url` from `URL.createObjectURL`).
- `currentIndex` tracks which image is on screen.
- On keep or reject, a reference to that entry is pushed to `keptImages` or `rejectedImages`, then `currentIndex` advances.
- The source `images` array is never modified or shortened — only the index moves forward during normal use.

## Browser support

Uses standard file input, CSS transforms, and pointer/touch events. Works in current versions of major desktop and mobile browsers.

## License

Use and modify freely for personal or learning projects.
