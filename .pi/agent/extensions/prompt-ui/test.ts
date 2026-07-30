import assert from "node:assert/strict";
import { visibleWidth } from "@earendil-works/pi-tui";
import { cacheHitRatio, findBottomBorder, formatRepository, renderBorder, renderLine } from "./index.ts";

const plain = (text: string) => text;
const border = renderBorder("  /repo  ", "  ctx 10% · cache 90%  ", 40, plain);
const footer = renderLine("  git:main", "extensions  ", 30);

assert.equal(visibleWidth(border), 40);
assert.ok(border.startsWith("─  /repo  "));
assert.ok(border.endsWith("  ctx 10% · cache 90%  ─"));
assert.equal(visibleWidth(renderBorder("too long", "right", 4, plain)), 4);
assert.equal(visibleWidth(footer), 30);
assert.ok(footer.startsWith("  git:main"));
assert.ok(footer.endsWith("extensions  "));
assert.equal(cacheHitRatio(100, 800, 100), 80);
assert.equal(cacheHitRatio(0, 0, 0), undefined);
assert.equal(findBottomBorder(["────", "text", "\x1b[90m────\x1b[39m", "/reload"], 4), 2);
assert.equal(formatRepository("https://github.com/acme/widgets.git"), "acme / widgets");
assert.equal(formatRepository("git@github.com:acme/widgets.git"), "acme / widgets");
assert.equal(formatRepository("not-a-repository"), undefined);

export default function () {}
