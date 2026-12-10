/** The entry of the `/vc` extension: the visual copy of the transcript. */
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { registerVisualCopy } from "./visual-copy.ts";

export default function vc(pi: ExtensionAPI): void {
	registerVisualCopy(pi);
}
