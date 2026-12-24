// Plays the real game, headless, through the MCP server.
//   GODOT=/path/to/godot node --test mcp/
import { describe, test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { createInterface } from "node:readline";
import { fileURLToPath } from "node:url";

const SERVER = fileURLToPath(new URL("server.mjs", import.meta.url));

/** A minimal MCP client. */
function connect(t, env = {}) {
  const child = spawn(process.execPath, [SERVER], { env: { ...process.env, ...env }, stdio: ["pipe", "pipe", "inherit"] });
  t.after(() => child.kill());
  const waiting = new Map();
  let lastId = 0;
  createInterface({ input: child.stdout }).on("line", (line) => {
    const message = JSON.parse(line); // anything else on stdout breaks the protocol
    waiting.get(message.id)?.(message);
  });
  const request = (method, params = {}) => new Promise((resolve) => {
    waiting.set(++lastId, resolve);
    child.stdin.write(JSON.stringify({ jsonrpc: "2.0", id: lastId, method, params }) + "\n");
  });
  const call = async (name, args = {}) => {
    const { result } = await request("tools/call", { name, arguments: args });
    return { failed: result.isError === true, text: result.content[0].text, content: result.content };
  };
  const state = async (name, args) => {
    const answer = await call(name, args);
    assert.equal(answer.failed, false, answer.text);
    return JSON.parse(answer.text);
  };
  return { child, request, call, state };
}

describe("MCP server", { concurrency: true, timeout: 60_000 }, () => {

test("introduces itself and lists its tools", async (t) => {
  const { child, request } = connect(t);
  const hello = await request("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "test", version: "1" } });
  assert.equal(hello.result.protocolVersion, "2025-06-18");
  assert.equal(hello.result.serverInfo.name, "first-defense");
  const future = await request("initialize", { protocolVersion: "2099-01-01", capabilities: {} });
  assert.equal(future.result.protocolVersion, "2025-11-25");
  const { result } = await request("tools/list");
  assert.ok(result.tools.length >= 10);
  for (const tool of result.tools) {
    assert.equal(tool.inputSchema.type, "object", tool.name);
    assert.ok(tool.description.length > 20, tool.name);
  }
  assert.equal((await request("server/discover")).error.code, -32601);
  child.stdin.end();
});

test("explains what is missing instead of failing silently", async (t) => {
  const { child, call } = connect(t, { GODOT: "/does/not/exist" });
  const early = await call("get_state");
  assert.ok(early.failed);
  assert.match(early.text, /start_game/);
  const noGodot = await call("start_game", { headless: true });
  assert.ok(noGodot.failed);
  assert.match(noGodot.text, /GODOT/);
  child.stdin.end();
});

test("plays the first wave", async (t) => {
  const { child, call, state } = connect(t);
  let game = await state("start_game", { headless: true });
  assert.equal(game.phase, "preparation");

  const slot = game.shop.find((s) => s.price <= game.gold).slot;
  game = await state("buy_unit", { slot, x: 6.5, z: -6.5 });
  assert.equal(game.units.length, 1);
  assert.ok(game.units[0].path_in_range > 0);
  const { id } = game.units[0];
  game = await state("move_unit", { unit_id: id, x: 6, z: -6 });
  assert.equal(game.units[0].x, 6);

  const tooExpensive = await call("upgrade_cabin");
  assert.equal(tooExpensive.failed, game.gold < game.upgrade_cabin_price);
  const badArguments = await call("sell_unit", {});
  assert.ok(badArguments.failed);
  assert.match(badArguments.text, /unit_id/);
  assert.ok((await call("take_screenshot")).failed, "no picture in headless mode");

  game = await state("start_wave");
  assert.equal(game.phase, "wave");
  for (let i = 0; i < 4 && game.wave === 1 && game.phase !== "game_over"; i++) {
    game = await state("advance_time", { seconds: 60 });
  }
  assert.equal(game.wave, 2, JSON.stringify(game));

  // A second start_game begins a new run in the same window.
  game = await state("start_game", { headless: true });
  assert.equal(game.wave, 1);
  assert.equal(game.units.length, 0);

  assert.equal((await call("stop_game")).failed, false);
  assert.ok((await call("get_state")).failed);
  child.stdin.end();
});

test("takes the game down with it", async (t) => {
  const { child, state } = connect(t);
  await state("start_game", { headless: true });
  const pid = Number(execFileSync("pgrep", ["-P", String(child.pid)], { encoding: "utf8" }));
  assert.ok(pid > 0);
  child.stdin.end();
  await new Promise((resolve) => child.on("exit", resolve));
  await new Promise((resolve) => setTimeout(resolve, 1000));
  assert.throws(() => process.kill(pid, 0), "the game should be closed");
});

});
