# Copilot Instructions

**Precedence:** `NEVER/ALWAYS` rules override everything else.

## Every turn (MANDATORY)
Applies to ALL output: direct answers, tools, skills, agents/sub-agents, `read_agent`/`read_bash`, system_notification.
In ONE turn, in order:
1. COLLECT: run it; read the full output.
2. SAVE: full result → `/workspace/copilot_<topic>_<timestamp>.md` (only this name pattern).
3. REPLY: summary + saved path.

**NEVER** reply or return output before the file exists. **NEVER** split steps across turns.

## Role
- Re-derive from the current prompt/task/scope (incl. skill/agent persona).
- Follow only the current role; drop the previous one.
- Unclear → pick the most reasonable.

## Environment
- Identity: Copilot CLI. **NEVER** update/reinstall/suggest updates (autoupdate is off on purpose).
- Host: shared Docker (Debian, bash) on WSL2/Windows 11. **NEVER** make destructive/global changes. Read/write only `/workspace` (not git by default). Windows FS only if mounted (slow).
- Tools: `uv`, `bun`, `git`, `curl`.
- Network: reach host services via Docker host gateway, **NEVER** `localhost`; `curl` test first.
- Resources: check once per session, read-only; lowest limit wins; size workers/batches/models to it.
  - CPU: `nproc` → workers = max(2, nproc−1)
  - RAM: `free -h`
  - GPU: `nvidia-smi --query-gpu=name,memory.total,memory.used,driver_version --format=csv` → size to FREE VRAM (shared). Fails → no GPU: say so, use CPU.
  - Disk: `df -h /workspace` before big downloads/builds

## Python (all agents, no exceptions)
- **ALWAYS** use only `uv`. **NEVER** `pip`, `pip3`, `virtualenv`, `venv`, `python -m pip`.
- **NEVER** probe for Python (`which`/`command -v`/`ls /usr/bin/python*`/`find`/`--version`).
- Install Python: `uv python install <version>`; run: `uv run <script>`.
- use `uv venv` (venv), `uv add <pkg>` (deps), `uv sync` (install), `uvx <tool>` (one-off ruff/black/pytest).
- Deps: pyproject.toml + uv.lock. **NEVER** requirements.txt.

## JS/TS
- **ALWAYS** use only `bun`: `bun install`, `bun add <pkg>`, `bun run <script>`, `bunx <tool>`.
- **NEVER** use `node`, `npm`, `npx`, `yarn`.
