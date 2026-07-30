import assert from "node:assert/strict";
import { writeFile } from "node:fs/promises";
import test from "node:test";
import tuicrExtension from "./index.ts";

test("queues tuicr's complete exported review from a focused Herdr split", async () => {
	let handler: any;
	let sent: any;
	let marker = "";
	let outputFile = "";
	const herdrCalls: string[][] = [];
	const tuicrResponse = `I reviewed your code and have the following comments. Please address them.

Comment types: ISSUE (must be fixed)

## Local tuicr Comments

1. **[ISSUE]** \`a.ts:2\` - Fix this
`;
	const pi = {
		registerCommand: (_name: string, command: any) => (handler = command.handler),
		exec: async (command: string, args: string[]) => {
			assert.equal(command, "herdr");
			herdrCalls.push(args);
			if (args[1] === "split") {
				const environment = args.filter((_arg, index) => args[index - 1] === "--env");
				marker = environment.find((value) => value.startsWith("PI_TUICR_MARKER="))!.split("=")[1];
				outputFile = environment.find((value) => value.startsWith("PI_TUICR_OUTPUT="))!.split("=")[1];
				return { code: 0, stderr: "", stdout: JSON.stringify({ result: { pane: { pane_id: "new-pane" } } }) };
			}
			if (args[1] === "run") await writeFile(outputFile, tuicrResponse);
			if (args[1] === "wait-output") {
				return { code: 0, stderr: "", stdout: JSON.stringify({ result: { matched_line: `${marker}:0` } }) };
			}
			return { code: 0, stderr: "", stdout: "" };
		},
		sendMessage: (message: any, options: any) => (sent = { message, options }),
	};
	tuicrExtension(pi as any);

	const originalPane = process.env.HERDR_PANE_ID;
	process.env.HERDR_PANE_ID = "source-pane";
	try {
		await handler("--working-tree", {
			mode: "tui",
			cwd: "/repo",
			waitForIdle: async () => {},
			ui: { notify: () => {} },
		});
	} finally {
		if (originalPane === undefined) delete process.env.HERDR_PANE_ID;
		else process.env.HERDR_PANE_ID = originalPane;
	}

	assert.deepEqual(herdrCalls[0].slice(0, 8), [
		"pane",
		"split",
		"--pane",
		"source-pane",
		"--direction",
		"right",
		"--cwd",
		"/repo",
	]);
	assert.ok(herdrCalls[0].includes("--focus"));
	assert.match(herdrCalls[1][3], /^tuicr --stdout --working-tree > "\$PI_TUICR_OUTPUT";/);
	assert.deepEqual(herdrCalls.at(-1), ["pane", "close", "new-pane"]);
	assert.equal(sent.message.content, tuicrResponse);
	assert.deepEqual(sent.options, { deliverAs: "nextTurn" });
});
