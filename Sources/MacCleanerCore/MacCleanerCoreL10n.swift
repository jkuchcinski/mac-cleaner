import Foundation

/// Lokalizacja modułu Core (bundle zasobów SPM).
public enum MacCleanerCoreL10n: Sendable {
    private static let bundle = Bundle(for: BundleLocator.self)

    public static func message(_ key: String, _ args: CVarArg...) -> String {
        let template = String(localized: String.LocalizationValue(key), bundle: bundle)
        guard !args.isEmpty else { return template }
        return String(format: template, locale: Locale.current, arguments: args)
    }
}

private final class BundleLocator: NSObject {}
