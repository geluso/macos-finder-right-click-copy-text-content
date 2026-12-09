import AppKit
import FinderSync
import OSLog

@objc(CopyTextFinderExtension)
final class FinderExtension: FIFinderSync {
    private let logger = Logger(subsystem: "com.geluso.CopyTextContent", category: "Finder")

    override init() {
        super.init()
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/", isDirectory: true)]
        logger.notice("Finder extension started.")
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard menuKind == .contextualMenuForItems,
              let files = FIFinderSyncController.default().selectedItemURLs(),
              files.count == 1, let file = files.first, file.isFileURL,
              !file.hasDirectoryPath else {
            return nil
        }

        let item = NSMenuItem(
            title: "Copy Text Content",
            action: #selector(copyText(_:)),
            keyEquivalent: ""
        )
        item.target = self
        item.representedObject = file
        let menu = NSMenu()
        menu.addItem(item)
        return menu
    }

    @objc private func copyText(_ sender: NSMenuItem) {
        guard let file = sender.representedObject as? URL else { return }

        logger.notice("Selected Copy Text Content from the Finder menu.")
        DispatchQueue.main.async { [logger] in
            let request = NSPasteboard.withUniqueName()
            defer { request.releaseGlobally() }
            guard request.writeObjects([file as NSURL]), NSPerformService("Copy Text Content", request) else {
                logger.error("Couldn’t send the selected file to the Copy Text Content service.")
                return
            }
        }
    }
}
