#!/bin/bash
# Builds Fioka, replaces the running copy and opens the drawer.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build-app.sh
pkill -x Fioka || true
sleep 0.5
open build/Fioka.app --args --open
