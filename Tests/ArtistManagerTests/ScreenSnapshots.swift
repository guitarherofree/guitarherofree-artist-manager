#if os(macOS)
import AppKit
import SwiftUI
import XCTest
@testable import ArtistManager

/// Renders every page of the app with the sample workspace to PNG files, for design review.
/// Runs only when SNAPSHOT_DIR is set (the CI workflow sets it and publishes the images to the ci-logs branch).
@MainActor
final class ScreenSnapshots: XCTestCase {
    func testRenderEveryPage() throws {
        guard let dir = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"], !dir.isEmpty else {
            throw XCTSkip("Set SNAPSHOT_DIR to render screenshots")
        }
        let out = URL(fileURLWithPath: dir, isDirectory: true)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.accessory)

        let root = FileManager.default.temporaryDirectory.appendingPathComponent("manager-snapshots-\(UUID().uuidString)")
        let model = AppModel(persistence: Persistence(rootURL: root))
        let demo = DemoWorkspace.make()
        model.perform("Sample data", kind: .importData) { $0 = demo }
        model.showOnboarding = false
        let updates = UpdateController()

        let dark: Set<SidebarItem> = [.today, .releases, .coverage, .targets]
        var layout: [String] = ["page\tshortest whole window\tshortest page alone"]
        for item in SidebarItem.allCases {
            model.banner = nil
            model.selection = item
            try render(model: model, updates: updates, name: item.rawValue, appearance: .aqua, to: out)
            layout.append(measure(item, model: model, updates: updates))
            if dark.contains(item) {
                try render(model: model, updates: updates, name: item.rawValue + "-dark", appearance: .darkAqua, to: out)
            }
        }
        try layout.joined(separator: "\n").write(to: out.appendingPathComponent("layout.txt"), atomically: true, encoding: .utf8)
    }

    /// How short each page can get. A page that can't shrink forces the window taller than small screens allow.
    private func measure(_ item: SidebarItem, model: AppModel, updates: UpdateController) -> String {
        let whole = NSHostingController(rootView: RootView()
            .safeAreaInset(edge: .top, spacing: 0) { UpdateBanner() }
            .environmentObject(model)
            .environment(updates))
        let page = NSHostingController(rootView: RootView.page(item)
            .environmentObject(model)
            .environment(updates))
        let w = whole.sizeThatFits(in: CGSize(width: 1360, height: 200))
        let p = page.sizeThatFits(in: CGSize(width: 1120, height: 200))
        return "\(item.rawValue)\t\(Int(w.height))\t\(Int(p.height))"
    }

    private func render(model: AppModel, updates: UpdateController, name: String, appearance: NSAppearance.Name, to dir: URL) throws {
        let size = NSSize(width: 1360, height: 880)
        let view = RootView()
            .safeAreaInset(edge: .top, spacing: 0) { UpdateBanner() }
            .environmentObject(model)
            .environment(updates)
            .tint(Theme.indigo)
            .frame(width: size.width, height: size.height)
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.title = "Manager"
        window.appearance = NSAppearance(named: appearance)
        window.contentView = host
        window.setFrameOrigin(NSPoint(x: 40, y: 40))
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        host.layoutSubtreeIfNeeded()

        let target = window.contentView?.superview ?? host
        guard let rep = target.bitmapImageRepForCachingDisplay(in: target.bounds) else {
            XCTFail("Couldn't make a bitmap for \(name)")
            return
        }
        target.cacheDisplay(in: target.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            XCTFail("Couldn't encode \(name)")
            return
        }
        try png.write(to: dir.appendingPathComponent("\(name).png"))
        window.orderOut(nil)
    }
}
#endif
