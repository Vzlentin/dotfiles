/**
 * Records the active Pi session file for this process and multiplexer pane under
 * `${XDG_STATE_HOME:-~/.local/state}/pi/panes/<pid>.json`, so tools such as the
 * retro skill can resolve any pane to its exact session file even after
 * `/resume`, `/fork`, `/new`, or `pi -c`.
 */
import { mkdirSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

function stateDir(): string {
	const xdgState = process.env.XDG_STATE_HOME;
	const base = xdgState && xdgState.length > 0 ? xdgState : join(homedir(), ".local", "state");

	return join(base, "pi", "panes");
}

function activePane(): { readonly multiplexer: string | null; readonly paneId: string | null } {
	if (process.env.TMUX && process.env.TMUX_PANE) {
		return { multiplexer: "tmux", paneId: process.env.TMUX_PANE };
	}

	if (process.env.REX_BLOCK) {
		return { multiplexer: "rex", paneId: process.env.REX_BLOCK };
	}

	if (process.env.HC_TERMINAL_ID) {
		return { multiplexer: "herdr", paneId: process.env.HC_TERMINAL_ID };
	}

	return { multiplexer: null, paneId: null };
}

export default function paneSessionExtension(pi: ExtensionAPI): void {
	const dir = stateDir();
	const target = join(dir, `${String(process.pid)}.json`);
	const temp = join(dir, `.${String(process.pid)}.tmp`);

	function writeRecord(ctx: ExtensionContext): void {
		const { multiplexer, paneId } = activePane();
		const sessionFile = ctx.sessionManager.getSessionFile() ?? null;
		const sessionId = ctx.sessionManager.getSessionId() ?? null;

		const payload = {
			pid: process.pid,
			multiplexer,
			paneId,
			sessionFile,
			sessionId,
			cwd: ctx.cwd,
			updatedAt: Date.now(),
		};

		try {
			mkdirSync(dir, { recursive: true });
			writeFileSync(temp, `${JSON.stringify(payload, null, 2)}\n`, "utf8");
			renameSync(temp, target);
		} catch {
			// Best-effort state record; never fail the session.
		}
	}

	function cleanup(): void {
		try {
			rmSync(target, { force: true });
			rmSync(temp, { force: true });
		} catch {
			// Ignore cleanup failures on exit.
		}
	}

	pi.on("session_start", (_event, ctx) => {
		writeRecord(ctx);
	});

	pi.on("turn_start", (_event, ctx) => {
		writeRecord(ctx);
	});

	pi.on("session_shutdown", () => {
		cleanup();
	});

	process.once("exit", cleanup);
}
