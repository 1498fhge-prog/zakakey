#!/usr/bin/env bash
#
# Build ZakaKey.dylib for iOS (arm64 + arm64e)
# Requires: macOS + Xcode (or a macOS runner on GitHub Actions) + ldid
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
  echo "    Set it like:"
  echo "    ZAKAKEY_URL='https://raw.githubusercontent.com/<user>/<repo>/main/docs/data/keys.json' ./build.sh"
fi

echo "→ keys.json : $KEYS_URL"
echo "→ min iOS   : $MIN_IOS"

# ---- toolchain -----------------------------------------------------------
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
echo "→ SDK       : $SDK"

COMMON_FLAGS=(
  -miphoneos-version-min="$MIN_IOS"
  -isysroot "$SDK"
  -dynamiclib
  -fobjc-arc
  -O2
  -fvisibility=default
  -framework Foundation
  -framework UIKit
  -framework QuartzCore
  -DZAKAKEY_URL="\"$KEYS_URL\""
)

SRC=(ZakaKey.m ZakaKeyUI.m)

echo "→ compiling (arm64 + arm64e)…"
if ! clang -arch arm64 -arch arm64e "${COMMON_FLAGS[@]}" -o "$OUT" "${SRC[@]}" 2>/tmp/zk_build_err; then
  echo "   arm64e slice failed, retrying arm64 only…"
  cat /tmp/zk_build_err
  clang -arch arm64 "${COMMON_FLAGS[@]}" -o "$OUT" "${SRC[@]}"
fi

# ---- sign ----------------------------------------------------------------
if command -v ldid >/dev/null 2>&1; then
  echo "→ signing (ldid)…"
  ldid -S "$OUT"
else
  echo "⚠️  ldid not found — leaving the dylib unsigned (fine for jailbreak / ESign)."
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
