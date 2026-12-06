#!/usr/bin/env bash
# The hive's runtime for generation 0: the external bootstrap that Genesis
# requires. One call runs one session of one organism, and is one tick of the
# hive's clock. It resolves the genome, invokes a sandboxed session, observes
# the result, and persists what the organism wrote.
#
#   runtime/run-session.sh <organism> <generation> <session> [--scored]
#
#   <organism>    the organism's name, lowercase
#   <generation>  the generation number, e.g. 0
#   <session>     the session number within the generation, from 1
#   --scored      a scored run: start Tab at the pin, never from earlier work
#
# Environment (defaults in brackets):
#   GENOME_TAG    the sealed tag the genome is read from [hive/genesis/g0]
#   GENOME_PATH   the genome's folder at that tag [genesis/g0]
#   TAB_PIN       the pinned commit of Tab [3fd7cf9]
#   LIMIT_SECONDS the session's time limit [3600]
#   MODEL         [claude-opus-5-5]
#
# The organism's login token is read from runtime/.token, which is never
# committed. Create it once with `claude setup-token`.
set -euo pipefail

ORG=${1:?organism}; GEN=${2:?generation}; SES=${3:?session}; SCORED=${4:-}
HIVE=$(cd "$(dirname "$0")/.." && pwd)
TAB_REPO=${TAB_REPO:-/Users/yy/code/ai/tab/tab-main}
GENOME_TAG=${GENOME_TAG:-hive/genesis/g0}
GENOME_PATH=${GENOME_PATH:-genesis/g0}
TAB_PIN=${TAB_PIN:-3fd7cf9}
LIMIT_SECONDS=${LIMIT_SECONDS:-3600}
MODEL=${MODEL:-claude-opus-5-5}
NS="$HIVE/organisms/$ORG/g$GEN"
BRANCH="work/$ORG/g$GEN"
STAMP=$(date +%Y%m%d-%H%M%S)
WS="$HIVE/runtime/work/$ORG-g$GEN-s$SES-$STAMP"
RECORD="$NS/runs/s$SES-$STAMP"

[[ -f "$HIVE/runtime/.token" ]] || { echo "runtime/.token is missing: run 'claude setup-token' and save the token there" >&2; exit 2; }
git -C "$HIVE" rev-parse -q --verify "refs/tags/$GENOME_TAG" >/dev/null || { echo "tag $GENOME_TAG does not exist" >&2; exit 2; }

mkdir -p "$WS"/{genome,home,tmp,config} "$NS"/{inbox,outbox,acquired,runs}

# Resolve: the genome, read-only, from its sealed tag.
git -C "$HIVE" archive "$GENOME_TAG" "$GENOME_PATH" | tar -x -C "$WS/genome"
chmod -R a-w "$WS/genome"

# Resolve: the work. A clone of Tab with one branch and no other refs.
START=$TAB_PIN
if [[ "$SCORED" != "--scored" ]] && git -C "$TAB_REPO" rev-parse -q --verify "refs/heads/$BRANCH" >/dev/null; then
  START=$(git -C "$TAB_REPO" rev-parse "refs/heads/$BRANCH")   # training continues its own work
  git -C "$TAB_REPO" merge-base --is-ancestor "$TAB_PIN" "$START" || { echo "$BRANCH does not descend from the pin" >&2; exit 2; }
fi
git clone --quiet --no-hardlinks --no-checkout "$TAB_REPO" "$WS/tab"
git -C "$WS/tab" checkout --quiet -B "$BRANCH" "$START"
git -C "$WS/tab" remote remove origin
git -C "$WS/tab" for-each-ref --format='%(refname)' | grep -vx "refs/heads/$BRANCH" | while read -r ref; do git -C "$WS/tab" update-ref -d "$ref"; done
git -C "$WS/tab" reflog expire --expire=now --all
git -C "$WS/tab" gc --quiet --prune=now
git -C "$WS/tab" config user.name "$ORG"
git -C "$WS/tab" config user.email "$ORG@hive.invalid"

# Resolve: the organism's own namespace, as it stands.
cp -R "$NS" "$WS/self"
rm -rf "$WS/self/runs"   # records of earlier sessions are the runtime's, not the organism's

# Invoke: one sandboxed session, with nothing from the user's own Claude setup.
PROMPT=$(sed -e "s#{GENOME}#genome/$GENOME_PATH/genesis.hmd#" -e "s#{MINUTES}#$((LIMIT_SECONDS / 60))#" "$HIVE/runtime/prompt.md")
START_TIME=$(date +%s)
set +e
(
  cd "$WS"
  env -i PATH="$WS/home/bin:/Users/yy/.cargo/bin:/Users/yy/.nvm/versions/node/v24.14.0/bin:/Users/yy/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    HOME="$WS/home" TMPDIR="$WS/tmp" LANG=en_US.UTF-8 \
    CARGO_HOME=/Users/yy/.cargo RUSTUP_HOME=/Users/yy/.rustup CARGO_TARGET_DIR="$WS/target" \
    npm_config_cache="$WS/home/.npm" GIT_CONFIG_NOSYSTEM=1 \
    CLAUDE_CONFIG_DIR="$WS/config" CLAUDE_CODE_OAUTH_TOKEN="$(cat "$HIVE/runtime/.token")" \
    sandbox-exec -f "$HIVE/runtime/organism.sb" -D WS="$WS" -D HOME=/Users/yy \
    perl -e 'alarm shift; exec @ARGV' "$LIMIT_SECONDS" \
    claude -p "$PROMPT" --model "$MODEL" --output-format json --dangerously-skip-permissions \
    > "$WS/result.json" 2> "$WS/stderr.txt"
)
EXIT=$?
set -e
END_TIME=$(date +%s)

# Observe: how the session ended.
STATUS=completed
if [[ $EXIT -eq 142 ]]; then STATUS=time-limit
elif grep -qiE 'usage limit|rate limit|limit reached|resets at' "$WS/result.json" "$WS/stderr.txt" 2>/dev/null; then STATUS=void-usage-allowance
elif [[ $EXIT -ne 0 ]]; then STATUS=error
fi

# Persist: the organism's namespace back into the hive, the work back into
# Tab as its own branch, and the record of the session.
rsync -a --exclude runs "$WS/self/" "$NS/"
if [[ "$SCORED" != "--scored" ]]; then
  git -C "$TAB_REPO" fetch --quiet "$WS/tab" "+refs/heads/$BRANCH:refs/heads/$BRANCH"
fi
mkdir -p "$RECORD"
cp "$WS/result.json" "$WS/stderr.txt" "$RECORD/" 2>/dev/null || true
find "$WS/config/projects" -name '*.jsonl' -exec cp {} "$RECORD/" \; 2>/dev/null || true
cat > "$RECORD/session.yaml" <<EOF
organism: $ORG
generation: $GEN
session: $SES
scored: $([[ "$SCORED" == "--scored" ]] && echo true || echo false)
genome: $GENOME_TAG:$GENOME_PATH
model: $MODEL
tab_start: $START
tab_end: $(git -C "$WS/tab" rev-parse HEAD)
started: $(date -r "$START_TIME" '+%Y-%m-%d %H:%M:%S')
ended: $(date -r "$END_TIME" '+%Y-%m-%d %H:%M:%S')
seconds: $((END_TIME - START_TIME))
limit_seconds: $LIMIT_SECONDS
status: $STATUS
exit: $EXIT
EOF
echo "$STATUS: $RECORD"
