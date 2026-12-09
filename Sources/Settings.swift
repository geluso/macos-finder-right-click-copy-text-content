import SwiftUI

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

struct SettingsView: View {
    let appName: String
    let appIcon: NSImage

    @AppStorage(CopyConfirmationLimit.preferenceKey)
    private var limit = CopyConfirmationLimit.defaultValue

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

            Form {
                Picker("Ask before copying files larger than", selection: $limit) {
                    ForEach(CopyConfirmationLimit.allCases, id: \.self) { limit in
                        Text(limit.label).tag(limit)
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}
