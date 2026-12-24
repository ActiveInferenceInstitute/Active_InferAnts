#!/bin/bash

# Active Inference Haskell Implementation Runner

set -e

echo "λ Haskell Active Inference Demo"
echo "==============================="

# Only the base library is needed, so the compiler alone is enough.
if ! command -v ghc &> /dev/null; then
    echo "❌ Error: GHC not found"
    echo "Please install GHC from: https://www.haskell.org/ghcup/"
    exit 1
fi

echo "✅ GHC found: $(ghc --version)"

echo "🔨 Building Haskell implementation..."
mkdir -p build
ghc -O -isrc -outputdir build -o build/active-inference-demo app/Main.hs

echo "🚀 Running Haskell active inference simulation..."
./build/active-inference-demo

echo ""
echo "✅ Haskell simulation completed successfully!"
