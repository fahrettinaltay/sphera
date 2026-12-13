import Foundation

/// Central brand and support metadata for Sphera.
/// Update `buyMeACoffeeHandle` if you register a different Buy Me a Coffee username.
public enum AppMetadata {
    public static let appName = "Sphera"
    public static let authorName = "Fahrettin Altay"
    public static let githubHandle = "fahrettinaltay"
    public static let buyMeACoffeeHandle = "fahrettinaltay"

    public static let brandTitle = "\(appName) · by \(authorName)"
    public static let githubRepoURL = URL(string: "https://github.com/\(githubHandle)/sphera")!
    public static let buyMeACoffeeURL = URL(string: "https://buymeacoffee.com/\(buyMeACoffeeHandle)")!
}
