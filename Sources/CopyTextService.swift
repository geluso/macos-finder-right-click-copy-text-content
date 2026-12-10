import AppKit
import OSLog

final class CopyTextService: NSObject {
    private let logger = Logger(subsystem: "com.geluso.CopyTextContent", category: "Service")
    private var isCopyInProgress = false
    private var meowSound: NSSound?

    @objc(copyTextContent:userData:error:)
    func copyTextContent(
        _ input: NSPasteboard,
        userData: String?,
        error _: AutoreleasingUnsafeMutablePointer<NSString?>?
    ) {
        let files = input.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL] ?? []
        logger.notice("Received a Copy Text Content request with \(files.count, privacy: .public) file URL(s).")

        // Finish the Services handoff before showing a dialog or reading the file.
        DispatchQueue.main.async { [self] in
            copyText(from: files)
        }
    }

    private func copyText(from files: [URL]) {
        guard !isCopyInProgress else {
            logger.error("Copy request skipped because another copy is in progress.")
            NSSound.beep()
            return
        }
        isCopyInProgress = true
        defer { isCopyInProgress = false }

        do {
            guard files.count == 1, let file = files.first, file.isFileURL else {
                throw CopyError.selectOneFile
            }
            let limit = CopyConfirmationLimit.current
            logger.notice("Reading the selected file with the confirmation setting \(limit.label, privacy: .public).")
            let text = try Self.readText(from: file, limit: limit) { size in
                self.confirmCopy(of: file, size: size, limit: limit)
            }
            guard let text else {
                logger.notice("Copy canceled at the file size confirmation.")
                return
            }
            logger.notice("Writing \(text.utf8.count, privacy: .public) UTF-8 bytes to the clipboard.")
            let clipboard = NSPasteboard.general
            clipboard.clearContents()
            guard clipboard.setString(text, forType: .string) else {
                throw CopyError.clipboardUnavailable
            }
            logger.notice("Copied text to the clipboard.")
            if CopySoundPreference.isEnabled {
                playMeow(MeowSound.current)
            }
        } catch {
            if let copyError = error as? CopyError {
                logger.error("Copy failed. \(copyError.localizedDescription, privacy: .public)")
            } else {
                let failure = error as NSError
                logger.error("Copy failed (\(failure.domain, privacy: .public), code \(failure.code, privacy: .public)).")
            }
            NSSound.beep()
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Couldn’t copy text"
            alert.informativeText = error.localizedDescription
            alert.addButton(withTitle: "OK")
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    func playMeow(_ meow: MeowSound) {
        guard let url = meow.audioURL(in: .main),
              let sound = NSSound(contentsOf: url, byReference: false) else {
            logger.error("Couldn’t load the copy sound \(meow.rawValue, privacy: .public).")
            return
        }
        meowSound?.stop()
        meowSound = sound
        if sound.play() {
            logger.notice("Started playing the copy sound \(meow.rawValue, privacy: .public).")
        } else {
            logger.error("Couldn’t play the copy sound \(meow.rawValue, privacy: .public).")
        }
    }

    private func confirmCopy(of file: URL, size: UInt64, limit: CopyConfirmationLimit) -> Bool {
        logger.notice("Showing the file-size confirmation for \(size, privacy: .public) bytes.")
        let displaySize = ByteCountFormatter.string(fromByteCount: Int64(clamping: size), countStyle: .file)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Copy this large file?"
        alert.informativeText = "“\(file.lastPathComponent)” is \(displaySize) (\(size.formatted()) bytes) and exceeds your \(limit.label) limit. Copy its text to the clipboard?"
        alert.addButton(withTitle: "Copy Text").keyEquivalent = "\r"
        alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }

    static func readText(
        from file: URL,
        limit: CopyConfirmationLimit,
        confirmLargeFile: (UInt64) -> Bool
    ) throws -> String? {
        let resolvedFile = file.resolvingSymlinksInPath()
        let values = try resolvedFile.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else {
            throw CopyError.selectOneFile
        }

        let reader = try FileHandle(forReadingFrom: resolvedFile)
        defer { try? reader.close() }

        guard let data = try readBytes(using: reader, limit: limit.bytes, confirmLargeFile: confirmLargeFile) else {
            return nil
        }
        let encoding: String.Encoding
        if data.starts(with: [0x00, 0x00, 0xFE, 0xFF]) ||
            data.starts(with: [0xFF, 0xFE, 0x00, 0x00]) {
            encoding = .utf32
        } else if data.starts(with: [0xFE, 0xFF]) || data.starts(with: [0xFF, 0xFE]) {
            encoding = .utf16
        } else {
            encoding = .utf8
        }

        guard let decoded = String(data: data, encoding: encoding),
              !decoded.unicodeScalars.contains(where: { $0.value == 0 }) else {
            throw CopyError.unsupportedText
        }
        return decoded
    }

    private static func readBytes(
        using reader: FileHandle,
        limit: Int?,
        confirmLargeFile: (UInt64) -> Bool
    ) throws -> Data? {
        guard let limit else {
            return try reader.readToEnd() ?? Data()
        }

        let fileSize = try reader.seekToEnd()
        try reader.seek(toOffset: 0)
        if fileSize > limit {
            guard confirmLargeFile(fileSize) else { return nil }
            return try reader.readToEnd() ?? Data()
        }

        // Read in chunks so a large limit doesn't allocate a large buffer for small files.
        var data = Data()
        while data.count <= limit {
            let count = min(1_048_576, limit + 1 - data.count)
            guard let chunk = try reader.read(upToCount: count), !chunk.isEmpty else {
                return data
            }
            data.append(chunk)
        }

        // The file grew past the limit after the initial size check.
        let currentSize = try reader.seekToEnd()
        guard confirmLargeFile(max(currentSize, UInt64(data.count))) else { return nil }
        try reader.seek(toOffset: 0)
        return try reader.readToEnd() ?? Data()
    }
}

private enum CopyError: LocalizedError {
    case selectOneFile
    case unsupportedText
    case clipboardUnavailable

    var errorDescription: String? {
        switch self {
        case .selectOneFile:
            return "Select one regular file in Finder."
        case .unsupportedText:
            return "Couldn’t read the selected file as Unicode plain text."
        case .clipboardUnavailable:
            return "Couldn’t write to the clipboard."
        }
    }
}
