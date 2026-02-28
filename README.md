# Hive -- Autonomous AI Orchestrator

**One brain, many workers. Like a Zerg overmind for Claude Code.**

---

## What is Hive?

Hive turns a single Claude Code session into an autonomous orchestrator that commands worker Claude Code instances. The brain decomposes tasks, spawns workers, monitors progress, verifies results, and adapts strategy, all while the user watches in real-time via tmux split panes.

You give Hive a task. It figures out how to break it apart, spins up workers to handle each piece, watches them work, checks their output, and reassembles the result. You sit back and watch it happen across your terminal.

---

## Requirements

- **Claude Code CLI** (with Claude Max subscription)
- **tmux**
- **bash**
- **python3** (for JSON parsing in monitor scripts)

---

## Quick Start

```bash
git clone https://github.com/YOUR_USERNAME/hive.git
cd hive
./setup.sh
hive
```

Then type a task: "Fix the failing tests in ~/Projects/myapp"

The brain will analyze the problem, spawn workers to investigate and fix individual test files, verify the fixes, and report back.

---

## How It Works

1. `hive` creates a tmux session and launches Claude Code as the **brain**.
2. The brain reads `CLAUDE.md`, which contains the full orchestrator protocol.
3. The brain decomposes your task into subtasks and spawns workers via `bin/spawn.sh`.
4. Workers appear as **live tmux panes**, so you see everything in real-time.
5. Workers write JSON result files to `sessions/<id>/results/` when done.
6. The brain reads results, verifies correctness, adapts its plan if needed, and reports.

```
 You
  |
  v
[hive launcher] --> tmux session
                      |
                      +-- pane 0: BRAIN (Claude Code with orchestrator protocol)
                      |     |
                      |     +-- decomposes task
                      |     +-- spawns workers
                      |     +-- reads results
                      |     +-- verifies & adapts
                      |
                      +-- pane 1: WORKER-1 (Claude Code, scoped task)
                      +-- pane 2: WORKER-2 (Claude Code, scoped task)
                      +-- pane N: WORKER-N ...
```

---

## Directory Structure

```
hive/
  README.md              # This file
  CLAUDE.md              # The brain's operating system (orchestrator protocol)
  setup.sh               # One-time setup script
  hive                   # Main launcher script

  bin/
    spawn.sh             # Spawns a worker in a new tmux pane
    monitor.sh           # Monitors worker status and results
    collect.sh           # Collects and merges worker outputs
    cleanup.sh           # Tears down session resources

  templates/
    worker_prompt.md     # Template for worker task prompts
    result_schema.json   # Schema for worker result files

  memory/                # Persistent learning across sessions (gitignored)
    lessons.json         # What the brain learned from past runs

  sessions/              # Per-session runtime data (gitignored)
    <session-id>/
      plan.json          # The brain's task decomposition
      results/           # Worker result files
      logs/              # Worker logs
```

---

## Usage Examples

```bash
# Start hive interactively
hive

# Start with an initial task
hive "refactor the auth module in ~/Projects/webapp"

# Start and work on a specific project
hive "fix all lint errors in ~/Projects/api"

# Complex multi-step tasks
hive "add comprehensive test coverage to ~/Projects/engine/src/"

# Research and implementation
hive "investigate why the build is slow in ~/Projects/monorepo and fix it"
```

---

## Configuration

`CLAUDE.md` is the brain's operating system. It contains:

- The orchestrator protocol (how to decompose, spawn, monitor, verify)
- Rules for task decomposition granularity
- Worker communication conventions
- Result verification strategies
- Error handling and retry logic

You can customize `CLAUDE.md` to change how the brain operates: make it more aggressive about parallelism, change verification standards, add domain-specific decomposition strategies, or adjust how it communicates results back to you.

---

## Self-Improvement

Hive learns across sessions. After each run, the brain can write lessons to `memory/lessons.json`: what decomposition strategies worked, which tasks needed more or fewer workers, where verification caught real problems. On subsequent runs, the brain reads this file and adapts.

The memory directory is gitignored because it is personal to each user's workflow and projects.

---

## How It Differs from Claude Code Teams

Claude Code has built-in team/subagent support. Hive takes a different approach:

- **Visibility**: Every worker is a live tmux pane you can watch, scroll through, or even interact with.
- **Persistence**: Workers write structured results to disk, not just in-memory message passing.
- **Autonomy**: The brain operates with a full protocol for decomposition, monitoring, verification, and adaptation, not just task dispatch.
- **Customization**: The entire orchestration logic lives in `CLAUDE.md`, which you can read and modify.

---

## License

MIT
