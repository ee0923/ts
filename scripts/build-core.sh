#!/usr/bin/env bash
set -euo pipefail
target=${1:?target}
case "$target" in linux-amd64|linux-arm64|darwin-amd64|darwin-arm64|windows-amd64|windows-arm64) ;; *) exit 2;; esac
export GOOS=${target%-*} GOARCH=${target#*-} CGO_ENABLED=0
cd source
suffix=; [[ "$GOOS" != windows ]] || suffix=.exe
mkdir -p ../out/package
./build_dist.sh ./cmd/tailscale
mv "tailscale$suffix" "../out/package/tailscale$suffix"
./build_dist.sh ./cmd/tailscaled
mv "tailscaled$suffix" "../out/package/tailscaled$suffix"
cp LICENSE ../out/package/LICENSE
printf '%s\n' "$CUSTOM_BUILD_HASH" > ../out/package/BUILD_HASH
cd ../out
tar -czf "tailscale-$target.tar.gz" -C package .
rm -rf package
