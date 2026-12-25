#!/bin/sh
# The sign-in tests, against a node of this Mac's own with invented people. AZA_NODE_BIN: an aza-node.
# test-signin.sh: on this Mac. test-signin.sh sim <simulator UDID>: on an iPhone, inside Gallery.
set -eu
cd "$(dirname "$0")/.."
bin=${AZA_NODE_BIN:-$HOME/aza/rebuild/.scratch/ui/bin/aza-node}; dir=$(mktemp -d)
# A port nobody holds: another program's answers look like a broken sign-in.
port=${PORT:-$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')}
"$bin" --url "http://127.0.0.1:$port" --listen "127.0.0.1:$port" --db "$dir/node.db" >"$dir/node.log" 2>&1 & node=$!
trap 'kill $node; rm -rf "$dir"' EXIT
sleep 1; kill -0 $node || { cat "$dir/node.log"; exit 1; }
if [ "${1:-}" = sim ]; then
  (cd Gallery && xcodegen generate -q)
  TEST_RUNNER_AZA_TEST_NODE="http://127.0.0.1:$port" xcodebuild test -project Gallery/Gallery.xcodeproj -scheme Hosted -destination "id=$2" -derivedDataPath "${DERIVED:-Gallery/.build}" -parallel-testing-enabled NO
else
  # Built first: the time limit is for the tests, and a build on a busy Mac would use it up without a word.
  swift build --build-tests || exit 1
  AZA_TEST_NODE="http://127.0.0.1:$port" perl -e "alarm 1024; exec @ARGV" swift test --skip-build --filter "${ONLY:-OldSignIns|FromAPhone|Credentials}" "$@"
fi
