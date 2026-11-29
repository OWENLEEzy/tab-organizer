#!/usr/bin/env bash
# Stop hook: check pending TypeScript and project config changes.
set -euo pipefail

# An active Stop hook has already asked Claude to address the failure.
if node -e '
  const { readFileSync } = require("node:fs");
  const event = JSON.parse(readFileSync(0, "utf8"));
  process.exit(event?.stop_hook_active === true ? 0 : 1);
' 2>/dev/null; then
  exit 0
fi

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

changes=$(git status --porcelain --untracked-files=all -- '*.ts' '*.tsx' ':(top,glob)tsconfig*.json')
if [[ -z "$changes" ]]; then
  exit 0
fi

# Build mode walks the project references in the root tsconfig.
if ! tsc_output=$(pnpm exec tsc -b --pretty false 2>&1); then
  printf 'TypeScript check failed:\n%s\n' "$tsc_output" >&2
  exit 2
fi
