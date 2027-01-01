import Foundation

/// Tells whether a text is still the one that was saved, without keeping a second copy of it.
struct TextStamp: Equatable {
    let length: Int
    private let a, b: UInt64

    init(_ text: NSString) {
        var a: UInt64 = 0xcbf2_9ce4_8422_2325, b: UInt64 = 0x9e37_79b9_7f4a_7c15
        text.forEachChunk(in: NSRange(location: 0, length: text.length)) { _, units in
            for unit in units {
                a = (a ^ UInt64(unit)) &* 0x100_0000_01b3
                b = (b &+ UInt64(unit) &+ 1) &* 0xff51_afd7_ed55_8ccd
                b ^= b >> 32
            }
        }
        (length, self.a, self.b) = (text.length, a, b)
    }
}
