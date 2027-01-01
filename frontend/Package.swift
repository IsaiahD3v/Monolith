// swift-tools-version: 6.0
import PackageDescription

// Every feature has a folder of its own in features/, and in it:
//   logic/    what it decides, in plain Foundation code, so it builds and is tested on any system
//   screen/   what it shows, with AppKit and SwiftUI
//   tests/    its tests
// shared/ has what several features need, and program/ puts them together. docs/ARCHITECTURE.md is the map.
// A new folder has to be added to the lists here. A test tells if one was forgotten.

let logic = [
    "shared/attention/logic",
    "shared/commands/logic",
    "shared/core_connection/logic",
    "shared/languages/logic",
    "shared/looks/logic",
    "shared/messages/logic",
    "shared/motion/logic",
    "shared/paths/logic",
    "shared/settings/logic",
    "shared/text/logic",
    "features/agents/logic",
    "features/autosave/logic",
    "features/bracket_blocks/logic",
    "features/code_checks/logic",
    "features/code_editor/logic",
    "features/completion/logic",
    "features/crash_recovery/logic",
    "features/definitions/logic",
    "features/file_tree/logic",
    "features/files/logic",
    "features/folding/logic",
    "features/format_code/logic",
    "features/getting_around/logic",
    "features/more_cursors/logic",
    "features/page/logic",
    "features/path_control/logic",
    "features/quick_look/logic",
    "features/quick_open/logic",
    "features/replace/logic",
    "features/run_code/logic",
    "features/search/logic",
    "features/shortcuts_window/logic",
    "features/source_control/logic",
    "features/syntax_colors/logic",
    "features/terminals/logic",
    "program/logic",
]

let screen = [
    "shared/app_model/screen",
    "shared/attention/screen",
    "shared/looks/screen",
    "shared/motion/screen",
    "shared/paths/screen",
    "shared/picker/screen",
    "features/agents/screen",
    "features/autosave/screen",
    "features/boxes/screen",
    "features/bracket_blocks/screen",
    "features/code_editor/screen",
    "features/crash_recovery/screen",
    "features/definitions/screen",
    "features/file_tree/screen",
    "features/files/screen",
    "features/format_code/screen",
    "features/folding/screen",
    "features/getting_around/screen",
    "features/go_to_line/screen",
    "features/looks_pane/screen",
    "features/more_cursors/screen",
    "features/page/screen",
    "features/path_control/screen",
    "features/quick_look/screen",
    "features/quick_open/screen",
    "features/replace/screen",
    "features/run_code/screen",
    "features/search/screen",
    "features/settings_window/screen",
    "features/shortcuts_window/screen",
    "features/side_by_side/screen",
    "features/source_control/screen",
    "features/syntax_colors/screen",
    "features/terminals/screen",
    "features/welcome/screen",
    "program/layout",
    "program/menus",
    "program/self_test",
    "program/start",
    "program/toolbar",
    "program/window",
]

let tests = [
    "shared/commands/tests",
    "shared/core_connection/tests",
    "shared/looks/tests",
    "shared/attention/tests",
    "shared/motion/tests",
    "shared/settings/tests",
    "shared/text/tests",
    "features/agents/tests",
    "features/autosave/tests",
    "features/code_editor/tests",
    "features/completion/tests",
    "features/crash_recovery/tests",
    "features/file_tree/tests",
    "features/files/tests",
    "features/folding/tests",
    "features/getting_around/tests",
    "features/more_cursors/tests",
    "features/page/tests",
    "features/path_control/tests",
    "features/quick_look/tests",
    "features/run_code/tests",
    "features/shortcuts_window/tests",
    "features/source_control/tests",
    "features/syntax_colors/tests",
    "features/terminals/tests",
    "program/tests",
]

// All three live in this one folder, so each is told what isn't its own.
let others = ["Info.plist", "Fonts", "Icon"]

var products: [Product] = [.library(name: "MonolithKit", targets: ["MonolithKit"])]
var dependencies: [Package.Dependency] = []
var targets: [Target] = [
    .target(name: "MonolithKit", path: ".", exclude: others + screen + tests, sources: logic),
    .testTarget(name: "MonolithKitTests", dependencies: ["MonolithKit"], path: ".", exclude: others + logic + screen, sources: tests),
]

#if os(macOS)
products.append(.executable(name: "Monolith", targets: ["Monolith"]))
dependencies.append(.package(url: "https://github.com/migueldeicaza/SwiftTerm.git", exact: "1.21.0"))
targets.append(.executableTarget(name: "Monolith", dependencies: ["MonolithKit", "SwiftTerm"], path: ".", exclude: others + logic + tests, sources: screen))
#endif

let package = Package(
    name: "Monolith",
    platforms: [.macOS(.v15)],
    products: products,
    dependencies: dependencies,
    targets: targets,
    swiftLanguageModes: [.v5]
)
