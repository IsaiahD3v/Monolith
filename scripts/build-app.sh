#!/bin/bash
# Builds build/Monolith.app on a Mac with Apple silicon. Needs Xcode (or its command line tools) and `blood`.
# The app is signed ad hoc, for this Mac only; nothing is uploaded.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
app=$root/build/Monolith.app

if [ "$(uname -s)" != Darwin ]; then
    echo "Monolith.app can only be built on a Mac." >&2
    exit 1
fi

# Say everything that is missing at once, before building anything.
blood_version=0.0.28
missing=()
[ "$(uname -m)" = arm64 ] || missing+=("A Mac with Apple silicon. This one reports $(uname -m).")
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || missing+=("macOS 15 or later. This is $(sw_vers -productVersion).")
if ! xcode-select -p >/dev/null 2>&1 || ! swift --version >/dev/null 2>&1; then
    missing+=("Apple's developer tools. Install Xcode from the App Store and open it once, or run:
      xcode-select --install")
fi
# The installer puts Blood here, but a terminal that was already open doesn't know it yet.
command -v blood >/dev/null || PATH="$HOME/.blood/bin:$PATH"
if ! command -v blood >/dev/null; then
    missing+=("Blood $blood_version, the language of Monolith's backend. To install it, run:
      curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version $blood_version")
elif [[ "$(blood --version) " != *" $blood_version "* ]]; then
    missing+=("Blood $blood_version. You have: $(blood --version). To install it, run:
      curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version $blood_version")
fi
if [ ${#missing[@]} -gt 0 ]; then
    echo "Monolith can't be built yet. Missing:" >&2
    printf '  - %s\n' "${missing[@]}" >&2
    echo "Then run scripts/build-app.sh again." >&2
    exit 1
fi

mkdir -p "$root/build"
echo "Building monolith-core"
(cd backend && blood build program --release -o "$root/build/monolith-core")

echo "Building Monolith"
# The pinned versions of SwiftTerm and what it brings along. Kept here because `swift test` on Linux,
# where the app has no dependencies, deletes the file from frontend/.
cp scripts/Package.resolved frontend/Package.resolved
# The default build system also compiles SwiftTerm's Metal shaders, which needs an extra Xcode download.
# Monolith doesn't use them, and `native` leaves them alone.
swift_build=(swift build --package-path "$root/frontend" -c release --build-system native --product Monolith)
"${swift_build[@]}"
program=$("${swift_build[@]}" --show-bin-path)/Monolith

echo "Assembling $app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers" "$app/Contents/Resources"
cp "$root/frontend/Info.plist" "$app/Contents/Info.plist"
cp "$program" "$app/Contents/MacOS/Monolith"
cp "$root/build/monolith-core" "$app/Contents/Helpers/Monolith" # so that Activity Monitor shows one name
cp -R "$root/frontend/Fonts" "$app/Contents/Resources/Fonts"
cp "$root/frontend/Icon/Assets.car" "$root/frontend/Icon/Monolith.icns" "$app/Contents/Resources/"
cp "$root/docs/LICENSES.md" "$app/Contents/Resources/LICENSES.md"

plutil -lint -s "$app/Contents/Info.plist"
codesign --force --sign - "$app/Contents/Helpers/Monolith" # from the inside out
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Done: open $app"
