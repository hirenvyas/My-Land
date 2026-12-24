import AppKit
import SwiftUI

@main
struct MyLandApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            IslandMenu(model: delegate.model)
        } label: {
            // A template image: macOS draws it black or white to suit the menu bar.
            Image("MenuBarIcon")
                .accessibilityLabel("My Land")
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = IslandModel()
    private var windowController: IslandWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.start()
        windowController = IslandWindowController(model: model)
    }
}

private struct IslandMenu: View {
    let model: IslandModel

    var body: some View {
        Menu("Start Timer") {
            ForEach(TimerRow.presets, id: \.self) { minutes in
                Button("\(minutes) min") { model.timer.start(minutes: minutes) }
            }
        }
        Button("Start Focus Session") { model.timer.startFocus() }
        if model.timer.countdown != nil {
            Button("Cancel Timer") { model.timer.cancel() }
        }
        Divider()
        Button("Preview Charging Alert") {
            model.show(.charging(percent: model.battery.status?.percent ?? 80))
        }
        Button("Preview Headphones Alert") {
            model.show(.headphones(name: "AirPods Pro", isConnected: true))
        }
        Divider()
        Button("Quit My Land") { NSApplication.shared.terminate(nil) }
    }
}
