#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <binary> <expected_arch> [expected_minos]" >&2
  exit 1
fi

BIN="$1"
EXPECTED_ARCH="$2"
EXPECTED_MINOS="${3:-11.0}"

if [ ! -f "$BIN" ]; then
  echo "ERROR: Binary not found: $BIN" >&2
  exit 1
fi

echo "=== Checking macOS binary: $BIN (arch=$EXPECTED_ARCH, minos=$EXPECTED_MINOS) ==="
file "$BIN"

ACTUAL_ARCH="$(lipo -archs "$BIN")"
if [ "$ACTUAL_ARCH" != "$EXPECTED_ARCH" ]; then
  echo "ERROR: Expected arch '$EXPECTED_ARCH', got '$ACTUAL_ARCH'" >&2
  exit 1
fi

DEPS="$(otool -L "$BIN" | tail -n +2 | awk '{print $1}')"
echo "$DEPS"

BAD_DEPS=""
while IFS= read -r dep; do
  [ -z "$dep" ] && continue
  if [[ "$dep" != /usr/lib/* && "$dep" != /System/Library/Frameworks/* ]]; then
    BAD_DEPS+="$dep"$'\n'
  fi
done <<< "$DEPS"

if [ -n "$BAD_DEPS" ]; then
  echo "ERROR: Disallowed non-system dylib dependencies found in $BIN:" >&2
  echo "$BAD_DEPS" >&2
  exit 1
fi

MINOS="$(otool -l "$BIN" | awk '/LC_BUILD_VERSION/{f=1} f && /minos/{print $2; exit}')"
echo "minos: ${MINOS:-unknown}"
if [ -n "$MINOS" ]; then
  HIGHER="$(printf '%s\n%s\n' "$EXPECTED_MINOS" "$MINOS" | sort -V | tail -n 1)"
  if [ "$HIGHER" != "$EXPECTED_MINOS" ]; then
    echo "ERROR: $BIN minos ($MINOS) exceeds expected $EXPECTED_MINOS" >&2
    exit 1
  fi
fi

echo "OK: $BIN passed macOS arch, minos, and static dependency check."
