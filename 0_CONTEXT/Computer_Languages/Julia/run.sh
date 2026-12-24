#!/bin/bash

# Active Inference Julia Implementation Runner

set -e

echo "🔴 Julia Active Inference Demo"
echo "=============================="

# Check if Julia is installed
if ! command -v julia &> /dev/null; then
    echo "❌ Error: Julia not found"
    echo "Please install Julia from: https://julialang.org/downloads/"
    exit 1
fi

echo "✅ Julia found: $(julia --version)"

# Run the main implementation
echo "🚀 Running Julia active inference simulation..."
julia Julia_InferAnts.jl

# The other experiments need packages, such as RxInfer, that are not installed here
if [ "$1" = "--experiments" ]; then
    echo "🧠 Running the RxInfer experiment..."
    julia RxInfer_Agent_Model.jl
    echo "🏔️ Running the Mountain Car experiment..."
    (cd SideCar/MC_AI && julia run.jl)
fi

echo ""
echo "✅ Julia simulation completed successfully!"
