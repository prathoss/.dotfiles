import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  pi.on("session_start", () => {
    pi.setActiveTools([
      ...new Set([...pi.getActiveTools(), "grep", "find", "ls", "mcp"]),
    ]);
  });
}
