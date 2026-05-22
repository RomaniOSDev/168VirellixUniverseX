import UIKit

/// Central place for externally hosted legal URLs (update before release).
enum AppLegalLink: String, CaseIterable {
    case privacyPolicy = "https://virellixuniversex.com/privacy-policy.html"
    case termsOfUse = "https://virellixuniversex.com/support.html"

    var url: URL? {
        URL(string: rawValue)
    }

    func openExternally() {
        if let url = url {
            UIApplication.shared.open(url)
        }
    }
}
