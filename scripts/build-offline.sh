#!/bin/bash
# Reproducible fallback for machines with the two dependencies already cached
# by SwiftPM (e.g. a restricted network/build environment). Never modifies caches.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
work="$root/build/offline"
cache="${SWIFTPM_REPOSITORY_CACHE:-$HOME/Library/Caches/org.swift.swiftpm/repositories}"
markdown="$(find "$cache" -maxdepth 1 -type d -name 'swift-markdown-*' -print -quit)"
cmark="$(find "$cache" -maxdepth 1 -type d -name 'swift-cmark-*' -print -quit)"
if [[ -z "$markdown" || -z "$cmark" ]]; then
  echo "swift-markdown and swift-cmark must already be available in the SwiftPM cache." >&2
  exit 1
fi
mkdir -p "$work"/{swift-markdown,cmark,Plainleaf} "$root/build/ModuleCache"
git --git-dir="$markdown" archive 0.7.3 | tar -x -C "$work/swift-markdown"
git --git-dir="$cmark" archive 0.7.1 | tar -x -C "$work/cmark"
mkdir -p "$work/Plainleaf/Sources/Plainleaf" "$work/Plainleaf/Tests/PlainleafTests"
rsync -a --delete "$root/Sources/Plainleaf/" "$work/Plainleaf/Sources/Plainleaf/"
rsync -a --delete "$root/Tests/PlainleafTests/" "$work/Plainleaf/Tests/PlainleafTests/"
cat > "$work/Plainleaf/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "Plainleaf",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Plainleaf", targets: ["Plainleaf"])],
    dependencies: [.package(path: "../swift-markdown")],
    targets: [
        .executableTarget(name: "Plainleaf", dependencies: [.product(name: "Markdown", package: "swift-markdown")], exclude: ["Info.plist"]),
        .testTarget(name: "PlainleafTests", dependencies: ["Plainleaf"])
    ],
    swiftLanguageModes: [.v5]
)
PACKAGE
export SWIFTCI_USE_LOCAL_DEPS=1
export CLANG_MODULE_CACHE_PATH="$root/build/ModuleCache"
export SWIFT_MODULE_CACHE_PATH="$root/build/ModuleCache"
args=(--package-path "$work/Plainleaf" --cache-path "$root/build/PackageCache" --manifest-cache local --config-path "$root/build/PackageConfig" --security-path "$root/build/PackageSecurity" -j 4)
# SwiftPM's manifest sandbox can be unavailable in already-sandboxed CI.
# Opt in only in such an environment; do not alter the host security policy.
if [[ "${PLAINLEAF_NESTED_SANDBOX:-0}" == 1 ]]; then args+=(--disable-sandbox); fi
swift build "${args[@]}"
bin="$(swift build "${args[@]}" --show-bin-path)"
app="$root/build/Build/Products/Debug/Plainleaf.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Plainleaf" "$app/Contents/MacOS/Plainleaf.new"
mv -f "$app/Contents/MacOS/Plainleaf.new" "$app/Contents/MacOS/Plainleaf"
sed -e 's/$(PRODUCT_BUNDLE_IDENTIFIER)/org.plainleaf.editor/g' -e 's/$(EXECUTABLE_NAME)/Plainleaf/g' -e 's/$(MACOSX_DEPLOYMENT_TARGET)/14.0/g' "$root/Sources/Plainleaf/Info.plist" > "$app/Contents/Info.plist"
if [[ -f "$root/Sources/Plainleaf/Plainleaf.icns" ]]; then cp "$root/Sources/Plainleaf/Plainleaf.icns" "$app/Contents/Resources/"; fi
codesign --force --sign - "$app"
echo "Built $app"
if [[ "${1:-}" == --test ]]; then swift test "${args[@]}"; fi
