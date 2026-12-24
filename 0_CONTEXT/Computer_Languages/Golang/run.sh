#!/bin/bash

# Active Inference Go Implementation Runner

set -e

echo "🐹 Go Active Inference Demo"
echo "==========================="

# Check if Go is installed
if ! command -v go &> /dev/null; then
    echo "❌ Error: Go not found"
    echo "Please install Go from: https://golang.org/dl/"
    exit 1
fi

echo "✅ Go found: $(go version)"

# Each file is a separate program
for program in GoLang_FreeEnergy.go GoLang_Agent.go GoLang_Thing.go; do
    echo "🚀 Building and running $program..."
    go run "$program"
done

echo ""
echo "✅ Go simulation completed successfully!"
