#!/usr/bin/env bash
# Runs the platform-independent core tests (macOS, Linux or WSL).
set -euo pipefail
cd "$(dirname "$0")/.."
swift test --package-path Packages/NivCarMediaCore "$@"
