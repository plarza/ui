#!/bin/sh
# The sign-in tests, against a node of this Mac's own with invented people. AZA_NODE_BIN: an aza-node.
set -eu
cd "$(dirname "$0")/.."
bin=${AZA_NODE_BIN:-$HOME/aza/rebuild/.scratch/ui/bin/aza-node}; dir=$(mktemp -d); port=${PORT:-18111}
"$bin" --url "http://127.0.0.1:$port" --listen "127.0.0.1:$port" --db "$dir/node.db" >"$dir/node.log" 2>&1 & node=$!
trap 'kill $node; rm -rf "$dir"' EXIT
sleep 1
AZA_TEST_NODE="http://127.0.0.1:$port" perl -e "alarm 240; exec @ARGV" swift test --filter "${ONLY:-OldSignIns|FromAPhone|Credentials}" "$@"
