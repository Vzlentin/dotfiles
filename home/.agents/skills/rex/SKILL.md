---
name: rex
disable-model-invocation: true
description: "Use the rex CLI to manage Rex sessions, open tabs, arrange panes, run commands, inspect terminal output, and control connected Rex apps. Invoked explicitly by the user or referenced by the multiplexer skill."
metadata:
  rex-stub: "2"
---
Run `rex skill show` and follow the guide it prints. The guide comes from
the installed Rex CLI, so it describes the commands available in that version.

If the command fails, the installed Rex version predates the guide. Start with
`rex whoami --json`, then use `rex --help` and `rex COMMAND --help`.
