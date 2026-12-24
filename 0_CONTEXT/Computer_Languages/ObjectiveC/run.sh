#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "🧠 Running Objective-C Active Inference implementation..."
cd "$SCRIPT_DIR"
if [ "$(uname)" = "Darwin" ]; then
    clang -fno-objc-arc -framework Foundation -o active_inference active_inference.m -lm
elif command -v gnustep-config &> /dev/null && command -v clang &> /dev/null; then
    # GNUstep provides Foundation outside macOS.
    # The Objective-C runtime headers may come with GCC.
    RUNTIME="$(dirname "$(gcc -print-file-name=libobjc.so)")"
    clang $(gnustep-config --objc-flags) -MF /dev/null -I"$RUNTIME/include" \
        -o active_inference active_inference.m \
        -L"$RUNTIME" $(gnustep-config --base-libs) -lm
else
    echo "❌ Needs the Xcode Command Line Tools, or clang and GNUstep Base (libgnustep-base-dev)."
    exit 1
fi
./active_inference
