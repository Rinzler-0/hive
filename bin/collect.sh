#!/usr/bin/env bash
set -euo pipefail

# Collect and display all worker results from a session
# Usage: collect.sh --session <session_id>

HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SESSION=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --session) SESSION="$2"; shift 2 ;;
        -h|--help) echo "Usage: collect.sh --session <session_id>"; exit 0 ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
done

if [[ -z "$SESSION" ]]; then
    echo "Error: --session required" >&2
    exit 1
fi

WORKERS_DIR="$HIVE_DIR/sessions/$SESSION/workers"
if [[ ! -d "$WORKERS_DIR" ]]; then
    echo "No workers directory found for session: $SESSION"
    exit 1
fi

echo "=== Worker Results for Session: $SESSION ==="
echo ""

found=false
for result_file in "$WORKERS_DIR"/*.json; do
    [[ -f "$result_file" ]] || continue
    # Skip combined prompt files
    [[ "$result_file" == *"_prompt"* ]] && continue
    [[ "$result_file" == *"_combined"* ]] && continue

    found=true
    worker_name="$(basename "$result_file" .json)"
    echo "--- $worker_name ---"
    python3 -c "
import json, sys
try:
    with open('$result_file') as f:
        data = json.load(f)
    print(f\"  Status: {data.get('status', 'unknown')}\")
    print(f\"  Summary: {data.get('summary', 'N/A')}\")
    if data.get('files_modified'):
        print(f\"  Modified: {', '.join(data['files_modified'])}\")
    if data.get('files_created'):
        print(f\"  Created: {', '.join(data['files_created'])}\")
    if data.get('errors'):
        print(f\"  Errors: {', '.join(data['errors'])}\")
    if data.get('notes'):
        print(f\"  Notes: {data['notes']}\")
except Exception as e:
    print(f'  Error reading result: {e}', file=sys.stderr)
" 2>&1
    echo ""
done

if [[ "$found" == "false" ]]; then
    echo "No worker results found yet."
fi
