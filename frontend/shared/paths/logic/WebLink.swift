// Which links may be opened in the browser.

import Foundation

/// Links in terminal output are untrusted: only plain web addresses may be opened.
public enum WebLink {
    public static func webURL(_ text: String) -> URL? {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty else { return nil }
        return url
    }
}
