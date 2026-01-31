# AI Development Pipeline

A reusable, fully automated development workflow that orchestrates **Claude Code**, **OpenCode + Ultrawork**, and **Taskmaster AI** to go from a PRD to a working full-stack web application.

## How It Works

```
PRD (your idea)
    |
    v
Taskmaster AI ---- parses PRD into task tree with dependencies
    |
    v
Executor Loop ---- iterates tasks in dependency order
    |
    ├── Claude Code (default) ---- uses Max subscription, Opus model
    ├── OpenCode + Ultrawork ---- multi-model agent delegation
    └── Hybrid ---- tries OpenCode first, falls back to Claude Code
    |
    v
Tests + Git Commit ---- after each task
    |
    v
Done
```

### Ultrawork Agent Orchestra

When running in `opencode` or `hybrid` mode, the Ultrawork plugin delegates to specialized AI agents:

| Agent | Model | Role |
|-------|-------|------|
| Sisyphus | Claude Opus 4.5 | Orchestrator — analyzes tasks and delegates |
| Prometheus | Claude Opus 4.5 | Complex implementation |
| Metis | Claude Opus 4.5 | Complex implementation |
| Oracle | GPT-5.2 | Strategic design and debugging |
| Momus | GPT-5.2 | Code review and critique |
| Librarian | Claude Sonnet 4.5 | Documentation and project history |
| Atlas | Claude Sonnet 4.5 | Code analysis |
| Explore | Claude Haiku 4.5 | Fast codebase navigation |
| Multimodal-looker | Gemini 3 Flash | Visual/UI analysis |

## Prerequisites

| Tool | Install | Purpose |
|------|---------|---------|
| [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) | Claude Max subscription | Primary executor + orchestrator |
| [OpenCode](https://github.com/anomalyco/opencode) | `brew install anomalyco/tap/opencode` | Open-source AI coding agent |
| [Oh My OpenCode](https://github.com/code-yeongyu/oh-my-opencode) | `bunx oh-my-opencode install` | Ultrawork plugin (multi-agent) |
| [Taskmaster AI](https://github.com/eyaltoledano/claude-task-master) | `npm install -g task-master-ai` | PRD-to-task-tree generation |
| [Bun](https://bun.sh) | `brew install oven-sh/bun/bun` | Required for Oh My OpenCode |
| Node.js / npm | `brew install node` | Required for Taskmaster |

### Full Setup

```bash
# 1. Install tools
brew install oven-sh/bun/bun
brew install anomalyco/tap/opencode
npm install -g task-master-ai

# 2. Install Ultrawork plugin (interactive — follow the prompts)
bunx oh-my-opencode install

# 3. Configure Taskmaster as MCP server in Claude Code
claude mcp add task-master-ai --scope user \
  --env TASK_MASTER_TOOLS="core" \
  -- npx -y task-master-ai@latest

# 4. Authenticate OpenCode with Anthropic (optional, for opencode/hybrid mode)
opencode
# Inside the TUI: /connect → select Anthropic
```

## Quick Start

```bash
# Clone this repo
git clone https://github.com/1smolcat/ai-workflow-pipeline.git

# Copy the PRD template and fill it out for your project
cp ai-workflow-pipeline/prd-template.md ~/my-project-prd.md
# Edit my-project-prd.md with your project details...

# Run the pipeline
ai-workflow-pipeline/kickoff.sh ~/projects/my-app ~/my-project-prd.md
```

## Usage

```bash
./kickoff.sh <project-dir> <prd-file> [--executor=claude|opencode|hybrid]
```

### Executor Modes

| Mode | Flag | Auth | Description |
|------|------|------|-------------|
| **Claude Code** (default) | `--executor=claude` | Max subscription | Uses Claude Opus via your Max sub. Most reliable. |
| **OpenCode + Ultrawork** | `--executor=opencode` | `/connect` in OpenCode | Multi-model agent delegation. Must authenticate first. |
| **Hybrid** | `--executor=hybrid` | Both | Tries OpenCode + Ultrawork first, falls back to Claude Code on failure. |

### Examples

```bash
# Default — Claude Code with Opus (recommended to start)
./kickoff.sh ~/projects/my-saas ./prd.md

# OpenCode with Ultrawork agents
./kickoff.sh ~/projects/my-saas ./prd.md --executor=opencode

# Hybrid — best of both
./kickoff.sh ~/projects/my-saas ./prd.md --executor=hybrid
```

## Files

| File | Purpose |
|------|---------|
| [`kickoff.sh`](kickoff.sh) | Main pipeline script — handles the full PRD-to-code loop |
| [`prd-template.md`](prd-template.md) | PRD template optimized for Taskmaster parsing (full-stack web apps) |
| [`opencode.json`](opencode.json) | OpenCode project config — sets Opus as the model, includes build instructions |
| [`taskmaster.config.json`](taskmaster.config.json) | Taskmaster model config — Opus main, Sonnet fallback |

## What the Pipeline Does

1. **Initializes** the project directory with git
2. **Copies** the PRD and config files into the project
3. **Parses** the PRD through Taskmaster to generate a task tree with dependencies
4. **Expands** top-level tasks into subtasks for granular execution
5. **Loops** through tasks in dependency order, sending each to the executor
6. **Runs tests** after each task completion
7. **Git commits** after each successful task
8. **Reports** final status with task completion summary

## Configuration

### Changing Models

Edit `opencode.json` to change what models OpenCode uses:

```json
{
  "model": {
    "build": "anthropic/claude-opus-4-5-20251101",
    "plan": "anthropic/claude-opus-4-5-20251101"
  }
}
```

Edit `taskmaster.config.json` to change what models Taskmaster uses for task generation:

```json
{
  "models": {
    "main": {
      "provider": "anthropic",
      "modelId": "claude-opus-4-5-20251101"
    }
  }
}
```

### Task Granularity

Control how many subtasks each task gets broken into:

```json
{
  "global": {
    "defaultSubtasks": 3
  }
}
```

### Using Taskmaster Inside Claude Code

Since Taskmaster is configured as an MCP server, you can use it directly in any Claude Code session for ad-hoc task management without the full pipeline:

```bash
claude
# Taskmaster tools are available automatically inside the session
```

## Cost Considerations

- **`claude` mode**: All usage goes through your Max subscription. No extra API costs.
- **`opencode` mode**: If using Antigravity OAuth, model calls are routed through Google's gateway. If using a direct API key, you pay per-token.
- **`hybrid` mode**: Claude Code fallback uses Max subscription; OpenCode calls may incur separate costs depending on auth method.

Ultrawork's multi-agent delegation calls multiple models per task. Test on small tasks first to understand the cost profile.

## References

- [OpenCode](https://github.com/anomalyco/opencode) — Open-source AI coding agent
- [Oh My OpenCode](https://github.com/code-yeongyu/oh-my-opencode) — Ultrawork plugin
- [Taskmaster AI](https://github.com/eyaltoledano/claude-task-master) — PRD-driven task management
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) — Anthropic's CLI
- [Oh My OpenCode Guide](https://agmazon.com/blog/articles/technology/202601/opencode-ai-guide-en.html) — Deep dive on Ultrawork agents
