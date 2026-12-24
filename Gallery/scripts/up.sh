#!/bin/bash
# An invented world for Chat (its own bench/showcase.ts) on a homeserver of its own, this Mac only: 127.0.0.1:18108, user jules.
S=~/aza/rebuild/.scratch/ui; docker rm -f aza-ui-matrix >/dev/null 2>&1; [ "$1" = down ] && exit
docker run -d --name aza-ui-matrix -p 127.0.0.1:18108:8008 -v $S/matrix/tuwunel.toml:/etc/tuwunel.toml:ro -e TUWUNEL_CONFIG=/etc/tuwunel.toml ghcr.io/matrix-construct/tuwunel:latest >/dev/null || exit 1
for i in {1..32}; do curl -sf http://127.0.0.1:18108/_matrix/client/versions >/dev/null && break; sleep 1; done
cd ~/aza/chat && BENCH_HS=http://127.0.0.1:18108 BENCH_SERVER_NAME=example.org BENCH_REGISTRATION_TOKEN=showcase bun bench/showcase.ts || docker logs --tail 20 aza-ui-matrix
