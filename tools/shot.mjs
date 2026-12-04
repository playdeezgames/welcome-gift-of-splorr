// Screenshot the game's canvas through headless Chrome over the DevTools protocol (no packages; Node 24).
// Usage: node tools/shot.mjs <url> <out.png> [scale]
// Serve build/web first. The canvas is read with toDataURL, then scaled up by whole pixels with
// nearest-neighbour in a second canvas so the PNG stays crisp.
import { spawn } from "node:child_process";
import { writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [url, out, scaleArg] = process.argv.slice(2);
const scale = parseInt(scaleArg || "3", 10);
const port = 9300 + Math.floor(Math.random() * 500);
const profile = mkdtempSync(join(tmpdir(), "wgos-chrome-"));
const chrome = spawn("google-chrome", [
	"--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
	`--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, "--window-size=900,900", "about:blank",
], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

try {
	let targets;
	for (let i = 0; i < 50; i++) {
		try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await sleep(100); }
	}
	const page = targets.find((t) => t.type === "page");
	const ws = new WebSocket(page.webSocketDebuggerUrl);
	await new Promise((r) => ws.addEventListener("open", r, { once: true }));
	let id = 0;
	const pending = new Map();
	ws.addEventListener("message", (e) => {
		const m = JSON.parse(e.data);
		if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
	});
	const send = (method, params = {}) => new Promise((r) => { const n = ++id; pending.set(n, r); ws.send(JSON.stringify({ id: n, method, params })); });
	await send("Page.enable");
	await send("Page.navigate", { url });
	await sleep(2500); // real time: wasm, tileset and font load, frames draw
	const res = await send("Runtime.evaluate", {
		expression: `(() => { const c = document.getElementById("canvas"); const k = ${scale};
			const b = document.createElement("canvas"); b.width = c.width * k; b.height = c.height * k;
			const g = b.getContext("2d"); g.imageSmoothingEnabled = false; g.drawImage(c, 0, 0, b.width, b.height);
			return b.toDataURL("image/png"); })()`,
		returnByValue: true,
	});
	const data = res.result.result.value.split(",")[1];
	writeFileSync(out, Buffer.from(data, "base64"));
	console.log("wrote", out);
	ws.close();
} finally {
	chrome.kill();
}
