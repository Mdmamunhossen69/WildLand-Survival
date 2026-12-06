#!/usr/bin/env bash
# Waits for the newest run of a branch and prints its results.
#   tests/ci_summary.sh <branch>
set -euo pipefail
R=Mdmamunhossen69/WildLand-Survival
sha=$(git rev-parse HEAD)
id=""
for _ in $(seq 1 20); do
  id=$(gh run list -R "$R" --branch "$1" --limit 5 --json databaseId,headSha \
    -q ".[] | select(.headSha==\"$sha\") | .databaseId" | head -1)
  [ -n "$id" ] && break
  sleep 6
done
[ -n "$id" ] || { echo "no run found for $sha"; exit 1; }
for _ in $(seq 1 34); do
  state=$(gh run view "$id" -R "$R" --json status,conclusion -q '.status+" "+(.conclusion//"")')
  case "$state" in completed*) break ;; esac
  sleep 15
done
echo "run $id: $state"
log=$(gh run view "$id" -R "$R" --log | grep -v '36;1m' | cut -f1,3- \
  | sed -E 's/\xEF\xBB\xBF//; s/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z //')
printf 'passed checks: %s\n' "$(grep -c 'PASS  ' <<<"$log" || true)"
grep -E 'FAIL  |failure\(s\)|check done|CLIPPED|MEMORY |HUD |SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR:|##\[error\]|      (world|build steps|trees|note)' <<<"$log" | head -40 || true
