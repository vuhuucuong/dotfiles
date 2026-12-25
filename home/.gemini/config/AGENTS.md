# Global Agent Rules

## Long-Running Heartbeat (Cache Warmth)

Whenever running or waiting on any long command, test suite, build, download, flashing step, subagent, or workflow expected to take more than ~2 minutes (excluding daemons):

1. **Commands (`run_command`):** Pass `NotificationTimeoutSeconds: 180`. Because that notification fires only once, if the command is still running when notified, arm a `schedule` timer with `DurationSeconds: 180` and `TimerCondition: "<task-id>"` (or `"any"` when waiting on multiple active tasks/subagents) so it auto-cancels as soon as work finishes.
2. **Subagents / Workflows (`invoke_subagent`, `run_workflow`):** Immediately arm a `schedule` timer with `DurationSeconds: 180` and `TimerCondition: "<conversation-id>"` (or `"any"` when waiting on multiple) before ending the turn to wait.
3. **On each 180 s wakeup:** Do a brief status check — `manage_task` (`Action: "status"`) for commands or `manage_subagents` (`Action: "list"`) for subagents — report only meaningful progress, errors, or stalls (no full log dumps), and re-arm another 180 s timer until completion.
4. **Exclusions & hygiene:** Do **not** set a heartbeat for daemon commands (`IsDaemon: true`, e.g., dev servers or file watchers), stop re-arming once the awaited work finishes, and never use shell `sleep` or tight polling loops as a timer.
