#!/usr/bin/env bash
set -euo pipefail

# Monitor all workers in a session
# Usage: monitor.sh --session <session_id>

HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SESSION=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --session) SESSION="$2"; shift 2 ;;
        -h|--help) echo "Usage: monitor.sh --session <session_id>"; exit 0 ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
done

if [[ -z "$SESSION" ]]; then
    echo "Error: --session required" >&2
    exit 1
fi

WORKERS_DIR="$HIVE_DIR/sessions/$SESSION/workers"
if [[ ! -d "$WORKERS_DIR" ]]; then
    echo '{"workers":[],"summary":"No workers directory found"}'
    exit 0
fi

echo '{"workers":['
first=true
for pane_file in "$WORKERS_DIR"/*.pane; do
    [[ -f "$pane_file" ]] || continue

    worker_name="$(basename "$pane_file" .pane)"
    pane_id="$(cat "$pane_file")"
    result_file="$WORKERS_DIR/${worker_name}.json"

    # Check if pane is alive
    if tmux list-panes -a -F '#{pane_id}' 2>/dev/null | grep -q "^${pane_id}$"; then
        pane_alive=true
    else
        pane_alive=false
    fi

    # Check if result exists
    if [[ -f "$result_file" ]]; then
        has_result=true
        status="$(python3 -c "import json; print(json.load(open('$result_file')).get('status','unknown'))" 2>/dev/null || echo "unknown")"
    else
        has_result=false
        status="running"
    fi

    # Determine overall state
    if [[ "$has_result" == "true" ]]; then
        state="completed"
    elif [[ "$pane_alive" == "true" ]]; then
        state="running"
    else
        state="crashed"
    fi

    if [[ "$first" == "true" ]]; then
        first=false
    else
        echo ","
    fi

    printf '{"name":"%s","pane":"%s","state":"%s","status":"%s","has_result":%s,"pane_alive":%s}' \
        "$worker_name" "$pane_id" "$state" "$status" "$has_result" "$pane_alive"
done
echo ']}'
