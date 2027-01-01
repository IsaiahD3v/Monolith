import Foundation

/// Characters that show nothing, or turn around what is shown, so that code does something else than it seems to.
/// Somebody can also hide instructions for a coding agent in them. And those that mean nothing at all.
public enum HiddenCharacters {
    public struct Found: Equatable, Sendable {
        public var count: Int
        /// The first one, counted in UTF-16 as everywhere here.
        public var first: NSRange
    }

    /// The hidden ones. Nil: there are none. Takes about a millisecond for each megabyte.
    public static func find(in text: String) -> Found? {
        var found: Found?
        each(in: text) { value, range in
            guard isHidden(value) else { return true }
            if found == nil { found = Found(count: 0, first: range) }
            found?.count += 1
            return true
        }
        return found
    }

    /// Some character in it is shown as a box.
    public static func needsBoxes(_ text: String) -> Bool {
        var needs = false
        each(in: text) { value, _ in
            needs = isHidden(value) || isMeaningless(value)
            return !needs
        }
        return needs
    }

    /// Something in it turns the direction of the text around.
    public static func turnsAround(_ text: String) -> Bool {
        var turns = false
        each(in: text) { value, _ in
            turns = isTurning(value)
            return !turns
        }
        return turns
    }

    /// Every character that may be hidden or mean nothing, until `body` says false. Not those of a flag.
    private static func each(in text: String, _ body: (UInt32, NSRange) -> Bool) {
        var text = text
        text.withUTF8 { bytes in
            var at = 0, unit = 0, flag = 0
            while at < bytes.count {
                let byte = bytes[at]
                if byte < 0x80 { // nearly always
                    if byte < 0x20 || byte == 0x7F, !body(UInt32(byte), NSRange(location: unit, length: 1)) { return }
                    at += 1
                    unit += 1
                    flag = 0
                    continue
                }
                let length = byte < 0xE0 ? 2 : byte < 0xF0 ? 3 : 4
                var value = UInt32(byte) & (length == 2 ? 0x1F : length == 3 ? 0x0F : 0x07)
                for next in 1..<length where at + next < bytes.count { value = value << 6 | UInt32(bytes[at + next] & 0x3F) }
                let units = length == 4 ? 2 : 1
                let isFlag = step(&flag, value)
                if !isFlag, !(value == byteOrderMark && at == 0), !body(value, NSRange(location: unit, length: units)) { return }
                at += length
                unit += units
            }
        }
    }

    /// The text with each hidden one written out, such as ‹U+202E›. For names and for changes.
    public static func shown(_ text: String) -> String {
        guard find(in: text) != nil else { return text }
        var result = String.UnicodeScalarView()
        var flag = 0
        for scalar in text.unicodeScalars {
            if !step(&flag, scalar.value), isHidden(scalar.value) {
                result.append(contentsOf: "‹\(name(scalar.value))›".unicodeScalars)
            } else {
                result.append(scalar)
            }
        }
        return String(result)
    }

    /// The character at a place, if it is shown as a box: where it is and which one.
    public static func box(at place: Int, in text: NSString) -> (range: NSRange, value: UInt32)? {
        let unit = UInt32(text.character(at: place))
        if unit >= 0x20 && unit < 0x7F || unit == 10 || unit == 9 { return nil } // nearly always
        var start = place
        if unit >= 0xDC00, unit < 0xE000, place > 0, UTF16.isLeadSurrogate(text.character(at: place - 1)) { start -= 1 }
        let (value, length) = scalar(at: start, in: text)
        guard isHidden(value) || isMeaningless(value), !(value == byteOrderMark && start == 0) else { return nil }
        if isInTags(value) {
            var before = start
            for _ in 0..<flagTags where before >= 2 {
                before -= 2
                let value = scalar(at: before, in: text).value
                if value == blackFlag { return nil }
                if !isInTags(value) { break }
            }
        }
        return (NSRange(location: start, length: length), value)
    }

    /// A surrogate without its other half stands for itself, and means nothing.
    private static func scalar(at place: Int, in text: NSString) -> (value: UInt32, length: Int) {
        let first = text.character(at: place)
        if UTF16.isLeadSurrogate(first), place + 1 < text.length {
            let second = text.character(at: place + 1)
            if UTF16.isTrailSurrogate(second) { return (0x10000 + (UInt32(first) - 0xD800) << 10 + UInt32(second) - 0xDC00, 2) }
        }
        return (UInt32(first), 1)
    }

    /// Why there is a box, in the user's words. `encoding`: the one the file was read in, if parts of it were unreadable.
    public static func why(_ value: UInt32, encoding: String?) -> String {
        let name = name(value)
        switch value {
        case _ where isTurning(value): return "Hidden character \(name): reverses the direction of the text, so that code can look different from what it does."
        case 0x3164, 0x115F, 0x1160, 0xFFA0: return "Hidden character \(name): looks like a space but counts as a letter, also in names."
        case 0xE0000...0xE007F, 0xE0100...0xE01EF: return "Hidden character \(name): shows nothing. Whole sentences can be hidden in these, for example for a coding agent."
        case _ where isHidden(value): return "Hidden character \(name): has no width, so nobody sees that it is there."
        case 0xFFFD:
            if let encoding { return "What is here isn’t valid in \(encoding), so there is no telling which character it was." }
            return "\(name): another program put this in the place of a character it couldn’t read."
        case 0..<0x20, 0x7F..<0xA0: return "Control character \(name): an instruction for a device, not a letter."
        default: return "\(name) isn’t a character in Unicode."
        }
    }

    private static func name(_ value: UInt32) -> String {
        let digits = String(value, radix: 16, uppercase: true)
        return "U+" + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    private static let byteOrderMark: UInt32 = 0xFEFF
    /// The flags of England, Scotland and Wales are a black flag and the name of the country in tags: five, and one
    /// that ends it. More than that is no flag, but something hidden behind one.
    private static let blackFlag: UInt32 = 0x1F3F4
    private static let flagTags = 6

    /// `left`: how many tags may still follow. True: this one belongs to a flag.
    private static func step(_ left: inout Int, _ value: UInt32) -> Bool {
        if value == blackFlag { left = flagTags } else if isInTags(value), left > 0 {
            left -= 1
            return true
        } else { left = 0 }
        return false
    }

    private static func isInTags(_ value: UInt32) -> Bool { value >= 0xE0000 && value <= 0xE007F }
    private static func isTurning(_ value: UInt32) -> Bool { value >= 0x202A && value <= 0x202E || value >= 0x2066 && value <= 0x2069 }

    /// Not among them: the joiners that Persian, Indian scripts and emoji need, and the marks of Arabic and Hebrew.
    static func isHidden(_ value: UInt32) -> Bool {
        switch value {
        case 0x202A...0x202E, 0x2066...0x2069: true // turn the direction around
        case 0x200B, 0x2060...0x2064, byteOrderMark: true // no width
        case 0x3164, 0x115F, 0x1160, 0xFFA0: true // empty, and allowed in names
        case 0xFFF9...0xFFFB: true
        case 0xE0000...0xE007F, 0xE0100...0xE01EF: true // whole sentences can be written in those
        default: false
        }
    }

    /// Stands for a place that couldn't be read, or is no character. Not tabs and the ends of lines.
    static func isMeaningless(_ value: UInt32) -> Bool {
        switch value {
        case 9, 10, 13, 0x85: false
        case 0..<0x20, 0x7F..<0xA0, 0xFFFD, 0xD800..<0xE000, 0xFDD0...0xFDEF: true
        default: value & 0xFFFE == 0xFFFE
        }
    }
}
