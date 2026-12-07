#!/usr/bin/env bash
#
# Build ZakaKey.dylib (iOS arm64)
#
# Works on macOS (Xcode) OR on Linux (clang + iOS SDK + ld64.lld).
# On Linux, point IOS_SDK at an extracted iPhoneOS SDK:
#   IOS_SDK=/opt/iPhoneOS16.5.sdk ./build.sh
#
set -euo pipefail

cd "$(dirname "$0")"

# ---- configuration -------------------------------------------------------
KEYS_URL="${ZAKAKEY_URL:-}"
OUT="ZakaKey.dylib"
MIN_IOS="${MIN_IOS:-13.0}"

if [ -z "$KEYS_URL" ] || [ "$KEYS_URL" = "USER/REPO" ]; then
  KEYS_URL="https://raw.githubusercontent.com/USER/REPO/main/docs/data/keys.json"
  echo "⚠️  ZAKAKEY_URL not set — using a placeholder."
  echo "    The dylib will build but will NOT be able to verify any key."
fi

echo "→ keys.json : $KEYS_URL"
echo "→ min iOS   : $MIN_IOS"

# ---- toolchain -----------------------------------------------------------
if command -v xcrun >/dev/null 2>&1 && [ -z "${IOS_SDK:-}" ]; then
  SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
  echo "→ host      : macOS (Xcode)"
else
  SDK="${IOS_SDK:-}"
  if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
    echo "❌ IOS_SDK is not set or does not exist: '$SDK'"
    echo "   On Linux:  IOS_SDK=/path/to/iPhoneOS16.5.sdk ./build.sh"
    exit 1
  fi
  echo "→ host      : Linux (cross-compiling)"
fi
echo "→ SDK       : $SDK"
echo "→ clang     : $(clang --version | head -1)"

LINKER_FLAGS=()
if [ -n "${IOS_LINKER:-}" ]; then
  LINKER_FLAGS=(-fuse-ld="$IOS_LINKER")
elif command -v ld64.lld >/dev/null 2>&1; then
  LINKER_FLAGS=(-fuse-ld=lld)
fi

COMMON_FLAGS=(
  -target arm64-apple-ios"$MIN_IOS"
  -isysroot "$SDK"
  -dynamiclib
  -fobjc-arc
  -O2
  -fvisibility=default
  -framework Foundation
  -framework UIKit
  -framework QuartzCore
  -framework CoreGraphics
  -framework CoreFoundation
  -Wl,-install_name,@executable_path/Frameworks/ZakaKey.dylib
  -DZAKAKEY_URL="\"$KEYS_URL\""
  -DZAKAKEY_ACCEPT_ANY_CODE=0
  "${LINKER_FLAGS[@]}"
)

SRC=(ZakaKey.m ZakaKeyUI.m ZakaKeyAccount.m)

echo "→ compiling (arm64)…"
clang "${COMMON_FLAGS[@]}" -o "$OUT" "${SRC[@]}"

# ---- sign (optional; re-signing the IPA later also works) -----------------
if command -v ldid >/dev/null 2>&1; then
  echo "→ signing (ldid)…"
  ldid -S "$OUT"
else
  echo "⚠️  ldid not found — leaving the dylib unsigned (ESign / Sideloadly re-sign it)."
fi

echo "→ stripping local symbols…"
strip -x "$OUT" 2>/dev/null || true

echo ""
echo "✅ done: $(pwd)/$OUT"
ls -lh "$OUT"
echo ""
echo "Verify the embedded URL:"
strings "$OUT" | grep -m1 'keys.json' || echo "  (not found — check ZAKAKEY_URL)"

cat <<'EOF'

Next steps
──────────
1. Copy ZakaKey.dylib into Payload/YourApp.app/Frameworks/
2. Add a load command to the mach-o binary:
     insert_dylib --inplace --weak @executable_path/Frameworks/ZakaKey.dylib <AppBinary>
   or:
     optool install -c load -p @executable_path/Frameworks/ZakaKey.dylib -t <AppBinary>
3. Re-sign the whole bundle / repackage the IPA.
EOF
