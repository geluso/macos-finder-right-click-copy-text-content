import OSLog
import ServiceManagement
import SwiftUI

final class SettingsWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) {
        performClose(sender)
    }
}

enum CopyConfirmationLimit: Int, CaseIterable {
    case ten = 10
    case hundred = 100
    case gigabyte = 1_000
    case never = -1

    static let preferenceKey = "confirmationLimitMB"
    static let defaultValue = Self.ten

    static var current: Self {
        Self(rawValue: UserDefaults.standard.integer(forKey: preferenceKey)) ?? defaultValue
    }

    var bytes: Int? {
        self == .never ? nil : rawValue * 1_000_000
    }

    var label: String {
        switch self {
        case .ten, .hundred: "\(rawValue) MB"
        case .gigabyte: "1 GB"
        case .never: "Never"
        }
    }
}

enum CopySoundPreference {
    static let key = "meowAfterCopying"
    static let defaultValue = true

    static var isEnabled: Bool {
        let defaults = UserDefaults.standard
        return defaults.object(forKey: key) == nil ? defaultValue : defaults.bool(forKey: key)
    }
}

enum MeowSound: String, CaseIterable {
    case tinySqueak = "Tiny Squeak"
    case kittenPeep = "Kitten Peep"
    case brightMeow = "Bright Meow"
    case littleChirp = "Little Chirp"
    case quickMew = "Quick Mew"
    case softSwoop = "Soft Swoop"
    case highHello = "High Hello"
    case punchyMeow = "Punchy Meow"
    case purringMew = "Purring Mew"

    static let preferenceKey = "selectedMeow"
    static let defaultValue = Self.punchyMeow

    static var current: Self {
        UserDefaults.standard.string(forKey: preferenceKey).flatMap(Self.init(rawValue:)) ?? defaultValue
    }

    func audioURL(in bundle: Bundle) -> URL? {
        bundle.url(forResource: rawValue, withExtension: "wav", subdirectory: "Meows")
    }
}

struct SettingsView: View {
    let appName: String
    let appIcon: NSImage
    let playMeow: (MeowSound) -> Void

    @AppStorage(CopyConfirmationLimit.preferenceKey)
    private var limit = CopyConfirmationLimit.defaultValue
    @AppStorage(CopySoundPreference.key)
    private var meowAfterCopying = CopySoundPreference.defaultValue
    @AppStorage(MeowSound.preferenceKey)
    private var selectedMeow = MeowSound.defaultValue

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(nsImage: appIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text(appName)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
            }

            LaunchAtLoginSetting()

            Toggle(isOn: Binding(
                get: { meowAfterCopying },
                set: { enabled in
                    guard enabled != meowAfterCopying else { return }
                    meowAfterCopying = enabled
                    if enabled { playMeow(selectedMeow) }
                }
            )) {
                Text("Meow after copying")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)

            HStack {
                Text("Meow sound")
                    .accessibilityHidden(true)
                Spacer(minLength: 8)
                Menu {
                    ForEach(MeowSound.allCases, id: \.self) { meow in
                        Button {
                            selectedMeow = meow
                            playMeow(meow)
                        } label: {
                            if meow == selectedMeow {
                                Label(meow.rawValue, systemImage: "checkmark")
                            } else {
                                Text(meow.rawValue)
                            }
                        }
                    }
                } label: {
                    Text(selectedMeow.rawValue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .menuStyle(.borderedButton)
                .frame(width: 154, alignment: .trailing)
                .accessibilityLabel("Meow sound")
                .accessibilityValue(selectedMeow.rawValue)
            }

            HStack {
                Text("Ask before copying files larger than")
                    .accessibilityHidden(true)
                Spacer(minLength: 8)
                Picker("Ask before copying files larger than", selection: $limit) {
                    ForEach(CopyConfirmationLimit.allCases, id: \.self) { limit in
                        Text(limit.label).tag(limit)
                    }
                }
                .labelsHidden()
                .frame(width: 94)
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}

private struct LaunchAtLoginSetting: View {
    private let service = SMAppService.mainApp
    private let logger = Logger(subsystem: "com.geluso.CopyTextContent", category: "Lifecycle")
    @State private var status = SMAppService.mainApp.status
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(
                get: { status == .enabled || status == .requiresApproval },
                set: setEnabled
            )) {
                Text("Launch at Login")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)

            if status == .requiresApproval {
                Text("Allow Copy Text Content in Login Items to finish enabling it.")
                    .font(.callout)
                Button("Open Login Items…") {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            status = service.status
        }
    }

    private func setEnabled(_ enabled: Bool) {
        errorMessage = nil
        defer { status = service.status }

        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            if !enabled || service.status != .requiresApproval {
                errorMessage = error.localizedDescription
            }
            let failure = error as NSError
            logger.error("Couldn’t change Launch at Login (\(failure.domain, privacy: .public), code \(failure.code, privacy: .public)).")
        }
    }
}
