#!/usr/bin/env bash
set -euo pipefail

# Hive setup script — run once after cloning
# Makes scripts executable and optionally adds to PATH

HIVE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Setting up Hive..."

# Make all scripts executable
chmod +x "$HIVE_DIR/bin/hive"
chmod +x "$HIVE_DIR/bin/spawn.sh"
chmod +x "$HIVE_DIR/bin/monitor.sh"
chmod +x "$HIVE_DIR/bin/collect.sh"
chmod +x "$HIVE_DIR/bin/kill-worker.sh"
chmod +x "$HIVE_DIR/bin/cleanup.sh"
echo "Made all scripts executable."

# Create runtime directories
mkdir -p "$HIVE_DIR/sessions"
mkdir -p "$HIVE_DIR/memory"
echo "Created runtime directories."

# Initialize memory files if they don't exist
if [[ ! -f "$HIVE_DIR/memory/MEMORY.md" ]]; then
    cat > "$HIVE_DIR/memory/MEMORY.md" << 'EOF'
# Hive Memory

## User Preferences
(Learned across sessions)

## Patterns
(What works, what doesn't)

## Cached Knowledge
(Frequently needed information)
EOF
    echo "Initialized memory/MEMORY.md"
fi

if [[ ! -f "$HIVE_DIR/memory/metrics.md" ]]; then
    cat > "$HIVE_DIR/memory/metrics.md" << 'EOF'
# Hive Metrics

## Session History
| Date | Task | Workers | Success Rate | Duration |
|------|------|---------|-------------|----------|
EOF
    echo "Initialized memory/metrics.md"
fi

if [[ ! -f "$HIVE_DIR/memory/improvements.md" ]]; then
    cat > "$HIVE_DIR/memory/improvements.md" << 'EOF'
# Hive Self-Improvement Log

## Proposed
(Changes to consider)

## Implemented
(Changes made and their results)

## Reverted
(Changes that didn't work — don't re-attempt)
EOF
    echo "Initialized memory/improvements.md"
fi

# Optionally symlink to PATH
LOCAL_BIN="$HOME/.local/bin"
if [[ -d "$LOCAL_BIN" ]]; then
    read -rp "Symlink 'hive' to $LOCAL_BIN/hive so you can run it from anywhere? [y/N] " answer
    if [[ "$answer" =~ ^[Yy] ]]; then
        ln -sf "$HIVE_DIR/bin/hive" "$LOCAL_BIN/hive"
        echo "Symlinked: $LOCAL_BIN/hive -> $HIVE_DIR/bin/hive"
    fi
elif mkdir -p "$LOCAL_BIN" 2>/dev/null; then
    read -rp "Created $LOCAL_BIN. Symlink 'hive' there? [y/N] " answer
    if [[ "$answer" =~ ^[Yy] ]]; then
        ln -sf "$HIVE_DIR/bin/hive" "$LOCAL_BIN/hive"
        echo "Symlinked: $LOCAL_BIN/hive -> $HIVE_DIR/bin/hive"
        echo "Make sure $LOCAL_BIN is in your PATH."
    fi
fi

echo ""
echo "Hive setup complete!"
echo "Run 'hive' (or '$HIVE_DIR/bin/hive') to start."
