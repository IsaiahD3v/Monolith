import AppKit
import MonolithKit

/// The colours of the code, one for each kind of word.
extension Theme {
    static func syntax(_ kind: TokenKind) -> NSColor { syntaxColors[kind] ?? text }

    static func makeSyntaxColors() -> [TokenKind: NSColor] {
        [
            .keyword: vivid(.keyword, light: 0x9C2C66, dark: 0xF08DB5),
            .string: vivid(.string, light: 0xA03E16, dark: 0xF0A37A),
            .number: vivid(.number, light: 0x2B53A8, dark: 0xA9C1FF),
            .comment: color(.comment, light: 0x7C766B, dark: 0x8E8A84),
            .type: vivid(.type, light: 0x1A6A75, dark: 0x7FD0DB),
            .function: vivid(.function, light: 0x5444A8, dark: 0xBFB0FF),
            .operator: color(light: 0x5E5A55, dark: 0xB9B4AD),
            .constant: vivid(.number, light: 0x2B53A8, dark: 0xA9C1FF),
            .attribute: vivid(light: 0x715500, dark: 0xE0C36B),
            .variable: vivid(light: 0x24505E, dark: 0xB7DCE4),
            .punctuation: color(light: 0x5E5A55, dark: 0xB9B4AD),
            .added: vivid(light: 0x24763A, dark: 0x8BD49C),
            .removed: vivid(light: 0xB3261E, dark: 0xF2938C),
        ]
    }
}
