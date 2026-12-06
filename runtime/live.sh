#!/usr/bin/env bash
# Life: block after block, one at a time. A void block runs again; every
# other block seals its generation and its successor lives the next.
#
#   runtime/live.sh <organism> <blocks> <task>
set -uo pipefail
ORG=${1:?organism}; BLOCKS=${2:?blocks}; TASK=${3:?task}
HIVE=$(cd "$(dirname "$0")/.." && pwd)
done=0
while (( done < BLOCKS )); do
  GEN=0
  while git -C "$HIVE" rev-parse -q --verify "refs/tags/hive/$ORG/g$GEN" >/dev/null; do GEN=$((GEN + 1)); done
  out=$("$HIVE/runtime/block.sh" "$ORG" "$GEN" "$TASK") || { echo "block failed: $out" >&2; exit 1; }
  echo "$(date '+%H:%M') $out"
  if [[ "$out" == *void-usage-allowance* ]]; then sleep 900; else done=$((done + 1)); fi
done
