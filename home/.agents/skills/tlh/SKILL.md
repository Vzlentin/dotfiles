---
name: tlh
description: "Operate tlh, the Thermoloop Harness daemon: start, watch, resume and land its runs (kit.ship, kit.campaign, kit.thermoloop, kit.judge, kit.land), answer its asks, and manage its work items and pages. Use for any question or action about tlh runs, asks, items, pages or the tlh daemon."
---

# tlh

`tlh` is the CLI of a local daemon. The `code:` line of `tlh status` gives the checkout of its source. Do not read the source to learn the CLI:

- `tlh <noun> <verb> --help` gives the flags of each command.
- `tlh task list` gives the input fields of each kit task.

## Install

Do these steps when `tlh` is not on `PATH`, or when `tlh status` shows no live daemon and no service unit. tlh needs Node 24.12 or later, and pnpm.

1. Clone the source and install its dependencies: `git clone https://github.com/Vzlentin/tlh.git ~/Dev/tlh && cd ~/Dev/tlh && pnpm install`.
2. Put the CLI on `PATH`: `ln -s ~/Dev/tlh/packages/tlh/src/cli/bin.ts ~/.local/bin/tlh`. Node runs the TypeScript file directly, so there is no build step.
3. Write the service unit: `tlh daemon install`. The unit runs the daemon with the Node that ran this command.
4. Start the daemon. On Linux: `systemctl --user daemon-reload && systemctl --user enable --now tlh-daemon.service`. On macOS: `launchctl load ~/Library/LaunchAgents/<label>.plist`, with the path that `tlh daemon install` printed.
5. Give the daemon provider credentials: `tlh login <provider> --import-pi` copies them from Pi, or give `--api-key <key>`.
6. Register each project: `tlh project add --name <p> --path <dir>`.
7. Run `tlh status`. It must show `daemon: alive`, and the `code:` line must show the clone.

## Check health first

1. Run `tlh status`. When its `code:` line warns that the daemon runs older code than its checkout, and both `runs:` and `turns:` show 0 live, run `systemctl --user restart tlh-daemon.service`. A restart stops every live run and every live chat turn, including turns in other panes. A `waiting` turn, parked on an ask, survives a restart and does not block it. When a run or a turn is live, tell the user and do not restart.
2. A run with `outcomeStatus: completed` can still hold steps that failed. In `tlh run inspect --task-id <id>`, check every `step.agent` in `.tasks[]`: its `outcome.status` must be `done`. Treat a run with any other status as stopped work, not as a result.

## Start and wait

- Contract file: `tlh run start --workflow kit.ship --project <p> [--repo <r>] --spec <file>` (or pass inline `--intent <text>`).
- Work item: `tlh item add --project <p> [--repository <r>] --title <t> [--body-file <file>]`, then `tlh run start --workflow kit.ship --project <p> --item-id <n>`.
- `--spec`, `--intent`, and `--item-id` set `input.intent` (and `input.goal` for `kit.campaign` when not given in `--input`) and resolve `input.repoPath` and `input.project`.
- When the work must edit a protected path, such as `.github/**` or `AGENTS.md`, add `"authorizedGermlinePaths": [...]` to `--input` at launch.
- Wait with `tlh run wait --task-id <id> --timeout 1700`. It prints one JSON object (an open ask, a stalled step, or the end of the run) and exits 124 on timeout. Run it in the background or tell the user that it blocks. Do not write polling loops, and do not query `store.sqlite` or `mem_turns`.
- Answer with `tlh ask answer --ask-id <n> --answer-key <key> [--words '<guidance>']`. The ask body lists its keys. Show the user each human ask, and answer only with his decision.
- `tlh run inspect --task-id <id>` gives `.run.input`, the input of the run, and the outcome and `conversationId` of each step.
- Read a conversation's full transcript (entries, tool calls, tool results, usage, timestamps) with `tlh conversation get --conversation-id <id>`. Optional `--min-entry-id`, `--max-entry-id`, and `--limit` page long transcripts.

## Dynamic workflows

A script is a tlh workflow. The daemon runs it as a durable `script.run` task: it saves the script state at each step and resumes it after a restart.

- Inline: `tlh run start --project <p> --title <t> --input '<json>' --script '<code>'`. `--workflow <name>` names the run.
- Project flow: put the code in `<project>/.workflows/flows/<name>.ts` (or `.js`) and start it with `--workflow <name>`. The daemon reads the file at each start, so no restart is needed. The project directory must be trusted in `~/.config/tlh/trust.json`. `tlh task list --project <p>` lists the flows.
- A script is TypeScript in a sandbox, with top-level `await` and `return`. It has no Node globals: no `fs`, no `process`, no `import`. It has only these globals:
  - `input`: the `--input` JSON. `meta`: `{taskId, workflow, cwd, project}`. `log(...)`: adds a line to `logs` of the outcome.
  - `step.shell({command, cwd?, env?, timeoutMs?})` gives `{exitCode, timedOut, output}`. A non-zero exit does not throw: check `exitCode`.
  - `step.agent({prompt, role?, cwd?, project?, maxTurns?})` gives `{text, structured?, status, conversationId}`. `structured` is the JSON that the reply contains.
  - `step.ask({title, body?, kind?, payload?})` gives `{answerKey, label?, words?}`. List the answer keys in `body`.
  - `step.sleep({ms} | {untilMs})`.
  - `kit.<name>(input)` runs a kit task, and `task.run(name, input)` runs any registered task. A failed or aborted child throws.
- Each step is a child task. `Promise.all` and `Promise.race` work. When the script ends, the daemon aborts the children that still run.
- Each turn of the script between two steps has a limit of 30 s and 256 KiB of output. Put long work in a step.
- The return value and the logs are in `.run.outcome` of `tlh run inspect --task-id <id>`.
- A durable Node task (`defineTask`) goes in `<project>/.workflows/tasks/*.ts` and exports a `tasks` array. The daemon loads these files only at boot, and only from a trusted project. Restart the daemon after a change.

## Finish a campaign by hand

When a campaign stopped before its whole-branch review, take its goal from `.run.input.goal` and its worktree and branch base from the outcome of its first `kit.implement`. Then run, one at a time:

1. `kit.thermoloop` with `{repoPath, worktreePath, startCommit, intent}`.
2. `kit.judge` with `{worktreePath, startCommit, intent}`.
3. On FAIL: `kit.implement` with `{repoPath, worktreePath, startCommit, intent, feedback}`, where `feedback` is one `- [part] summary` line for each finding. Then do steps 1 and 2 again.

Before each start, run a smoke check: `tlh run start --workflow step.agent --project <p> --input '{"prompt":"Reply with exactly OK."}'`. Add `"role":"judge"` to check the judge model.

## Land

- Run the repository's own check from the worktree root, with its own toolchain: `uv run ...` in a uv repo, `pnpm run check` in tlh. Do not call the `.venv/bin` of another checkout.
- When a branch is behind the default branch, rebase it in its worktree and resolve the conflicts there. Then run the check again.
- Land with `tlh run start --workflow kit.land --project <p> --input '{"repoPath": ..., "branch": "tlh/<id>", "worktreePath": ...}'`. It rebases, fast-forwards, pushes, waits for CI and removes the worktree. Run it from the main checkout: a shell whose directory is the worktree breaks when the land removes it.
- After a land on the tlh repository, restart the daemon as in "Check health first".
- Then close the work item when the run came from one: `tlh item close --item-id <n>`.
