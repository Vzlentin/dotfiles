/**
 * `/retrofork [<prompt>]`: forks this session into a new Pi in a pane beside it, where the retro skill runs, with the
 * prompt as its focus. The focus stays in this pane. `harness place` opens the pane, so it follows `MULTIPLEXER`.
 */
import { existsSync, statSync } from "node:fs";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

/** The message that starts the retro in the fork. */
const RETRO = "/skill:retro";

/** Registers `/retrofork`. */
export default function retroforkExtension(pi: ExtensionAPI): void {
	pi.registerCommand("retrofork", {
		description: "Fork this session into a pane beside it and run the retro there, with an optional focus",
		handler: async (args, ctx) => retrofork(pi, args, ctx),
	});
}

async function retrofork(pi: ExtensionAPI, args: string, ctx: ExtensionContext): Promise<void> {
	const file = ctx.sessionManager.getSessionFile();

	// Pi writes the session file only after the first message, and `pi --fork` fails on a missing file.
	if (file === undefined || !existsSync(file)) {
		ctx.ui.notify("/retrofork needs a saved session: send a message first", "error");

		return;
	}

	const prompt = args.trim();
	const message = prompt === "" ? RETRO : `${RETRO} ${prompt}`;
	// The `envPrefix` of `PI_CODING_AGENT_DIR` lets the fork find the same sessions and settings.
	const prefix = envPrefix(["PI_CODING_AGENT_DIR"]);
	const argv = [...prefix, ...piCommand(), "--fork", file, message];

	const placed = await pi.exec("harness", ["place", "side", "--", ...argv], { cwd: ctx.cwd });

	if (placed.code !== 0) ctx.ui.notify(`/retrofork: ${placed.stderr.trim() || `harness place exited with ${placed.code}`}`, "error");
}

/** The words that give a placed program each of `names` that is set here: `env` and `NAME=value`, or no word. */
function envPrefix(names: readonly string[]): string[] {
	const assignments = names.flatMap((name) => {
		const value = process.env[name];

		return value ? [`${name}=${value}`] : [];
	});

	return assignments.length > 0 ? ["env", ...assignments] : [];
}

/** The words that start this Pi: its Node and its script, or its binary alone when Pi runs without a script. */
function piCommand(): string[] {
	const script = process.argv[1];
	const isScript = script !== undefined && statSync(script, { throwIfNoEntry: false })?.isFile() === true;

	return isScript ? [process.execPath, script] : [process.execPath];
}
