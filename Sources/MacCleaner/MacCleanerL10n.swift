import Foundation

/// Teksty interfejsu w bundle modułu MacCleaner (SwiftUI).
enum MacCleanerL10n {
    private static let bundle = Bundle.module

    static func ui(_ key: String, _ args: CVarArg...) -> String {
        let template = String(localized: String.LocalizationValue(key), bundle: bundle)
        guard !args.isEmpty else { return template }
        return String(format: template, locale: Locale.current, arguments: args)
    }
}
