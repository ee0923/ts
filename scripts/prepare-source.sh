#!/usr/bin/env bash
set -euo pipefail
kind=${1:?core or android}
[[ "$kind" == core || "$kind" == android ]]
commit=$(jq -er --arg kind "$kind" '.[$kind].commit' sources.lock.json)
repository=$(jq -er --arg kind "$kind" '.[$kind].repository' sources.lock.json)
[[ "$commit" =~ ^[0-9a-f]{40}$ ]]
case "$repository" in https://github.com/tailscale/tailscale.git|https://github.com/tailscale/tailscale-android.git) ;; *) exit 2;; esac
[[ ! -e source ]]
git init -q source
git -C source remote add origin "$repository"
git -C source -c protocol.file.allow=never fetch --depth 1 origin "$commit"
git -C source checkout --detach FETCH_HEAD
[[ $(git -C source rev-parse HEAD) == "$commit" ]]
git -C source -c protocol.file.allow=never submodule update --init --recursive --depth 1
hash=$(printf '%s\n' "$kind" "$commit" "$GITHUB_SHA" "$GITHUB_RUN_ID" "$GITHUB_RUN_ATTEMPT" "$(cat customize.sha256)" | sha256sum | cut -d' ' -f1)
printf 'CUSTOM_BUILD_HASH=%s\n' "$hash" >> "$GITHUB_ENV"
printf 'CUSTOMIZE_TARGET=%s\n' "$kind" >> "$GITHUB_ENV"
if [[ "$kind" == android ]]; then
  # setup-java already installs the upstream-required JDK 21. Do not depend on
  # a second JVM resolver/download service to use that exact installed version.
  python3 - <<'PY'
from pathlib import Path
settings=Path('source/android/settings.gradle.kts')
plugin='plugins { id("org.gradle.toolchains.foojay-resolver-convention") version "1.0.0" }'
content=settings.read_text()
if content.count(plugin)!=1:raise SystemExit('Unexpected JVM resolver declaration')
criteria=Path('source/android/gradle/gradle-daemon-jvm.properties')
if 'toolchainVersion=21' not in criteria.read_text().splitlines():raise SystemExit('Upstream JVM version changed')
settings.write_text(content.replace(plugin,'// JDK 21 is provided explicitly by the build runner.'))
criteria.write_text('# Use the installed JDK selected by setup-java.\ntoolchainVersion=21\n')
PY
fi
