#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

echo "==> FinanceCore package tests"
swift test --package-path FinanceCore

echo "Package tests passed."
