import { stripVTControlCharacters } from "node:util";
import { CustomEditor, type ExtensionAPI, type ExtensionContext } from "@earendil-works/pi-coding-agent";
import { truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";

export function renderLine(left: string, right: string, width: number, fill = " "): string {
	const rightText = truncateToWidth(right, width, "");
	const leftText = truncateToWidth(left, Math.max(0, width - visibleWidth(rightText)), "");
	return leftText + fill.repeat(Math.max(0, width - visibleWidth(leftText) - visibleWidth(rightText))) + rightText;
}

export function renderBorder(
	left: string,
	right: string,
	width: number,
	color: (text: string) => string,
): string {
	if (width <= 0) return "";
	if (width === 1) return color("─");

	const rightText = truncateToWidth(right, width - 2, "");
	const leftText = truncateToWidth(left, Math.max(0, width - 2 - visibleWidth(rightText)), "");
	const gap = color("─".repeat(Math.max(0, width - 2 - visibleWidth(leftText) - visibleWidth(rightText))));
	return color("─") + leftText + gap + rightText + color("─");
}

export function findBottomBorder(lines: string[], width: number): number {
	const border = "─".repeat(width);
	return lines.findIndex((line, index) => index > 0 && stripVTControlCharacters(line) === border);
}

export function cacheHitRatio(input: number, cacheRead: number, cacheWrite: number): number | undefined {
	const promptTokens = input + cacheRead + cacheWrite;
	return promptTokens ? (100 * cacheRead) / promptTokens : undefined;
}

export function formatRepository(remote: string): string | undefined {
	let path = remote.trim();
	try {
		path = new URL(path).pathname;
	} catch {
		path = path.replace(/^[^@/\s]+@[^:/\s]+:/, "");
	}
	const parts = path.replace(/\.git\/?$/, "").split("/").filter(Boolean);
	return parts.length >= 2 ? `${parts.at(-2)} / ${parts.at(-1)}` : undefined;
}

function formatMetrics(ctx: ExtensionContext): string {
	const context = ctx.getContextUsage();
	const contextLabel =
		context?.percent == null ? "ctx ?" : `ctx ${Math.round(context.percent)}%/${Math.round(context.contextWindow / 1000)}k`;
	const latest = ctx.sessionManager
		.getBranch()
		.findLast((entry) => entry.type === "message" && entry.message.role === "assistant");
	const usage = latest?.type === "message" && latest.message.role === "assistant" ? latest.message.usage : undefined;
	const cacheRatio = usage ? cacheHitRatio(usage.input, usage.cacheRead, usage.cacheWrite) : undefined;
	const cacheLabel = cacheRatio === undefined ? "cache ?" : `cache ${cacheRatio.toFixed(1)}%`;
	return `${contextLabel} · ${cacheLabel}`;
}

export default function (pi: ExtensionAPI) {
	let requestRender: (() => void) | undefined;

	pi.on("session_start", (_event, ctx) => {
		let location = ctx.cwd;
		class PromptEditor extends CustomEditor {
			render(width: number): string[] {
				const lines = super.render(width);
				const bottomBorder = findBottomBorder(lines, width);
				if (bottomBorder < 0) return lines;

				const border = (text: string) => this.borderColor(text);
				const muted = (text: string) => ctx.ui.theme.fg("muted", `  ${text}  `);
				const model = ctx.model
					? `${ctx.model.provider}/${ctx.model.id} · ${pi.getThinkingLevel()}`
					: "no model";

				lines[0] = renderBorder(muted(location), muted(formatMetrics(ctx)), width, border);
				lines[bottomBorder] = renderBorder("", muted(model), width, border);
				return lines;
			}
		}

		ctx.ui.setEditorComponent((tui, theme, keybindings) => {
			requestRender = () => tui.requestRender();
			return new PromptEditor(tui, theme, keybindings);
		});
		void pi.exec("git", ["remote", "get-url", "origin"], { cwd: ctx.cwd }).then((result) => {
			if (result.code === 0) location = formatRepository(result.stdout) ?? location;
			requestRender?.();
		});
		ctx.ui.setFooter((tui, theme, footerData) => {
			const unsubscribe = footerData.onBranchChange(() => tui.requestRender());
			return {
				dispose: unsubscribe,
				invalidate() {},
				render(width: number): string[] {
					const branch = footerData.getGitBranch();
					const left = branch ? theme.fg("muted", `   ${branch}`) : "";
					const statuses = [...footerData.getExtensionStatuses().values()].filter(Boolean).join(" · ");
					const right = statuses ? `${statuses}  ` : "";
					return left || right ? [renderLine(left, right, width)] : [];
				},
			};
		});
	});
}
