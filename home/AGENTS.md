## Memory

`recall` is the memory. It searches the raw lines of my Pi, Claude Code and Antigravity sessions.

- Search before you state a past decision, a rule or who said it. Search also when I refer to work that you cannot see, and before you ask me a question that I may have answered.
- Run `recall search WORDS` with a few distinctive words, in French and in English. Narrow with `--who user`, `--since DATE` or `--newest`. Then run `recall read SESSION LINE`: a line without its context misleads.
- Quote the line with its date. If two lines conflict, show both. If you find nothing, say so.
- Only a `user` line shows what I decided. An `agent` line is a claim. Both are as old as their date: check the current state in the code.
- A search asks only the store of the current folder, so that client lines stay with the client. Do not go to another folder to search its store unless I ask.
- Do not write memory notes or session summaries: the raw lines are already kept. When a lesson must become a rule, propose the change to an `AGENTS.md`, a skill or a check.

## Communication

- In English, use ASD-STE100 Simplified Technical English. In other languages, apply the same principles: short sentences, active voice, one instruction per sentence, common words, consistent terms.
- For text other people read, including code comments, commit messages, and PR or review text, load the `outbound-writing` skill.
- Do not use em-dashes.

## Workspace

- Work only in the requested repository or worktree. Before editing or using Git, verify the repository root, branch, status, worktree, and local instructions. Preserve unrelated and untracked user work.
- Use the commands, configuration, and lockfile declared by the repository. Do not invent commands or change dependency and tooling files only to bootstrap the environment.
- Keep changes small and consistent with the existing codebase. Do not add speculative abstractions, instrumentation, manifests, or unrelated cleanup.

## Storage

- `~/iCloud` is my iCloud Drive, on the Mac and on the VPS (`404records`). It holds the one copy of finished media, datasets, exports and archives. Put them in the existing top-level folders, never at the root. Do not keep a second copy on a machine.
- Keep repositories, virtual environments, databases, caches and files in active use on the local disk. The VPS disk has only 74 GB.
- A delete or a move in `~/iCloud` applies to all my devices. Ask first.
- Before you delete a local original, compare the content with the copy in `~/iCloud`.
- When you finish, delete the large files that you made in `/tmp` and in caches.
- If `~/iCloud` is missing or fails on the VPS, do not create the folder. Ask me to run `icloud-login` on the Mac, then `icloud-fetch` on the VPS.

## Code

- Before you plan, design, name or review something, read `~/.agents/skills/design-principles/SKILL.md`.
- In Python, use module-level imports and functions. Do not use nested imports or nested functions.
- Leave no breadcrumbs. Code and docs describe the current state only: no "removed", "moved to", "previously", "now uses", or "changed from" comments, no commented-out old code, and no compatibility aliases or re-exports for renamed things unless requested. Change history belongs in the commit message.
- Avoid these design smells, and report them when you review code: mysterious names, duplication, implicit coupling, representable illegal states, validation away from the boundary, layer-first folders, layering violations, god files, shotgun surgery, pass-through wrappers.

## Testing

- Test production behavior. Do not add tests for helper scripts or benchmarks unless requested.
- Do not write tautological tests. A test must be able to fail when the behavior breaks. Do not assert that a mock returns what you configured, that a constant equals itself, or that output matches an expected value computed by the code under test.

## Safety

- Do not commit, push, publish branches, create or update pull requests or merge requests, or post comments without explicit permission.
- Treat external services and shared environments as real systems. Prefer read-only operations and obtain explicit approval before writes or shared workflow execution.
- Never commit temporary verification artifacts.

## Verification

- Run the smallest relevant check first, then the repository's documented quality targets when practical.
- Before delivery, inspect the scoped diff and run `git diff --check`.
- Report what passed and what was not verified.
