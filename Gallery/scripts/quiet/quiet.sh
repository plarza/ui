# Every test that starts a Mac app sources this. `quiet <app>` refuses an app the guard can't be put into; then start it
# with DYLD_INSERT_LIBRARIES="$QUIET" and call `quiet_check <pid>`, which ends it unless the guard is in.
# To measure an app, start it with QUIET_MEASURE=1 as well and begin after 16 s: the guard's timer stops at 8 s, later on a busy Mac.
Q=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); QUIET=~/aza/rebuild/.scratch/ui/quiet.dylib
[ "$QUIET" -nt "$Q/quiet.m" ] || { clang -dynamiclib -fobjc-arc -arch arm64 -framework AppKit -install_name "$QUIET" -o "$QUIET.$$" "$Q/quiet.m" && mv "$QUIET.$$" "$QUIET"; } || exit 1
quiet() { local s; [ -d "$1" ] || { echo "quiet: no $1"; exit 1; }; s=$(codesign -d --verbose=2 --entitlements - "$1" 2>&1)
  if grep -q 'flags=.*runtime' <<<"$s" && ! grep -q 'disable-library-validation\|allow-dyld-environment' <<<"$s"; then echo "quiet: $1 refuses the guard, so it was not started"; exit 1; fi; }
quiet_check() { for _ in 1 2 3 4 5 6 7 8; do lsof -p "$1" 2>/dev/null | grep -q quiet.dylib && return 0; sleep 0.125; done; kill -9 "$1" 2>/dev/null; echo "quiet: $1 ran without the guard and was ended"; exit 1; }
