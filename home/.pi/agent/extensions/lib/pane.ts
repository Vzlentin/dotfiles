import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export type PlacePaneOptions = {
	cwd: string;
	focus?: boolean;
	env?: readonly string[];
};

/** Opens `argv` in a `side` pane or new `tab` via `MULTIPLEXER`, or `harness place` when unset. */
export async function placePane(
	pi: ExtensionAPI,
	placement: "side" | "tab",
	argv: readonly string[],
	options: PlacePaneOptions,
): Promise<void> {
	const words = (process.env.MULTIPLEXER ?? "").split(/\s+/u).filter((word) => word !== "");
	const file = words[0] ?? "harness";
	const prefix = words[0] !== undefined ? words.slice(1) : ["place"];
	const focusArgs = options.focus ? ["--focus"] : [];
	const targetArgv = [...envPrefix(options.env ?? []), ...argv];

	const placed = await pi.exec(file, [...prefix, placement, ...focusArgs, "--", ...targetArgv], { cwd: options.cwd });

	if (placed.code !== 0) {
		const label = [file, ...prefix].join(" ");
		throw new Error(placed.stderr.trim() || `${label} exited with ${placed.code}`);
	}
}

/** The words that give a placed program each of `names` that is set here: `env` and `NAME=value`, or no word. */
function envPrefix(names: readonly string[]): string[] {
	const assignments = names.flatMap((name) => {
		const value = process.env[name];

		return value ? [`${name}=${value}`] : [];
	});

	return assignments.length > 0 ? ["env", ...assignments] : [];
}
