#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# KICKOFF.SH — Fully automated project pipeline
#
# Executor modes:
#   --executor=claude     Use Claude Code CLI (default, works with Max sub)
#   --executor=opencode   Use OpenCode + Ultrawork (requires /connect auth)
#   --executor=hybrid     Try OpenCode first, fall back to Claude Code
#
# Usage:
#   ./kickoff.sh <project-dir> <prd-file> [--executor=claude|opencode|hybrid]
#
# Example:
#   ./kickoff.sh ~/projects/my-saas ./prd.md
#   ./kickoff.sh ~/projects/my-saas ./prd.md --executor=hybrid
#
# Prerequisites:
#   - claude CLI (Claude Max subscription)
#   - task-master-ai (npm install -g task-master-ai)
#   - opencode + oh-my-opencode (optional, for opencode/hybrid modes)
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

WORKFLOW_DIR="$(cd "$(dirname "$0")" && pwd)"

log_step() { echo -e "\n${BLUE}[STEP]${NC} $1"; }
log_ok()   { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_err()  { echo -e "${RED}[ERROR]${NC} $1"; }
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
EXECUTOR="claude"

positional=()
for arg in "$@"; do
    case "$arg" in
        --executor=*) EXECUTOR="${arg#*=}" ;;
        *) positional+=("$arg") ;;
    esac
done

if [[ ${#positional[@]} -lt 2 ]]; then
    echo "Usage: $0 <project-dir> <prd-file> [--executor=claude|opencode|hybrid]"
    echo ""
    echo "  <project-dir>  Path to the project directory (created if missing)"
    echo "  <prd-file>     Path to a filled-out PRD markdown file"
    echo ""
    echo "Executor modes:"
    echo "  claude    (default) Uses Claude Code CLI with your Max subscription"
    echo "  opencode  Uses OpenCode + Ultrawork (must run /connect first)"
    echo "  hybrid    Tries OpenCode first, falls back to Claude Code"
    exit 1
fi

PROJECT_DIR="$(realpath "${positional[0]}")"
PRD_FILE="$(realpath "${positional[1]}")"

if [[ ! -f "$PRD_FILE" ]]; then
    log_err "PRD file not found: $PRD_FILE"
    exit 1
fi

# ---------------------------------------------------------------------------
# Prerequisite checks
# ---------------------------------------------------------------------------
log_step "Checking prerequisites..."

missing=()
command -v npx    >/dev/null 2>&1 || missing+=("npx (node/npm)")
command -v claude >/dev/null 2>&1 || missing+=("claude")

if [[ "$EXECUTOR" == "opencode" || "$EXECUTOR" == "hybrid" ]]; then
    command -v opencode >/dev/null 2>&1 || missing+=("opencode")
fi

if [[ ${#missing[@]} -gt 0 ]]; then
    log_err "Missing tools: ${missing[*]}"
    exit 1
fi

log_ok "All prerequisites found."
log_info "Executor mode: $EXECUTOR"

# ---------------------------------------------------------------------------
# Task execution functions
# ---------------------------------------------------------------------------
execute_with_claude() {
    local task_desc="$1"
    local project_dir="$2"

    claude --print --model opus -p "You are working in: $project_dir

Task to complete:
$task_desc

Instructions:
1. Read the relevant files in the project
2. Implement exactly what the task describes
3. Write tests if applicable
4. Run any existing tests to verify nothing is broken
5. Do NOT over-engineer or add features beyond the task scope
6. Make all necessary file changes" 2>&1
}

execute_with_opencode() {
    local task_desc="$1"
    local project_dir="$2"

    local prompt="You are working in: $project_dir

Task to complete:
$task_desc

Instructions:
1. Read the relevant files in the project
2. Implement exactly what the task describes
3. Write tests if applicable
4. Run any existing tests to verify nothing is broken
5. Do NOT over-engineer or add features beyond the task scope

ulw"

    # Try OpenCode non-interactive execution
    cd "$project_dir"
    echo "$prompt" | opencode --non-interactive 2>&1
}

execute_task() {
    local task_desc="$1"
    local project_dir="$2"

    case "$EXECUTOR" in
        claude)
            execute_with_claude "$task_desc" "$project_dir"
            ;;
        opencode)
            execute_with_opencode "$task_desc" "$project_dir"
            ;;
        hybrid)
            execute_with_opencode "$task_desc" "$project_dir" || {
                log_warn "OpenCode failed. Falling back to Claude Code..."
                execute_with_claude "$task_desc" "$project_dir"
            }
            ;;
        *)
            log_err "Unknown executor: $EXECUTOR"
            exit 1
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Step 1: Initialize project directory
# ---------------------------------------------------------------------------
log_step "1/6 — Initializing project directory: $PROJECT_DIR"

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

if [[ ! -d .git ]]; then
    git init
    log_ok "Git repository initialized."
else
    log_ok "Git repository already exists."
fi

cp "$PRD_FILE" "$PROJECT_DIR/PRD.md"
log_ok "PRD copied to project."

if [[ -f "$WORKFLOW_DIR/opencode.json" ]]; then
    cp "$WORKFLOW_DIR/opencode.json" "$PROJECT_DIR/opencode.json"
    log_ok "OpenCode config copied."
fi

if [[ -f "$WORKFLOW_DIR/taskmaster.config.json" ]]; then
    mkdir -p "$PROJECT_DIR/.taskmaster"
    cp "$WORKFLOW_DIR/taskmaster.config.json" "$PROJECT_DIR/.taskmaster/config.json"
    log_ok "Taskmaster config copied."
fi

# ---------------------------------------------------------------------------
# Step 2: Generate tasks from PRD using Taskmaster
# ---------------------------------------------------------------------------
log_step "2/6 — Generating tasks from PRD..."

cd "$PROJECT_DIR"
npx task-master-ai parse-prd --file="$PROJECT_DIR/PRD.md" 2>&1 || {
    log_warn "parse-prd failed. Trying init..."
    npx task-master-ai init --file="$PROJECT_DIR/PRD.md" 2>&1 || {
        log_err "Task generation failed. Check your PRD format."
        exit 1
    }
}

log_ok "Tasks generated."

# ---------------------------------------------------------------------------
# Step 3: Expand tasks into subtasks
# ---------------------------------------------------------------------------
log_step "3/6 — Expanding tasks into subtasks..."

npx task-master-ai expand --all 2>&1 || {
    log_warn "Task expansion had issues. Continuing with top-level tasks."
}

log_ok "Tasks expanded."

# ---------------------------------------------------------------------------
# Step 4: Display task overview
# ---------------------------------------------------------------------------
log_step "4/6 — Task overview:"

npx task-master-ai list 2>&1 || true

echo ""
log_info "Tasks stored in tasks/tasks.json"

# ---------------------------------------------------------------------------
# Step 5: Execute tasks in dependency order
# ---------------------------------------------------------------------------
log_step "5/6 — Executing tasks ($EXECUTOR mode)..."

MAX_TASKS=50
task_count=0
failed_tasks=0

while [[ $task_count -lt $MAX_TASKS ]]; do
    task_count=$((task_count + 1))

    log_info "--- Iteration $task_count ---"

    # Get next available task
    next_output=$(npx task-master-ai next 2>/dev/null | head -30) || true

    if [[ -z "$next_output" ]] || echo "$next_output" | grep -qi "no.*task\|all.*complete\|nothing\|no pending"; then
        log_ok "All tasks completed (or no more available)."
        break
    fi

    echo -e "${CYAN}Next task:${NC}"
    echo "$next_output"
    echo ""

    task_desc=$(echo "$next_output" | head -10)

    # Extract task ID
    task_id=$(echo "$next_output" | grep -oE '(id|ID|#)[[:space:]]*:?[[:space:]]*([0-9]+)' | grep -oE '[0-9]+' | head -1) || true

    # Set task status to in-progress
    if [[ -n "$task_id" ]]; then
        npx task-master-ai set-status --id="$task_id" --status=in-progress 2>/dev/null || true
    fi

    # Execute the task
    cd "$PROJECT_DIR"
    if execute_task "$task_desc" "$PROJECT_DIR"; then
        log_ok "Task executed successfully."

        if [[ -n "$task_id" ]]; then
            npx task-master-ai set-status --id="$task_id" --status=done 2>&1 || true
            log_ok "Task $task_id marked as done."
        fi
    else
        log_warn "Task execution failed."
        failed_tasks=$((failed_tasks + 1))

        if [[ $failed_tasks -ge 3 ]]; then
            log_err "3 consecutive failures. Stopping pipeline."
            break
        fi
    fi

    # Run tests after each task
    cd "$PROJECT_DIR"
    if [[ -f "package.json" ]]; then
        log_info "Running tests..."
        npm test 2>&1 || {
            log_warn "Tests failed after task $task_count."
        }
    fi

    # Git commit after each task
    cd "$PROJECT_DIR"
    if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
        git add -A
        git commit -m "$(cat <<EOF
feat: complete task $task_count — $(echo "$task_desc" | head -1 | cut -c1-60)

Automated by kickoff.sh ($EXECUTOR mode)
EOF
)" 2>/dev/null || true
        log_ok "Changes committed."
    fi

    echo ""
done

# ---------------------------------------------------------------------------
# Step 6: Summary
# ---------------------------------------------------------------------------
log_step "6/6 — Pipeline complete!"

echo ""
log_info "Project: $PROJECT_DIR"
log_info "Tasks attempted: $task_count"
log_info "Failed tasks: $failed_tasks"
log_info "Executor: $EXECUTOR"
echo ""

npx task-master-ai list 2>&1 || true

echo ""
log_ok "Done. Review the project and run final tests."
