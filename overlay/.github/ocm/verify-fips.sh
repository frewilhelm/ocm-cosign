#!/usr/bin/env bash
# Fails unless <binary> was built with the Go Cryptographic Module selected by
# GOFIPS140, FIPS mode on by default, and CGO disabled.
set -euo pipefail

bin="${1:?usage: verify-fips.sh <binary>}"
pin="${GOFIPS140:?GOFIPS140 must be set to the module the binary was built with}"
# Resolve GOFIPS140 like the go command does: an alias (certified) or a version
# with a re-sealed snapshot (v1.26.0) is a <name>.txt that names the snapshot,
# and that name is what the build information records.
want="$pin"
alias_file="$(go env GOROOT)/lib/fips140/${pin}.txt"
if [ -f "$alias_file" ]; then
  want="$(cat "$alias_file")"
fi
info="$(go version -m "$bin")"

tab=$'\t'
ok=true
grep -qxF "${tab}build${tab}GOFIPS140=${want}" <<<"$info" || ok=false
grep -qxF "${tab}build${tab}CGO_ENABLED=0" <<<"$info" || ok=false
godebug="$(grep -E "^${tab}build${tab}DefaultGODEBUG=" <<<"$info" | cut -d= -f2- || true)"
tr ',' '\n' <<<"$godebug" | grep -qxF 'fips140=on' || ok=false

if [ "$ok" != true ]; then
  echo "::error::${bin} is not the expected FIPS build (expected GOFIPS140=${want}, fips140=on, CGO_ENABLED=0)"
  exit 1
fi
echo "${bin}: GOFIPS140=${want}, fips140=on, CGO_ENABLED=0"
