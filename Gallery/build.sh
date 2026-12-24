#!/bin/sh
# Builds the gallery for iPhone and Mac through the shared queue.
cd "$(dirname "$0")" && xcodegen -q
D=~/aza/rebuild/.scratch/ui/dd
exec ~/aza/rebuild/build.sh sh -c "
xcodebuild -project Gallery.xcodeproj -scheme GalleryMac -derivedDataPath $D -destination 'platform=macOS,arch=arm64' build -quiet
xcodebuild -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $D -destination 'generic/platform=iOS Simulator' ARCHS=arm64 build -quiet"
