#!/bin/bash

# Active Inference SQL Implementation Runner

set -e

echo "🗄️ SQL Active Inference Demo"
echo "==========================="

# The script uses SQLite triggers and functions; other databases cannot run it.
if ! command -v sqlite3 &> /dev/null; then
    echo "❌ Error: sqlite3 not found"
    echo "Please install SQLite with: sudo apt-get install sqlite3"
    exit 1
fi

echo "✅ SQLite found: $(sqlite3 --version)"

echo "🚀 Running SQLite active inference simulation..."
sqlite3 -bail -batch :memory: < SQL.sql

echo ""
echo "✅ SQL simulation completed successfully!"
