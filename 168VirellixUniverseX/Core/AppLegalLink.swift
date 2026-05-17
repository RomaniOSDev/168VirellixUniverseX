import UIKit

/// Central place for externally hosted legal URLs (update before release).
enum AppLegalLink: String, CaseIterable {
    case privacyPolicy = "https://virellix168universex.site/privacy/170"
    case termsOfUse = "https://virellix168universex.site/terms/170"

    var url: URL? {
        URL(string: rawValue)
    }

    func openExternally() {
        if let url = url {
            UIApplication.shared.open(url)
        }
    }
}
