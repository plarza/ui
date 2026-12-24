#!/bin/bash
# The improved copies of the real apps. next.sh stream | coach      build through build.sh, from ~/aza/ui
S=~/aza/rebuild/.scratch/ui/next; cd ~/aza/ui || exit
MAC="CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= CODE_SIGN_ENTITLEMENTS= PROVISIONING_PROFILE_SPECIFIER="
case $1 in
stream) exec ~/aza/rebuild/build.sh sh -c "cd $S/stream && xcodegen generate -q && xcodebuild -project Stream.xcodeproj -scheme Stream-iOS -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd -quiet build && xcodebuild -project Stream.xcodeproj -scheme Stream-macOS -destination 'platform=macOS,arch=arm64' -derivedDataPath $S/dd -quiet build $MAC PRODUCT_BUNDLE_IDENTIFIER=network.aza.stream.round3";;
coach) exec ~/aza/rebuild/build.sh sh -c "cd $S/coach && xcodegen generate -q && xcodebuild -project Coach.xcodeproj -scheme Coach -configuration Debug -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd-coach -quiet build";;
esac
