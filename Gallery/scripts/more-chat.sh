#!/bin/bash
# Use one of the other apps. more.sh <Mail|Timeline|…> <today|next> "<looks>" [large]
S=~/aza/rebuild/.scratch/ui; U=C3191040-601F-42A3-9607-C6BE255EC3B0; l=$(tr A-Z a-z <<<$1); d=$l; b=network.aza.$l; [ $1 = Aza ] && { d=app; b=network.aza.id; }; cd ~/aza/ui/Gallery || exit
[ $2 = today ] && A=$S/today/apps/$1.app || A=$S/next/dd-$d/Build/Products/Debug-iphonesimulator/$1.app
~/aza/rebuild/boot-sim.sh "AzaUI Design" >/dev/null; xcrun simctl uninstall $U $b; xcrun simctl install $U "$A"; xcrun simctl privacy $U grant location-always $b 2>/dev/null
[ "$4" = large ] && export TEST_RUNNER_TEXT=UICTContentSizeCategoryAccessibilityL
for look in $3; do
  if [ $1 = Mail ]; then pkill -x mail-showcase; m=$S/bin/mail-showcase; (cd $S/next/mail/tests && exec "$m" --ignored --nocapture >$S/mailserver.log 2>&1) & srv=$!; sleep 6; fi
  # Its voices (218 MB), cloned from this Mac's Anzi so a test never downloads them. Only Speech, nothing of the learner's.
  if [ $1 = Anzi ]; then d=$(xcrun simctl get_app_container $U $b data) && mkdir -p "$d/Library/Application Support/Anzi" && cp -Rc "$HOME/Library/Application Support/Anzi/Speech" "$d/Library/Application Support/Anzi/"; fi
  if [ $1 = Browser ]; then python3 -m http.server 18300 --bind 127.0.0.1 --directory $S/site >/dev/null 2>&1 & srv=$!; sleep 1; fi
  # A fresh world and a fresh phone, so every look starts from the same chats.
  if [ $1 = Chat ]; then xcrun simctl uninstall $U $b; xcrun simctl keychain $U reset; xcrun simctl install $U "$A"; $S/matrix/up.sh >/dev/null 2>&1; fi
  if [ $1 = Aza ]; then xcrun simctl uninstall $U $b; xcrun simctl keychain $U reset; xcrun simctl install $U "$A"; rm -f $S/node.db*; $S/bin/aza-node --url http://127.0.0.1:18101 --listen 127.0.0.1:18101 --db $S/node.db >$S/node.log 2>&1 & srv=$!; sleep 2; fi
  xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  TEST_RUNNER_NAME=$2 TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$look TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $S/dd -destination "id=$U" -only-testing:Shots/More/test$1 2>&1 | grep -E "^USE|error:|TEST .*(SUCC|FAIL)" | sort -u
  if [ $1 = Aza ]; then for ask in approve pairing; do xcrun simctl uninstall $U $b; xcrun simctl keychain $U reset; xcrun simctl install $U "$A"
    TEST_RUNNER_SCREEN=$ask TEST_RUNNER_NAME=$2 TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$look TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $S/dd -destination "id=$U" -only-testing:Shots/More/testAzaAsk 2>&1 | grep -E "^USE|error:|TEST .*(SUCC|FAIL)" | sort -u; done; fi
  [ -n "$srv" ] && { kill $srv; wait $srv 2>/dev/null; srv=; }; done
true
