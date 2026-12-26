#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun --sdk macosx swiftc -swift-version 5 -parse-as-library \
    "Ipad Presenter/Models.swift" \
    "Ipad Presenter/Services/"{Logger,ErrorHandling,SlideDecoder,PresentationState}.swift \
    Tests/Smoke.swift -o "$work/check"
"$work/check"
