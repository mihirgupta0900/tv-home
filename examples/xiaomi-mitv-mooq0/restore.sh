#!/usr/bin/env bash
# Undo everything done on the Xiaomi MiTV-MOOQ0: re-enable the 17 disabled packages and make the
# stock Google TV launcher home again. Pass --uninstall to also remove the custom launcher.
set -euo pipefail
cd "$(dirname "$0")/../.."
export STOCK_LAUNCHER="com.google.android.tvlauncher/.MainActivity"
tools/restore.sh examples/xiaomi-mitv-mooq0/debloat.txt
if [ "${1:-}" = "--uninstall" ]; then
  tools/venv/bin/python -I tools/tv.py 'pm uninstall com.mihir.tvhome'
fi
echo "Done. To close the ADB exposure: Developer options -> Network debugging -> off."
