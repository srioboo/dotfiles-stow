#!/usr/bin/env bash

set -euo pipefail

DATE_SECONDS=$(date +%S)
echo "Segundos: $DATE_SECONDS"
# Bash arithmetic, not expr: expr exits 1 when the result is 0 (even seconds), aborting under set -e.
# 10# forces base 10 so "08"/"09" are not read as invalid octal.
RESTO=$((10#$DATE_SECONDS % 2))
echo "$RESTO"
