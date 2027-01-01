import Foundation

/// What to open, from the command line.
public enum LaunchArguments {
    /// The files and folders in the command line. macOS and Xcode add options of their own, such as
    /// `-NSDocumentRevisionsDebugMode YES` and `-psn_0_123`.
    public static func paths(_ arguments: [String]) -> [String] {
        var paths: [String] = []
        var skipValue = false
        for argument in arguments.dropFirst() {
            if skipValue {
                skipValue = false
            } else if argument.hasPrefix("-") {
                skipValue = argument.hasPrefix("-NS") || argument.hasPrefix("-Apple")
            } else if !argument.isEmpty {
                paths.append(argument)
            }
        }
        return paths
    }
}
