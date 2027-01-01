import Foundation

/// Names, folders and short forms of paths.
public enum Paths {
    public static func isInside(_ path: String, _ folder: String?) -> Bool {
        guard let folder else { return false }
        return path == folder || path.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
    }

    /// `/Users/ana/code/main.py` as `~/code/main.py`.
    public static func short(_ path: String, home: String = NSHomeDirectory()) -> String {
        guard home != "/", isInside(path, home) else { return path }
        return "~" + path.dropFirst(home.count)
    }

    /// The path from the open folder; the full path if it is outside.
    public static func relative(_ path: String, to root: String?) -> String {
        guard let root, path != root, isInside(path, root) else { return path }
        return String(path.dropFirst(root.hasSuffix("/") ? root.count : root.count + 1))
    }

    public static func name(_ path: String) -> String { (path as NSString).lastPathComponent }
    public static func folder(_ path: String) -> String { (path as NSString).deletingLastPathComponent }
}
