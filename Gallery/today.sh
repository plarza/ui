#!/bin/sh
# Builds today's Stream (iPhone and Mac) from the frozen copy, beside the gallery and its tests. Run through build.sh.
set -e; T=~/aza/rebuild/.scratch/ui/today; cd $T/stream; xcodegen generate -q
xcodebuild -project Stream.xcodeproj -scheme Stream-iOS -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $T/dd -quiet build
xcodebuild -project Stream.xcodeproj -scheme Stream-macOS -destination 'platform=macOS,arch=arm64' -derivedDataPath $T/dd -quiet build CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= CODE_SIGN_ENTITLEMENTS= PROVISIONING_PROFILE_SPECIFIER= PRODUCT_BUNDLE_IDENTIFIER=network.aza.stream.round2
