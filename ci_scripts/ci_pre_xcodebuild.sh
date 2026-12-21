#!/bin/sh
set -e

# Xcode Cloud signs test builds ad hoc, and macOS refuses to launch an ad hoc signed app with iCloud entitlements.
# The tests run on in-memory data and need none of them.
if [ "$CI_XCODEBUILD_ACTION" = "build-for-testing" ] && [ "$CI_PRODUCT_PLATFORM" = "macOS" ]; then
    cd "$(dirname "$0")/.."
    plutil -create xml1 "Three Daily Goals/Three_Daily_Goals_macOS.entitlements"
    plutil -create xml1 "Three Daily Goals (Widget)/Three_Daily_Goals__Widget_.entitlements"
    plutil -create xml1 "macosShare/macosShare.entitlements"
fi
