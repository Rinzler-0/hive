#!/usr/bin/env bash
set -euo pipefail

# Clean up all worker panes for a session (preserves session files)
# Usage: cleanup.sh --session <session_id>

HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SESSION=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --session) SESSION="$2"; shift 2 ;;
        -h|--help) echo "Usage: cleanup.sh --session <session_id>"; exit 0 ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
done

if [[ -z "$SESSION" ]]; then
    echo "Error: --session required" >&2
    exit 1
fi

WORKERS_DIR="$HIVE_DIR/sessions/$SESSION/workers"
if [[ ! -d "$WORKERS_DIR" ]]; then
    echo "No workers directory for session: $SESSION"
    exit 0
fi

count=0
for pane_file in "$WORKERS_DIR"/*.pane; do
    [[ -f "$pane_file" ]] || continue

    pane_id="$(cat "$pane_file")"
    worker_name="$(basename "$pane_file" .pane)"

    if tmux list-panes -a -F '#{pane_id}' 2>/dev/null | grep -q "^${pane_id}$"; then
        tmux kill-pane -t "$pane_id" 2>/dev/null && {
            echo "Killed $worker_name (pane $pane_id)"
            ((count++))
        }
    fi
done

echo "Cleaned up $count worker pane(s). Session files preserved in: $WORKERS_DIR"
