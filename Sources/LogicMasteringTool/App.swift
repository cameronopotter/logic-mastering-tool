import SwiftUI
import AppKit
import LogicMasteringCore

@main
struct LogicMasteringToolApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
    }
}

// MARK: - Extensions
extension VocalPreset: Identifiable {}