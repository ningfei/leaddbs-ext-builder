#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <binary> [max_glibc_version] [--allow-gui]" >&2
  exit 1
fi

BIN="$1"
MAX_GLIBC="${2:-2.28}"
MODE="${3:-}"

if [ ! -f "$BIN" ]; then
  echo "ERROR: Binary not found: $BIN" >&2
  exit 1
fi

echo "=== Checking Linux binary: $BIN (max GLIBC: $MAX_GLIBC, mode: ${MODE:-cli}) ==="
file "$BIN"

LDD_OUT="$(ldd "$BIN")"
echo "$LDD_OUT"

if grep -q "not found" <<< "$LDD_OUT"; then
  echo "ERROR: Unresolved dynamic libraries ('not found') in $BIN:" >&2
  grep "not found" <<< "$LDD_OUT" >&2
  exit 1
fi

# Allowed direct DT_NEEDED system libraries only (no libstdc++, no libgcc_s, no libxcb-cursor, no Qt/HDF5/MATIO/CUDA .so)
if [ "$MODE" = "--allow-gui" ]; then
  ALLOWED_REGEX='^(ld-linux-x86-64\.so|libc\.so|libm\.so|libpthread\.so|libdl\.so|librt\.so|libutil\.so|libresolv\.so|libGL\.so|libGLX\.so|libOpenGL\.so|libGLU\.so|libGLdispatch\.so|libEGL\.so|libdrm\.so|libgbm\.so|libwayland-(client|server|cursor|egl)\.so|libX11\.so|libX11-xcb\.so|libXext\.so|libXrender\.so|libXi\.so|libXau\.so|libXdmcp\.so|libXcursor\.so|libXfixes\.so|libXrandr\.so|libSM\.so|libICE\.so|libuuid\.so|libxcb\.so|libxcb-(render|shape|xfixes|shm|util|composite|damage|dpms|dri2|dri3|ewmh|glx|icccm|image|keysyms|present|randr|record|render-util|res|screensaver|sync|xf86dri|xinerama|xinput|xkb|xtest|xv|xvmc)\.so|libxkbcommon.*\.so|libfontconfig\.so|libfreetype\.so|libexpat\.so|libz\.so|libbz2\.so|liblzma\.so|libpng16\.so|libglib-2\.0\.so|libgthread-2\.0\.so|libgobject-2\.0\.so|libgio-2\.0\.so|libgmodule-2\.0\.so|libgssapi_krb5\.so)'
else
  ALLOWED_REGEX='^(ld-linux-x86-64\.so|libc\.so|libm\.so|libpthread\.so|libdl\.so|librt\.so|libutil\.so|libresolv\.so)'
fi

DYN_OUT="$(readelf -d "$BIN")"
NEEDED_LIBS="$(echo "$DYN_OUT" | awk '/\(NEEDED\)/ {gsub(/\[|\]/, "", $5); print $5}')"
echo "=== Direct DT_NEEDED entries ==="
echo "$NEEDED_LIBS"

BAD_LIBS=""
while IFS= read -r base; do
  [ -z "$base" ] && continue
  if ! [[ "$base" =~ $ALLOWED_REGEX ]]; then
    BAD_LIBS+="  $base"$'\n'
  fi
done <<< "$NEEDED_LIBS"

if [ -n "$BAD_LIBS" ]; then
  echo "ERROR: Disallowed direct DT_NEEDED dependencies found in $BIN:" >&2
  echo "$BAD_LIBS" >&2
  exit 1
fi

VER_OUT="$(readelf -V "$BIN")"
if grep -Eq 'GLIBCXX_|CXXABI_' <<< "$VER_OUT"; then
  echo "ERROR: External C++ runtime symbol versions found in $BIN (libstdc++ not statically linked):" >&2
  grep -E 'GLIBCXX_|CXXABI_' <<< "$VER_OUT" >&2
  exit 1
fi

# Check maximum required GLIBC symbol version
GLIBC_VERS="$(grep -oE 'GLIBC_[0-9]+\.[0-9]+(\.[0-9]+)?' <<< "$VER_OUT" | sed 's/GLIBC_//' | sort -uV || true)"
if [ -n "$GLIBC_VERS" ]; then
  HIGHEST="$(echo "$GLIBC_VERS" | tail -n 1)"
  echo "Highest GLIBC version required: $HIGHEST"
  HIGHER="$(printf '%s\n%s\n' "$MAX_GLIBC" "$HIGHEST" | sort -V | tail -n 1)"
  if [ "$HIGHER" != "$MAX_GLIBC" ]; then
    echo "ERROR: $BIN requires GLIBC_$HIGHEST which exceeds max allowed GLIBC_$MAX_GLIBC" >&2
    exit 1
  fi
fi

echo "OK: $BIN passed Linux static dependency & GLIBC check."
