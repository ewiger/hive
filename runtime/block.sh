#!/usr/bin/env bash
# One block of the hive's clock: one session of one organism, one
# generation. The harness is a dumb bootstrap: it renders the organism's own
# Session gene, runs it for the block, then seals the generation and lays
# down its successor.
#
#   runtime/block.sh <organism> <generation> <task>
#
# Generation 0 of an organism reads its genome from the tag hive/genesis/g0;
# generation N > 0 reads it from <organism>/g<N>/. The successor, written by
# the session to next/, becomes <organism>/g<N+1>/. Without one, the
# successor inherits unchanged: an empty mutation, recorded as one.
set -euo pipefail

ORG=${1:?organism}; GEN=${2:?generation}; TASK=${3:?task}
HIVE=$(cd "$(dirname "$0")/.." && pwd)
TAB_REPO=${TAB_REPO:-/Users/yy/code/ai/tab/tab-main}
TAB_BASE=${TAB_BASE:-feat/hive}
BLOCK_SECONDS=${BLOCK_SECONDS:-600}
MODEL=${MODEL:-claude-opus-5-5}
T0=$(date +%s)
STAMP=$(date +%Y%m%d-%H%M%S)
NS="$HIVE/$ORG/g$GEN"
NEXT_NS="$HIVE/$ORG/g$((GEN + 1))"
BRANCH="work/$ORG"
WS="$HIVE/runtime/work/$ORG-g$GEN-$STAMP"
CACHE="$HIVE/runtime/cache"
RECORD="$NS/runs/$STAMP"
TAG="hive/$ORG/g$GEN"

git -C "$HIVE" rev-parse -q --verify "refs/tags/$TAG" >/dev/null && { echo "$TAG is already sealed" >&2; exit 2; }
mkdir -p "$WS"/{genome,next,tmp,home} "$NS/acquired" "$CACHE"

# The genome: generation 0 from Genesis's tag, later ones from their folder.
if [[ "$GEN" == 0 ]]; then
  git -C "$HIVE" archive hive/genesis/g0 genesis/g0 | tar -x -C "$WS/tmp"
  cp -R "$WS/tmp/genesis/g0/." "$WS/genome/"; rm -rf "$WS/tmp/genesis"
else
  rsync -a --exclude acquired --exclude runs "$NS/" "$WS/genome/"
fi
chmod -R a-w "$WS/genome"
if [[ -f "$WS/genome/genome.hmd" ]]; then NUCLEUS=genome/genome.hmd; else NUCLEUS=genome/genesis.hmd; fi

# What it learned so far in this generation, writable.
mkdir -p "$WS/self"; cp -R "$NS/acquired" "$WS/self/acquired"

# The work: Tab, on the organism's own branch.
if git -C "$TAB_REPO" rev-parse -q --verify "refs/heads/$BRANCH" >/dev/null; then START=$BRANCH; else START=$TAB_BASE; fi
git clone --quiet --no-hardlinks --branch "$START" "$TAB_REPO" "$WS/tab"
git -C "$WS/tab" checkout --quiet -B "$BRANCH"
git -C "$WS/tab" remote remove origin
git -C "$WS/tab" config user.name "$ORG"; git -C "$WS/tab" config user.email "$ORG@hive.invalid"
[[ -d "$CACHE/$ORG-target" ]] || cp -Rc "$TAB_REPO/target" "$CACHE/$ORG-target"   # an APFS clone: instant
[[ -d "$CACHE/cargo-home" ]] || { mkdir -p "$CACHE/cargo-home"; cp -Rc "$HOME/.cargo/registry" "$CACHE/cargo-home/" 2>/dev/null || true; }

# The session: the organism's own Session gene, rendered.
ELAPSED=$(( $(date +%s) - T0 ))
LIMIT=$(( BLOCK_SECONDS - ELAPSED - 45 ))   # 45 s kept for sealing
PROMPT=$(sed -e "s#{GENOME}#$NUCLEUS#g" -e "s#{MINUTES}#$((LIMIT / 60))#g" -e "s#{TASK}#$TASK#g" "$WS/genome/runtime/session.md")
set +e
( cd "$WS"
  env -i PATH="/Users/yy/.cargo/bin:/Users/yy/.nvm/versions/node/v24.14.0/bin:/Users/yy/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    HOME=/Users/yy USER=yy TMPDIR="$WS/tmp" CLAUDE_CODE_TMPDIR="$WS/tmp" LANG=en_US.UTF-8 \
    CARGO_HOME="$CACHE/cargo-home" RUSTUP_HOME=/Users/yy/.rustup CARGO_TARGET_DIR="$CACHE/$ORG-target" \
    npm_config_cache="$CACHE/npm" GIT_CONFIG_GLOBAL="$WS/home/.gitconfig" \
    perl -e '
      my ($limit, @cmd) = @ARGV;
      my $pid = fork();
      if ($pid == 0) { setpgrp(0, 0); exec @cmd or exit 127; }
      local $SIG{ALRM} = sub { kill "TERM", -$pid; sleep 5; kill "KILL", -$pid; exit 142; };
      alarm $limit; waitpid($pid, 0); exit($? >> 8);
    ' "$LIMIT" \
    sandbox-exec -f "$HIVE/runtime/organism.sb" -D WS="$WS" -D HOME=/Users/yy -D CACHE="$CACHE" \
    claude -p "$PROMPT" --model "$MODEL" --output-format stream-json --verbose \
      --no-session-persistence --dangerously-skip-permissions \
    < /dev/null > "$WS/stream.jsonl" 2> "$WS/stderr.txt" )
EXIT=$?
set -e
grep '"type":"result"' "$WS/stream.jsonl" | tail -1 > "$WS/result.json" || true

STATUS=completed
if [[ $EXIT -eq 142 ]]; then STATUS=block-ended
elif grep -q '"is_error":true' "$WS/result.json" && grep -qiE 'usage limit|rate.?limit|limit reached' "$WS/result.json"; then STATUS=void-usage-allowance
elif [[ $EXIT -ne 0 ]]; then STATUS=error
fi

# The work lives on in Tab, on the organism's branch.
git -C "$TAB_REPO" fetch --quiet "$WS/tab" "+refs/heads/$BRANCH:refs/heads/$BRANCH"

# What it learned, and the record of the block.
rsync -a "$WS/self/acquired/" "$NS/acquired/"
mkdir -p "$RECORD"
cp "$WS/stream.jsonl" "$WS/result.json" "$WS/stderr.txt" "$RECORD/" 2>/dev/null || true

# The successor: written by the session, or inherited unchanged.
if [[ "$STATUS" == void-usage-allowance ]]; then
  SUCCESSOR=none
elif [[ -n "$(ls -A "$WS/next" 2>/dev/null)" ]]; then
  SUCCESSOR=written; mkdir -p "$NEXT_NS"; rsync -a --exclude acquired --exclude runs "$WS/next/" "$NEXT_NS/"
else
  SUCCESSOR=inherited-unchanged; mkdir -p "$NEXT_NS"; rsync -a "$WS/genome/" "$NEXT_NS/"
fi
if [[ -d "$NEXT_NS" ]]; then
  chmod -R u+w "$NEXT_NS"
  find "$NEXT_NS" -name '*.hmd' | while read -r f; do   # every card's uri is its path
    rel=${f#"$HIVE/"}; uri="hive/${rel%.hmd}"
    if head -1 "$f" | grep -qx -- '---'; then
      if grep -q '^uri:' "$f"; then sed -i '' "s#^uri: .*#uri: $uri#" "$f"; else sed -i '' "1a\\
uri: $uri
" "$f"; fi
    fi
  done
fi

cat > "$RECORD/block.yaml" <<EOF
organism: $ORG
generation: $GEN
block: $STAMP
task: "$TASK"
model: $MODEL
tab_branch: $BRANCH
tab_head: $(git -C "$WS/tab" rev-parse --short HEAD)
seconds: $(( $(date +%s) - T0 ))
session_limit_seconds: $LIMIT
status: $STATUS
successor: $SUCCESSOR
EOF

# Seal: a void block is not sealed, and runs again.
if [[ "$STATUS" != void-usage-allowance ]]; then
  git -C "$HIVE" add "$ORG"
  git -C "$HIVE" commit -q -m "$ORG g$GEN: block $STAMP, $STATUS, successor $SUCCESSOR"
  git -C "$HIVE" tag "$TAG"
fi
chmod -R u+w "$WS"; rm -rf "$WS"
echo "$ORG g$GEN $STATUS successor=$SUCCESSOR $RECORD"
