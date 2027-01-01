import Foundation

/// How far the rows of the tree move in. Deep folders are common and the pane is narrow, so below the first few
/// levels each one moves in only a little: one still sees what is inside what, and there is room for the names.
public enum TreeIndent {
    /// For each of the first levels. The outline view itself uses this for every level.
    public static let step = 12.0
    static let fullLevels = 5
    static let smallStep = 3.0

    /// How much less than the outline view wants a row moves in.
    public static func saved(level: Int) -> Double { Double(max(0, level - fullLevels)) * (step - smallStep) }

    public static func indent(level: Int) -> Double { Double(level) * step - saved(level: level) }
}
