// Characters by their number, and which bracket closes which.

import Foundation

let space: UInt16 = 32, tab: UInt16 = 9, colon: UInt16 = 58, backslash: UInt16 = 92
let closers: [UInt16: UInt16] = [40: 41, 91: 93, 123: 125]        // ( [ {
func isBlank(_ unit: UInt16) -> Bool { unit == space || unit == tab }
