#!/usr/bin/env bash
# Apply Lead-DBS patches onto upstream frankyeh/TIPL or frankyeh/DSI-Studio
# using 3-way Git merge (--full-index ancestor blob lookup).
# Works identically on macOS, Linux containers, and Windows Git Bash.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILDER_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

TARGET=""
REPO_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --target)
      TARGET="$2"
      shift 2
      ;;
    --dir)
      REPO_DIR="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $(basename "$0") --target <tipl|dsistudio> --dir <checkout_path>"
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$TARGET" ] || [ -z "$REPO_DIR" ]; then
  echo "ERROR: Both --target <tipl|dsistudio> and --dir <checkout_path> are required." >&2
  exit 1
fi

case "$TARGET" in
  tipl|dsistudio) ;;
  *)
    echo "ERROR: Unsupported target '$TARGET' (expected 'tipl' or 'dsistudio')." >&2
    exit 1
    ;;
esac

if [ ! -d "$REPO_DIR/.git" ]; then
  echo "ERROR: '$REPO_DIR' is not a Git repository." >&2
  exit 1
fi

PATCH_DIR="$BUILDER_ROOT/patches/$TARGET"
if [ ! -d "$PATCH_DIR" ]; then
  echo "ERROR: Patch directory not found: $PATCH_DIR" >&2
  exit 1
fi

# Configure neutral repo-local identity and LF line endings so git am works identically on Windows
git -C "$REPO_DIR" config user.name "Lead-DBS Builder"
git -C "$REPO_DIR" config user.email "noreply@github.com"
git -C "$REPO_DIR" config commit.gpgsign false
if [ "$(git -C "$REPO_DIR" config --bool --get core.autocrlf 2>/dev/null || echo false)" = "true" ]; then
  git -C "$REPO_DIR" config core.autocrlf false
  git -C "$REPO_DIR" read-tree --empty
  git -C "$REPO_DIR" reset --hard -q HEAD
fi

shopt -s nullglob
PATCHES=("$PATCH_DIR"/*.patch)
shopt -u nullglob

if [ "${#PATCHES[@]}" -eq 0 ]; then
  echo "No .patch files found in $PATCH_DIR"
else
  for p in "${PATCHES[@]}"; do
    pname="$(basename "$p")"
    echo "Applying [$TARGET] $pname (3-way merge)..."
    if ! tr -d '\r' < "$p" | git -C "$REPO_DIR" am --3way --no-gpg-sign; then
      echo "" >&2
      echo "ERROR: Failed to apply patch [$TARGET] $pname cleanly!" >&2
      git -C "$REPO_DIR" status -s >&2 || true
      git -C "$REPO_DIR" am --abort >/dev/null 2>&1 || true
      exit 1
    fi
  done
fi

if [ "$TARGET" = "dsistudio" ]; then
  echo "Installing CMakeLists.txt into $REPO_DIR/CMakeLists.txt..."
  cp "$PATCH_DIR/CMakeLists.txt" "$REPO_DIR/CMakeLists.txt"

  # Idempotent cleanup for upstream stray trailing quote in cuda/reg_linear.cu (#include "reg.hpp"")
  if [ -f "$REPO_DIR/cuda/reg_linear.cu" ]; then
    sed -e 's/#include "reg\.hpp""/#include "reg.hpp"/' "$REPO_DIR/cuda/reg_linear.cu" > "$REPO_DIR/cuda/reg_linear.cu.tmp"
    mv "$REPO_DIR/cuda/reg_linear.cu.tmp" "$REPO_DIR/cuda/reg_linear.cu"
  fi
fi

echo "=== [$TARGET] All patches applied cleanly ==="
