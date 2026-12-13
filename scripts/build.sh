#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project Plainleaf.xcodeproj -scheme Plainleaf -configuration "${CONFIGURATION:-Debug}" -destination 'platform=macOS' -derivedDataPath build build "$@"
