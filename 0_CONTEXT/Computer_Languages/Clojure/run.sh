#!/bin/bash

# Active Inference Clojure Implementation Runner

set -e

echo "🌟 Clojure Active Inference Demo"
echo "==============================="

# Check if Java is installed
if ! command -v java &> /dev/null; then
    echo "❌ Error: Java not found"
    echo "Please install Java with: sudo apt-get install default-jre"
    exit 1
fi

echo "✅ Java found: $(java --version | head -1)"

# Leiningen downloads the Clojure version in project.clj; an installed
# clojure command runs the same file without a download.
echo "🚀 Running Clojure active inference simulation..."
if command -v clojure &> /dev/null; then
    clojure -e '(load-file "src/active_inference/core.clj") (active-inference.core/-main)'
elif command -v lein &> /dev/null; then
    lein run
else
    echo "❌ Error: neither clojure nor Leiningen found"
    echo "Please install Clojure from: https://clojure.org/guides/install_clojure"
    exit 1
fi

echo ""
echo "✅ Clojure simulation completed successfully!"
