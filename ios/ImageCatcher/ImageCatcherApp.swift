import SwiftUI

@main
struct ImageCatcherApp: App {
    @StateObject private var photoLibrary = PhotoLibraryManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(photoLibrary)
        }
    }
}
