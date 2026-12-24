#!/bin/bash

# Active Inference Kotlin Implementation Runner

set -e

echo "🎯 Kotlin Active Inference Demo"
echo "==============================="

if ! command -v java &> /dev/null; then
    echo "❌ Error: Java not found"
    echo "Please install Java with: sudo apt-get install default-jre"
    exit 1
fi

# The sources need only the standard library, so the compiler alone is enough.
if command -v kotlinc &> /dev/null; then
    mkdir -p build
    kotlinc src/main/kotlin/com/activeinference/*.kt -include-runtime -d build/active-inference.jar
    java -jar build/active-inference.jar
elif command -v gradle &> /dev/null; then
    gradle run
else
    echo "❌ Error: neither kotlinc nor Gradle found"
    echo "Please install Kotlin from: https://kotlinlang.org/docs/command-line.html"
    exit 1
fi

echo ""
echo "✅ Kotlin simulation completed successfully!"
