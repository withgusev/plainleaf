#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project Plainleaf.xcodeproj -scheme Plainleaf -destination 'platform=macOS' -derivedDataPath build test "$@"
