#!/bin/bash
set -e
cd "$(cd "$(dirname "$0")" && pwd)"
echo "🧠 Running Solidity Active Inference implementation..."
if ! command -v node &> /dev/null || ! command -v npm &> /dev/null; then
    echo "❌ Node.js 22 or later and npm not found. Install: https://nodejs.org/"
    exit 1
fi
npm install --no-audit --no-fund
node run.js
