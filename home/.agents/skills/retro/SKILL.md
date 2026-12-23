---
name: retro
description: Conduct a retrospective on a coding session and suggest changes to the agent's environment.
argument-hint: "[session file | session ID | topic | recent]"
disable-model-invocation: true
---
Run a retrospective on a coding session. Find changes to the coding agent's **environment** that improve future runs: checks, steering files, docs, skills and tools. The result is a list of candidates, and the user chooses which ones to apply.

`{baseDir}` is the directory of this `SKILL.md`.

## Steps

1. Read the `agents-md` skill. Its placement rules decide where each candidate lives: a check, a doc behind a pointer, a skill, or a line in an `AGENTS.md`.

2. Read the primary sources of the session that the arguments name:
   - **No argument, or only a focus**: the current session. Get its file or ID with `echo` in bash, from the variable of the agent that you are (see the table). In Pi, pass the path to Python: the `ipython` kernel can hold the value of an older session.
   - **A session file or ID**: find the file with the table. Text after it is the focus of the retro.

     | Agent | Current session | File of a session |
     |---|---|---|
     | Pi | `$PI_SESSION_FILE` | `~/.pi/agent/sessions/*/*_<id>.jsonl` |
     | Claude Code | `$CLAUDE_CODE_SESSION_ID` | `~/.claude/projects/*/<id>.jsonl` |
     | Antigravity | `$ANTIGRAVITY_CONVERSATION_ID` | `~/.gemini/antigravity-cli/brain/<id>/.system_generated/logs/transcript_full.jsonl` |

   - **A topic**: find the session ID with `recall search`, or `rg` on the folders in the table. Then find its file with the table. Ask the user when more than one session matches.
   - **recent**: run `python3 {baseDir}/scan.py`. It counts known failures over the Pi sessions of the last 14 days, and lists the sessions with the most. Review the patterns that come back, with those sessions as evidence.

   Parse the sources in the `ipython` tool, or with `python3` when you do not have it. Most evidence is in the tool calls and their results (errors, large outputs, repeated reads), the `usage` of each assistant message, and the user's corrections. A `query` summary leaves out tool results, so read the sources directly. This step is done when you can state the session's goal, its outcome, and each point where it lost time, tokens or correctness.

3. Look for candidates in these categories:
   - **Navigation**: how easily did the agent find the right files? Are there hidden dependencies between files? Would a **navigation pointer** take the agent there directly? _Use when_ the session took a long time to find a piece of information.
   - **Automated checks**: could a lint rule, type check, test or file check catch an error the agent made? Read the repository's own check command first (its `package.json` or build tool scripts, CI workflow and pre-commit configuration). When a check exists but is not wired in or is silently broken, wiring it in or fixing it is the finding. A repository with no **guardrail** (no pre-commit hook and no CI job that runs its lint, type check and tests) is a finding in itself. An agent runs the checks that the repository's `AGENTS.md` lists, so a check counts for agents only when that list includes it. _Use when_ the agent made a mistake that a check could catch, or the repository has no guardrail.
   - **Coding standards**: classify the violation first. A **mechanical** one (a fixed syntax pattern, a banned API, an import shape, a file location rule) gets a deterministic check: a custom rule in the repository's linter, a pre-commit hook or a CI job, whichever the existing guardrail makes cheapest. Prefer building the check to writing a rule. Keep written rules for **judgement calls** (consistency across files, matching the surrounding style), and put them where the reviewer reads them, as described under Implementation and review. _Use when_ the review, or the agent's own check of its diff, missed a mistake.
   - **AGENTS.md**: which lines in `~/AGENTS.md` or the repository's `AGENTS.md` should a check, a doc behind a pointer, or a skill carry instead? _Use when_ an `AGENTS.md` is larger than the `agents-md` skill's size targets.
   - **Tool economy**: which expensive tool calls could be cheaper? Is a custom tool (CLI, MCP server, Pi extension) token-inefficient? _Use when_ the agent made an expensive tool call.
   - **No-ops**: find instructions in steering files and skill descriptions that do not change what the agent does by default. _Use when_ the steering files are large.
   - **Information access**: look for ways to give the agent more information, such as dev server logs teed to a file or read-only access to a third-party service. _Use when_ the agent lacked a crucial piece of information.

4. Present the candidates, most severe first. Severity is what the problem cost in this session and how often it will come back. Measure how often with `python3 {baseDir}/scan.py --pattern '<name>=<regex>' --only '<name>'`, which counts the failure over recent sessions and lists each hit. For each candidate, give its evidence in the session, its root cause, the change, and the file or command that the change touches. Find the root cause in the primary source (the run log, the session, the error output), not in a summary or a handoff: a change built on the symptom fixes the wrong thing.

## Reference

### Implementation and review

The implementing agent has the most **context pressure**: it explores, writes code and debugs failures. A reviewer gets a diff and needs little exploration, so coding standards belong in review.

- Each session loads the `AGENTS.md` files and the skill list of its directory.
- A direct Pi session has no review stage. The same agent implements and checks its own diff.
- No file is read only at review time. A judgement-call rule therefore goes into the repository's `AGENTS.md`, where every session pays for it. When a repository collects several such rules, propose a review-only rules file that a reviewer reads.

### Files

- `AGENTS.md`: `~/AGENTS.md` and the repository's files load into every session. Keep them for navigation pointers, constraints that no check can enforce, and the check command.
- Docs: reference files that a pointer leads to. Look for an existing doc before you propose a new one.
- Skills: `~/.agents/skills/` and the repository's `.agents/skills/`. A skill's description is in every session's context unless the skill sets `disable-model-invocation: true`. The body loads only when the skill runs.
- `~/AGENTS.md` and most files in `~/.agents/skills/` may be symlinks into `<dotfiles-repo>/home/`. When a file is a link, propose the change in its target.
