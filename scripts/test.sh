#!/usr/bin/env bash
set -euo pipefail

if ! command -v luau >/dev/null 2>&1 || ! command -v luau-analyze >/dev/null 2>&1; then
  echo "Luau CLI tools are required (luau and luau-analyze). See https://github.com/luau-lang/luau/releases." >&2
  exit 1
fi

luau-analyze src/init.luau
luau tests/run.luau
