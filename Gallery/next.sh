#!/bin/bash
# The improved copies of the real apps. next.sh stream | coach      build through build.sh, from ~/aza/ui
S=~/aza/rebuild/.scratch/ui/next; cd ~/aza/ui || exit
MAC="CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= CODE_SIGN_ENTITLEMENTS= PROVISIONING_PROFILE_SPECIFIER="
case $1 in
stream) exec ~/aza/rebuild/build.sh sh -c "cd $S/stream && xcodegen generate -q && xcodebuild -project Stream.xcodeproj -scheme Stream-iOS -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd -quiet build && xcodebuild -project Stream.xcodeproj -scheme Stream-macOS -destination 'platform=macOS,arch=arm64' -derivedDataPath $S/dd -quiet build $MAC PRODUCT_BUNDLE_IDENTIFIER=network.aza.stream.round3";;
coach) exec ~/aza/rebuild/build.sh sh -c "cd $S/coach && xcodegen generate -q && xcodebuild -project Coach.xcodeproj -scheme Coach -configuration Debug -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd-coach -quiet build";;
esac
one() { exec ~/aza/rebuild/build.sh sh -c "cd $S/$1 && xcodegen generate -q && xcodebuild -project $2.xcodeproj -scheme $3 -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd-$1 -quiet build"; }
case $1 in mail) exec ~/aza/rebuild/build.sh sh -c "cd $S/mail/ios && xcodegen generate -q && xcodebuild -project Mail.xcodeproj -scheme Mail -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $S/dd-mail -quiet build";; timeline) one timeline Timeline Timeline;; read) one read Read Read-iOS;; app) one app Aza Aza;; browser) exec ~/aza/rebuild/build.sh sh -c "cd ${BROWSER:-$S/browser} && xcodegen generate -q && xcodebuild -project Browser.xcodeproj -scheme iPhone -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath ${BROWSER_DD:-$S/dd-browser} -quiet build";; anzi) one anzi Anzi Anzi-iOS;;
chat) exec ~/aza/rebuild/build.sh sh -c "cd ${CHAT:-$S/chat}/ios && xcodegen generate -q && xcodebuild -project Chat.xcodeproj -scheme Chat -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath ${CHAT_DD:-$S/dd-chat} -quiet build";; esac
