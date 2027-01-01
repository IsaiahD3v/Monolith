import Foundation

/// What Monolith can do about a program that a language needs and that isn't there.
public enum InstallWay: Equatable, Sendable {
    /// `lang.install` gets it with Homebrew. It stays off the user's PATH.
    case homebrew(String)
    /// Apple's own window for its command line tools.
    case appleTools
    /// Only a web page says how.
    case website(URL)

    /// `text` is the `install` of `lang.detect`.
    public init?(_ text: String) {
        if text.hasPrefix("brew install ") {
            self = .homebrew(text)
        } else if text.hasPrefix("xcode-select ") {
            self = .appleTools
        } else if text.hasPrefix("see "), let url = WebLink.webURL(String(text.dropFirst(4))) {
            self = .website(url)
        } else {
            return nil
        }
    }
}

/// The offer to install what the current file needs. Nothing is ever installed without a click on it.
public struct InstallOffer: Equatable, Sendable {
    public let path: String
    public let languageID: String
    public let language: String
    public let tool: String
    public let way: InstallWay

    public init?(_ answer: LangDetect.Response, path: String) {
        guard let tool = answer.missing, let way = answer.install.flatMap(InstallWay.init) else { return nil }
        self.path = path
        languageID = answer.language
        language = answer.name
        self.tool = tool
        self.way = way
    }

    public var title: String { "\(language) isn’t installed" }

    public var text: String {
        switch way {
        case .homebrew(let command):
            "Monolith can download it for you with Homebrew (\(command)) and set it up, so that Run works. Your PATH stays as it is."
        case .appleTools: "It is part of Apple’s command line tools. macOS downloads them and shows a window of its own."
        case .website(let url): "Its website, \(url.host ?? ""), says how to install it."
        }
    }

    public var button: String {
        switch way {
        case .homebrew, .appleTools: "Install \(language)"
        case .website: "Open Website"
        }
    }
}
