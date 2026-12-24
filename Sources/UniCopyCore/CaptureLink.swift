import Foundation

/// A web link found in a scanned code. UniCopy never opens it by itself: the menu names
/// the site first, because a code on screen can point anywhere.
public struct CaptureLink: Equatable {
    public let url: URL
    public let host: String

    public init?(codes: [String]) {
        for code in codes {
            guard let url = URL(string: code), let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
                  let host = url.host, !host.isEmpty,
                  // "https://bank.example@evil.example" is made to be misread.
                  url.user == nil, url.password == nil else { continue }
            self.url = url; self.host = host
            return
        }
        return nil
    }

    public var menuTitle: String { "Open Link: " + CaptureHistory.preview(host, limit: 60) }
}
