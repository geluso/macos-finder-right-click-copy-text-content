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
              let file = selectedFile() else {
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

    private func selectedFile() -> URL? {
        guard let files = FIFinderSyncController.default().selectedItemURLs(),
              files.count == 1, let file = files.first,
              file.isFileURL, !file.hasDirectoryPath else {
            return nil
        }
        return file
    }

    @objc private func copyText(_ sender: NSMenuItem) {
        logger.notice("Selected Copy Text Content from the Finder menu.")
        guard let file = selectedFile() ?? sender.representedObject as? URL else {
            logger.error("Couldn’t get the selected file from Finder.")
            NSSound.beep()
            return
        }

        DispatchQueue.main.async { [logger] in
            let request = NSPasteboard.withUniqueName()
            defer { request.releaseGlobally() }
            guard request.writeObjects([file as NSURL]) else {
                logger.error("Couldn’t write the selected file URL to the Services pasteboard.")
                NSSound.beep()
                return
            }
            guard NSPerformService("Copy Text Content", request) else {
                logger.error("Couldn’t send the selected file to the Copy Text Content service.")
                NSSound.beep()
                return
            }
            logger.notice("Sent the selected file to the Copy Text Content service.")
        }
    }
}
