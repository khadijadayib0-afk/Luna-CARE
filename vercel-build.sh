#!/usr/bin/env bash
# Compatibility wrapper for older Vercel settings that used
# "sh scripts/vercel-build.sh". The real script lives in the project root.
set -euo pipefail
exec bash "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/vercel-build.sh" "$@"
