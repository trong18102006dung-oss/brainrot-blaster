# Bridge and engine adapter contract

## Bridge choices
- **Manual MVP:** Manager writes task JSON; human/operator executes coding CLI with the file path; worker writes a handoff JSON.
- **Validated local bridge:** authorized wrapper/MCP server/queue maps allowed TaskSpec fields to approved commands with logging.
- **Remote orchestration:** only after approval, authentication, sandboxed file access, and explicit data privacy rules.

Do not assume desktop apps can run local CLI or that one application's session/quota automatically transfers to another.

## Required health and safety checks
1. `health`: report bridge version, operating system, workspace root, editor adapter, allowed commands, queue status.
2. `submit`: accept `task_id` with idempotency and allowlisted project paths.
3. `status`: report `queued/running/completed/failed/blocked` with timestamps.
4. `result`: return exit code, logs, artifact hashes or paths and evidence.
5. `cancel`: stop worker and report incomplete changes, do not silently retry dangerous operations.

Restrict secrets and destructive commands. A plain file-based queue is a valid first implementation if tool bridge unavailable.

## Adapter interface (logical, not a shipped implementation)
- `inspect_project() -> {engine, version, paths, capabilities, baseline}`
- `apply_change(task_spec) -> {changed_artifacts, logs, status}`
- `run_validation(task_id) -> {tests, runtime_status, logs}`
- `capture_evidence(task_id) -> {screenshots, videos, metrics}`

Use the engine's real tooling and do not mark adapters as VERIFIED before smoke testing them. If editing APIs are missing, produce a manual step-by-step handoff and status `PARTIAL_VERIFIED`.
