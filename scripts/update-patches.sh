#!/usr/bin/env bash
# Helper to rebase/resolve patches against latest upstream frankyeh/TIPL & frankyeh/DSI-Studio
# and re-export --full-index patch files into patches/.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILDER_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORK_DIR="${WORK_DIR:-${TMPDIR:-/tmp}/dsistudio-patch-workbench}"
MODE="prepare"
TARGET="all"

while [ $# -gt 0 ]; do
  case "$1" in
    --export)
      MODE="export"
      shift
      ;;
    --work-dir)
      WORK_DIR="$2"
      shift 2
      ;;
    tipl|dsistudio|all)
      TARGET="$1"
      shift
      ;;
    -h|--help)
      cat <<EOF
Usage:
  1) Test / rebase patches onto latest upstream (stops with 3-way conflict markers if needed):
     ./scripts/update-patches.sh [all|tipl|dsistudio] [--work-dir <dir>]

  2) After resolving any conflict (git add <file> && git am --continue), re-export patches:
     ./scripts/update-patches.sh --export [all|tipl|dsistudio] [--work-dir <dir>]
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

prepare_one() {
  local name="$1"
  local upstream_url="$2"
  local branch="$3"
  local dest="$WORK_DIR/$name"
  local patch_dir="$BUILDER_ROOT/patches/$name"

  echo "=== Preparing $name against latest $upstream_url ($branch) ==="
  if [ ! -d "$dest/.git" ]; then
    mkdir -p "$(dirname "$dest")"
    git clone --filter=blob:none --branch "$branch" "$upstream_url" "$dest"
  else
    git -C "$dest" am --abort >/dev/null 2>&1 || true
    git -C "$dest" rebase --abort >/dev/null 2>&1 || true
    git -C "$dest" fetch origin "$branch"
    git -C "$dest" checkout -B "$branch" "origin/$branch"
    git -C "$dest" clean -fd
  fi

  git -C "$dest" config commit.gpgsign false
  git -C "$dest" tag -f patch-base HEAD >/dev/null

  shopt -s nullglob
  local patches=("$patch_dir"/*.patch)
  shopt -u nullglob

  for p in "${patches[@]}"; do
    echo "Applying [$name] $(basename "$p") (3-way)..."
    if ! tr -d '\r' < "$p" | git -C "$dest" am --3way --no-gpg-sign; then
      cat <<EOF >&2

========================================================================
3-WAY MERGE CONFLICT in [$name]: $(basename "$p")
Working copy: $dest

How to inspect & resolve (with full 3-way context):
  1. Open conflicted file(s) in your IDE / editor, or inspect via:
       git -C "$dest" status
       git -C "$dest" diff
       git -C "$dest" am --show-current-patch=diff
  2. Edit and save the resolved file(s), then continue:
       git -C "$dest" add -u
       git -C "$dest" am --continue
  3. Once 'git am' finishes, export updated patches back:
       ./scripts/update-patches.sh --export $name --work-dir "$WORK_DIR"
========================================================================
EOF
      exit 1
    fi
  done

  echo "[$name] All ${#patches[@]} patch(es) rebased cleanly onto $(git -C "$dest" rev-parse --short patch-base)!"
}

export_one() {
  local name="$1"
  local dest="$WORK_DIR/$name"
  local patch_dir="$BUILDER_ROOT/patches/$name"

  if [ ! -d "$dest/.git" ]; then
    echo "ERROR: Workbench repo not found at $dest. Run without --export first." >&2
    exit 1
  fi
  if [ -d "$dest/.git/rebase-apply" ] || [ -d "$dest/.git/rebase-merge" ]; then
    echo "ERROR: Unfinished git am / rebase in $dest. Finish 'git am --continue' first." >&2
    exit 1
  fi

  local tmp_out
  tmp_out="$(mktemp -d)"
  git -C "$dest" format-patch \
    --full-index \
    --zero-commit \
    --no-numbered \
    --no-signature \
    --no-stat \
    -o "$tmp_out" \
    patch-base..HEAD >/dev/null

  rm -f "$patch_dir"/*.patch
  cp "$tmp_out"/*.patch "$patch_dir/"
  rm -rf "$tmp_out"

  echo "=== Exported patches to patches/$name/ ==="
  ls -1 "$patch_dir"/*.patch
}

if [ "$MODE" = "prepare" ]; then
  if [ "$TARGET" = "tipl" ] || [ "$TARGET" = "all" ]; then
    prepare_one "tipl" "https://github.com/frankyeh/TIPL.git" "master"
  fi
  if [ "$TARGET" = "dsistudio" ] || [ "$TARGET" = "all" ]; then
    prepare_one "dsistudio" "https://github.com/frankyeh/DSI-Studio.git" "master"
  fi
  echo ""
  echo "Done! To refresh patches/ with updated upstream blob indexes, run:"
  echo "  ./scripts/update-patches.sh --export $TARGET"
else
  if [ "$TARGET" = "tipl" ] || [ "$TARGET" = "all" ]; then
    export_one "tipl"
  fi
  if [ "$TARGET" = "dsistudio" ] || [ "$TARGET" = "all" ]; then
    export_one "dsistudio"
  fi
fi
