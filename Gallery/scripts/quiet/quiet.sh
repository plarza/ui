# Every test that starts a Mac app sources this: no window of it can be seen or take the keyboard. The easy way is
#   quiet_open <app> [NAME=value …] [-- arguments …]     starts it, checks it from outside, leaves its process in $PID
# with QUIET_SHOTS="file.png|width|height;…" among the values it draws those pictures of itself and ends (quiet.m).
# By hand: `quiet <app>` refuses an app the guard can't be put into; then start it
# with DYLD_INSERT_LIBRARIES="$QUIET" and call `quiet_check <pid>`, which ends it unless the guard is in.
# To measure an app, start it with QUIET_MEASURE=1 as well and begin after 16 s: the guard's timer stops at 8 s, later on a busy Mac.
Q=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); QUIET=~/aza/rebuild/.scratch/ui/quiet.dylib
[ "$QUIET" -nt "$Q/quiet.m" ] || { clang -dynamiclib -fobjc-arc -arch arm64 -framework AppKit -install_name "$QUIET" -o "$QUIET.$$" "$Q/quiet.m" && mv "$QUIET.$$" "$QUIET"; } || exit 1
quiet() { local s; [ -d "$1" ] || { echo "quiet: no $1"; exit 1; }; s=$(codesign -d --verbose=2 --entitlements - "$1" 2>&1)
  if grep -q 'flags=.*runtime' <<<"$s" && ! grep -q 'disable-library-validation\|allow-dyld-environment' <<<"$s"; then echo "quiet: $1 refuses the guard, so it was not started"; exit 1; fi; }
quiet_check() { for _ in 1 2 3 4 5 6 7 8; do lsof -p "$1" 2>/dev/null | grep -q quiet.dylib && return 0; sleep 0.125; done; kill -9 "$1" 2>/dev/null; echo "quiet: $1 ran without the guard and was ended"; exit 1; }
# What the window server says of the process's windows, read and never captured: any that could be seen ends it.
SEEN=${QUIET%/*}/quiet-seen
[ "$SEEN" -nt "$Q/seen.m" ] || { clang -fobjc-arc -arch arm64 -framework AppKit -o "$SEEN.$$" "$Q/seen.m" && mv "$SEEN.$$" "$SEEN"; } || exit 1
quiet_unseen() { "$SEEN" "$1" || { kill -9 "$1" 2>/dev/null; echo "quiet: $1 had a window that could be seen and was ended"; exit 1; }; }
quiet_open() { local app=$1 e=() x; shift; quiet "$app"; while [ $# -gt 0 ] && [ "$1" != -- ]; do e+=("$1"); shift; done; [ "$1" = -- ] && shift
  x="$app/Contents/MacOS/$(defaults read "$(cd "$app" && pwd)/Contents/Info" CFBundleExecutable)"
  env "${e[@]}" DYLD_INSERT_LIBRARIES="$QUIET${DYLD_INSERT_LIBRARIES:+:$DYLD_INSERT_LIBRARIES}" "$x" "$@" & PID=$!; quiet_check "$PID"; quiet_unseen "$PID"; }
