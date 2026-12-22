---
name: herdr
disable-model-invocation: true
description: "Control Herdr, a terminal multiplexer for coding agents. Invoked explicitly by the user."
---

Run `herdr --skill` and follow the guide it prints. The guide comes from the installed Herdr CLI, so it describes the commands available in that version.

`herdr pane read` shows only what Pi drew on the screen. To read the last user and assistant messages of the Pi session in a pane, run this command, where `{baseDir}` is the directory of this `SKILL.md`:

```bash
python3 {baseDir}/pi-turns.py <pane-id> 6
```
