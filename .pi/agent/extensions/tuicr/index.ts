import { randomUUID } from "node:crypto";
import { readFile, unlink } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
	async function run(command: string, args: string[], cwd: string): Promise<string> {
		const result = await pi.exec(command, args, { cwd });
		if (result.code !== 0) throw new Error(result.stderr.trim() || `${command} exited with code ${result.code}`);
		return result.stdout;
	}

	pi.registerCommand("tuicr", {
		description: "Review changes in a Herdr split and add the review to the next model prompt",
		handler: async (args, ctx) => {
			if (ctx.mode !== "tui" || !process.env.HERDR_PANE_ID) {
				ctx.ui.notify("/tuicr requires Pi running inside Herdr", "error");
				return;
			}

			await ctx.waitForIdle();
			const marker = `PI_TUICR_DONE_${randomUUID().replaceAll("-", "")}`;
			const outputFile = join(tmpdir(), `${marker}.md`);
			let pane: string | undefined;
			let review = "";

			try {
				const split = JSON.parse(
					await run(
						"herdr",
						[
							"pane",
							"split",
							"--pane",
							process.env.HERDR_PANE_ID,
							"--direction",
							"right",
							"--cwd",
							ctx.cwd,
							"--env",
							`PI_TUICR_MARKER=${marker}`,
							"--env",
							`PI_TUICR_OUTPUT=${outputFile}`,
							"--focus",
						],
						ctx.cwd,
					),
				) as { result?: { pane?: { pane_id?: string } } };
				pane = split.result?.pane?.pane_id;
				if (!pane) throw new Error("Herdr did not return the new pane ID");

				const command = `tuicr --stdout${args.trim() ? ` ${args}` : ""} > "$PI_TUICR_OUTPUT"; status=$?; printf '\\n%s:%s\\n' "$PI_TUICR_MARKER" "$status"`;
				await run("herdr", ["pane", "run", pane, command], ctx.cwd);
				const waited = JSON.parse(
					await run(
						"herdr",
						["pane", "wait-output", pane, "--match", marker, "--source", "recent-unwrapped"],
						ctx.cwd,
					),
				) as { result?: { matched_line?: string } };
				const matchedLine = waited.result?.matched_line;
				const exitCode = matchedLine?.startsWith(`${marker}:`) ? Number(matchedLine.slice(marker.length + 1)) : NaN;
				if (!Number.isInteger(exitCode)) throw new Error("Could not read tuicr's exit code from Herdr");
				if (exitCode !== 0) throw new Error(`tuicr exited with code ${exitCode}`);
				review = await readFile(outputFile, "utf8");
			} catch (error) {
				ctx.ui.notify(error instanceof Error ? error.message : String(error), "error");
				return;
			} finally {
				if (pane) await pi.exec("herdr", ["pane", "close", pane], { cwd: ctx.cwd }).catch(() => undefined);
				await unlink(outputFile).catch(() => undefined);
			}

			if (!review.trim()) {
				ctx.ui.notify("No tuicr review was exported", "info");
				return;
			}

			pi.sendMessage(
				{ customType: "tuicr-review", content: review, display: true },
				{ deliverAs: "nextTurn" },
			);
			ctx.ui.notify("tuicr review added to the next prompt", "info");
		},
	});
}
