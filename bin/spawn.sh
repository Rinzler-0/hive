#!/usr/bin/env bash
# ============================================================================
# spawn.sh -- Worker spawner for the Hive orchestrator
#
# Creates a new Claude Code worker instance in a tmux pane within the "hive"
# session. The worker receives a combined prompt (user prompt + system prompt)
# and writes its result JSON to the session workers directory.
#
# Called by the brain. Not intended for direct user invocation.
#
# Usage:
#   bin/spawn.sh \
#     --session 20260227_fix_auth \
#     --name w01_research \
#     --workdir /home/user/project \
#     --prompt-file sessions/20260227_fix_auth/workers/w01_research_prompt.md \
#     --model sonnet \
#     --permission-mode bypassPermissions \
#     --add-dir /home/user/other_project \
#     --add-dir /home/user/shared_lib \
#     --allowed-tools "Read,Grep,Glob"
# ============================================================================
set -euo pipefail

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMUX_SESSION="hive"
WORKER_SYSTEM_PROMPT="${HIVE_DIR}/templates/worker_system_prompt.txt"

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
SESSION_ID=""
WORKER_NAME=""
WORKDIR=""
PROMPT_FILE=""
MODEL="sonnet"
PERMISSION_MODE="bypassPermissions"
ALLOWED_TOOLS=""
ADD_DIRS=()

# ---------------------------------------------------------------------------
# Usage
# ---------------------------------------------------------------------------
usage() {
    cat <<'HELP'
Usage: bin/spawn.sh [OPTIONS]

Spawn a Claude Code worker in a new tmux pane within the "hive" session.

Required:
  --session SESSION_ID      Session directory name under sessions/
  --name WORKER_NAME        Worker name (e.g., w01_research)
  --workdir DIR             Working directory for the worker
  --prompt-file FILE        Path to the prompt file for the worker

Optional:
  --model MODEL             Claude model: opus, sonnet (default), haiku
  --permission-mode MODE    Permission mode: plan, bypassPermissions (default)
  --add-dir DIR             Additional directory for worker access (repeatable)
  --allowed-tools TOOLS     Comma-separated list of allowed tools
  -h, --help                Show this help message

Examples:
  bin/spawn.sh \
    --session 20260227_fix_auth \
    --name w01_research \
    --workdir /home/user/project \
    --prompt-file sessions/20260227_fix_auth/workers/w01_research_prompt.md

  bin/spawn.sh \
    --session 20260227_fix_auth \
    --name w02_implement \
    --workdir /home/user/project \
    --prompt-file sessions/20260227_fix_auth/workers/w02_implement_prompt.md \
    --model opus \
    --add-dir /home/user/shared_lib
HELP
    exit 0
}

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
parse_args() {
    if [[ $# -eq 0 ]]; then
        usage
    fi

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --session)
                [[ $# -lt 2 ]] && die "--session requires a value"
                SESSION_ID="$2"
                shift 2
                ;;
            --name)
                [[ $# -lt 2 ]] && die "--name requires a value"
                WORKER_NAME="$2"
                shift 2
                ;;
            --workdir)
                [[ $# -lt 2 ]] && die "--workdir requires a value"
                WORKDIR="$2"
                shift 2
                ;;
            --prompt-file)
                [[ $# -lt 2 ]] && die "--prompt-file requires a value"
                PROMPT_FILE="$2"
                shift 2
                ;;
            --model)
                [[ $# -lt 2 ]] && die "--model requires a value"
                MODEL="$2"
                shift 2
                ;;
            --permission-mode)
                [[ $# -lt 2 ]] && die "--permission-mode requires a value"
                PERMISSION_MODE="$2"
                shift 2
                ;;
            --add-dir)
                [[ $# -lt 2 ]] && die "--add-dir requires a value"
                ADD_DIRS+=("$2")
                shift 2
                ;;
            --allowed-tools)
                [[ $# -lt 2 ]] && die "--allowed-tools requires a value"
                ALLOWED_TOOLS="$2"
                shift 2
                ;;
            -h|--help)
                usage
                ;;
            *)
                die "Unknown argument: $1"
                ;;
        esac
    done
}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
die() {
    echo "Error: $1" >&2
    exit 1
}

validate_args() {
    [[ -z "$SESSION_ID" ]]  && die "Missing required argument: --session"
    [[ -z "$WORKER_NAME" ]] && die "Missing required argument: --name"
    [[ -z "$WORKDIR" ]]     && die "Missing required argument: --workdir"
    [[ -z "$PROMPT_FILE" ]] && die "Missing required argument: --prompt-file"

    # Resolve prompt file path relative to HIVE_DIR if not absolute
    if [[ "$PROMPT_FILE" != /* ]]; then
        PROMPT_FILE="${HIVE_DIR}/${PROMPT_FILE}"
    fi

    [[ ! -f "$PROMPT_FILE" ]] && die "Prompt file not found: ${PROMPT_FILE}"
    [[ ! -d "$WORKDIR" ]]     && die "Working directory not found: ${WORKDIR}"

    # Verify the hive tmux session exists
    if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
        die "tmux session '${TMUX_SESSION}' does not exist. Start hive first."
    fi
}

# ---------------------------------------------------------------------------
# Build combined prompt
# ---------------------------------------------------------------------------
build_combined_prompt() {
    local session_workers_dir="${HIVE_DIR}/sessions/${SESSION_ID}/workers"
    mkdir -p "$session_workers_dir"

    local combined_file="${session_workers_dir}/${WORKER_NAME}_combined_prompt.md"

    # Start with the user-provided prompt
    cat "$PROMPT_FILE" > "$combined_file"

    # Append the worker system prompt if the template exists
    if [[ -f "$WORKER_SYSTEM_PROMPT" ]]; then
        printf '\n\n---\n\n' >> "$combined_file"
        cat "$WORKER_SYSTEM_PROMPT" >> "$combined_file"
    else
        echo "Warning: Worker system prompt not found at ${WORKER_SYSTEM_PROMPT}" >&2
        echo "Warning: Spawning without system prompt template." >&2
    fi

    echo "$combined_file"
}

# ---------------------------------------------------------------------------
# Spawn the worker
# ---------------------------------------------------------------------------
spawn_worker() {
    local combined_prompt_file="$1"
    local session_workers_dir="${HIVE_DIR}/sessions/${SESSION_ID}/workers"

    # Build the claude command
    local claude_cmd="cd $(printf '%q' "$WORKDIR")"
    claude_cmd+=" && env -u CLAUDECODE claude"
    claude_cmd+=" -p \"\$(cat $(printf '%q' "$combined_prompt_file"))\""
    claude_cmd+=" --model $(printf '%q' "$MODEL")"
    claude_cmd+=" --permission-mode $(printf '%q' "$PERMISSION_MODE")"

    # Add --add-dir flags
    for dir in "${ADD_DIRS[@]+"${ADD_DIRS[@]}"}"; do
        claude_cmd+=" --add-dir $(printf '%q' "$dir")"
    done

    # Add --allowedTools if specified
    if [[ -n "$ALLOWED_TOOLS" ]]; then
        claude_cmd+=" --allowedTools $(printf '%q' "$ALLOWED_TOOLS")"
    fi

    # Split a new pane in the hive tmux session.
    # -P prints the pane identifier (e.g., "hive:0.3").
    # -d keeps focus on the current pane (the brain).
    local pane_id
    pane_id=$(tmux split-window \
        -t "$TMUX_SESSION" \
        -d \
        -P \
        -F '#{pane_id}' \
        "bash -c $(printf '%q' "$claude_cmd")")

    # Rebalance the layout so all panes remain readable
    tmux select-layout -t "$TMUX_SESSION" tiled 2>/dev/null || true

    # Record the pane ID for monitoring
    echo "$pane_id" > "${session_workers_dir}/${WORKER_NAME}.pane"

    echo "$pane_id"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    parse_args "$@"
    validate_args

    # Build the combined prompt (user prompt + worker system prompt)
    local combined_prompt_file
    combined_prompt_file=$(build_combined_prompt)

    # Spawn the worker in a new tmux pane
    local pane_id
    pane_id=$(spawn_worker "$combined_prompt_file")

    # Report to stdout (the brain reads this)
    echo "Spawned worker:"
    echo "  name:       ${WORKER_NAME}"
    echo "  session:    ${SESSION_ID}"
    echo "  pane:       ${pane_id}"
    echo "  model:      ${MODEL}"
    echo "  mode:       ${PERMISSION_MODE}"
    echo "  workdir:    ${WORKDIR}"
    echo "  prompt:     ${combined_prompt_file}"
    if [[ ${#ADD_DIRS[@]} -gt 0 ]]; then
        echo "  add-dirs:   ${ADD_DIRS[*]}"
    fi
    if [[ -n "$ALLOWED_TOOLS" ]]; then
        echo "  tools:      ${ALLOWED_TOOLS}"
    fi
}

main "$@"
