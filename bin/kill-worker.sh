#!/usr/bin/env bash
set -euo pipefail

# Kill a specific worker by name
# Usage: kill-worker.sh --session <session_id> --name <worker_name>

HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SESSION=""
NAME=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --session) SESSION="$2"; shift 2 ;;
        --name) NAME="$2"; shift 2 ;;
        -h|--help) echo "Usage: kill-worker.sh --session <session_id> --name <worker_name>"; exit 0 ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
done

if [[ -z "$SESSION" || -z "$NAME" ]]; then
    echo "Error: --session and --name required" >&2
    exit 1
fi

PANE_FILE="$HIVE_DIR/sessions/$SESSION/workers/${NAME}.pane"
if [[ ! -f "$PANE_FILE" ]]; then
    echo "Error: No pane file found for worker $NAME in session $SESSION" >&2
    exit 1
fi

PANE_ID="$(cat "$PANE_FILE")"

if tmux list-panes -a -F '#{pane_id}' 2>/dev/null | grep -q "^${PANE_ID}$"; then
    tmux kill-pane -t "$PANE_ID"
    echo "Killed worker $NAME (pane $PANE_ID)"
else
    echo "Worker $NAME (pane $PANE_ID) is not running"
fi
