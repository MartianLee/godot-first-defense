#!/usr/bin/env node
// MCP server that lets an AI play First Defense.
//
// It speaks MCP on stdin/stdout, starts the real game with Godot and passes
// commands on to scripts/AgentPlayer.gd over a local socket. No dependencies.
//
//   GODOT  path of the Godot 4.8+ program (default: found automatically)

import { execFile, spawn } from "node:child_process";
import { existsSync } from "node:fs";
import { createServer } from "node:net";
import { dirname, join } from "node:path";
import { createInterface } from "node:readline";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const run = promisify(execFile);
const PROJECT = dirname(dirname(fileURLToPath(import.meta.url)));
const PROTOCOLS = ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"];
const START_TIMEOUT_MS = 30_000;

const INSTRUCTIONS = `First Defense is a tower defense game: keep the cabin alive for as many waves as possible.
Call start_game, then get_guide once for the rules. Game time stands still between calls, so take your time.
A typical wave: buy_unit / move_unit / reroll_shop / upgrade_cabin, then start_wave, then advance_time (15-30 seconds per call,
spending the gold you earned in between) until it reports "next_preparation". When the phase is "choose_relic", call choose_relic.`;

// ── Tools ────────────────────────────────────────────────────────────────────

const integer = (description) => ({ type: "integer", description });
const number = (description, limits = {}) => ({ type: "number", description, ...limits });
const X = number("Position from left (-9) to right (9)", { minimum: -9, maximum: 9 });
const Z = number("Position from the back (-9) to the front (9)", { minimum: -9, maximum: 9 });

// command: what AgentPlayer.gd calls it
const TOOLS = [
  {
    name: "start_game", handler: startGame,
    description: "Start a new run and return the game state. Opens the game in a window so that people can watch; an earlier run is abandoned.",
    properties: {
      headless: { type: "boolean", description: "Run without a window, much faster than real time. Default: false" },
      speed: number("Game speed in the window while time advances. Default: 3", { minimum: 0.5, maximum: 4 }),
    },
  },
  { name: "get_guide", command: "guide", description: "The rules, and every unit with its stats, ability and synergy tags. Read this once before playing." },
  { name: "get_state", command: "state", description: "The current game state: phase, wave, gold, shop, units, synergies, leading enemies and the enemy path. Every other tool returns it too." },
  {
    name: "buy_unit", command: "buy_unit", required: ["slot", "x", "z"],
    description: "Buy the unit in a shop slot and place it. If the spot is taken it goes to the nearest free one. 'path_in_range' of the unit in the result tells how much of the enemy path it reaches: more is better. A third equal unit merges with the other two.",
    properties: { slot: integer("Shop slot, starting at 0"), x: X, z: Z },
  },
  {
    name: "move_unit", command: "move_unit", required: ["unit_id", "x", "z"],
    description: "Move a unit to another spot. Free, and possible at any time, even during a wave.",
    properties: { unit_id: integer("The unit's id in the game state"), x: X, z: Z },
  },
  {
    name: "sell_unit", command: "sell_unit", required: ["unit_id"],
    description: "Sell a unit for its 'sell_value' and free its slot.",
    properties: { unit_id: integer("The unit's id in the game state") },
  },
  { name: "reroll_shop", command: "reroll", description: "Pay 'reroll_price' gold for a new selection of units in the shop." },
  { name: "upgrade_cabin", command: "upgrade_cabin", description: "Pay 'upgrade_cabin_price' gold for the next cabin level: 2 more unit slots and stronger units in the shop from the next reroll on." },
  { name: "start_wave", command: "start_wave", description: "End the preparation phase and start the wave now. Use advance_time afterwards to let it play." },
  {
    name: "advance_time", command: "advance",
    description: "Let game time pass. Stops early when the wave is cleared and the next preparation begins, when a relic can be chosen, or when the cabin falls. The preparation countdown runs too: at 0 the wave starts by itself.",
    properties: { seconds: number("Game seconds to play. Default: 10", { minimum: 0.1, maximum: 60 }) },
  },
  {
    name: "choose_relic", command: "choose_relic", required: ["index"],
    description: "Take one of the offered relics while the phase is 'choose_relic'.",
    properties: { index: integer("Position in 'relic_choices', starting at 0") },
  },
  { name: "take_screenshot", command: "screenshot", description: "A picture of the game window as it is now. Not available in headless mode." },
  { name: "stop_game", handler: stopGame, description: "Close the game window and end the run." },
];

async function callTool(name, args) {
  const tool = TOOLS.find((t) => t.name === name);
  if (!tool) throw new Error(`Unknown tool '${name}'.`);
  for (const key of tool.required ?? []) {
    if (typeof args[key] !== "number") throw new Error(`'${key}' is required and must be a number.`);
  }
  const result = tool.handler ? await tool.handler(args) : await send(tool.command, args);
  if (result.error) throw new Error(result.error);
  if (result.jpeg) return [{ type: "image", data: result.jpeg, mimeType: "image/jpeg" }];
  return [{ type: "text", text: JSON.stringify(result) }];
}

// ── The game process ─────────────────────────────────────────────────────────

let game = null; // { child, socket, headless, waiting: Map(id -> {resolve, reject}) }
let lastId = 0;

async function startGame({ headless = false, speed = 3 }) {
  if (game && game.headless !== headless) await stopGame();
  if (!game) await launch(headless);
  return send("new_game", { speed: headless ? 1 : speed });
}

async function stopGame() {
  const child = game?.child;
  if (child) {
    const closed = new Promise((resolve) => child.once("exit", resolve));
    child.kill();
    await closed;
  }
  return { stopped: true };
}

function send(command, args = {}) {
  if (!game) throw new Error("No game is running. Call start_game first.");
  const { socket, waiting } = game;
  const id = ++lastId;
  return new Promise((resolve, reject) => {
    waiting.set(id, { resolve, reject });
    socket.write(JSON.stringify({ id, command, args }) + "\n");
  });
}

async function launch(headless) {
  const godot = await findGodot();
  if (!existsSync(join(PROJECT, ".godot", "global_script_class_cache.cfg"))) {
    log("First start: importing the project, this takes a moment...");
    await run(godot, ["--headless", "--path", PROJECT, "--import"], { maxBuffer: 1 << 26 });
  }

  // The game connects back to us, so that it never listens on a port itself.
  const server = createServer();
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const child = spawn(godot, [
    "--path", PROJECT,
    ...(headless ? ["--headless", "--fixed-fps", "60"] : ["--resolution", "1280x720"]),
    "--", `--agent-port=${server.address().port}`,
  ], { stdio: ["ignore", "ignore", "pipe"] });
  let errors = "";
  child.stderr.on("data", (data) => { errors = (errors + data).slice(-2000); });

  try {
    const socket = await new Promise((resolve, reject) => {
      server.once("connection", resolve);
      child.once("error", reject);
      child.once("exit", () => reject(new Error(`The game closed right after the start.\n${errors}`)));
      setTimeout(() => reject(new Error(`The game did not answer within ${START_TIMEOUT_MS / 1000} s.\n${errors}`)), START_TIMEOUT_MS).unref();
    });
    const waiting = new Map();
    const started = { child, socket, headless, waiting };
    game = started;
    createInterface({ input: socket }).on("line", (line) => {
      const { id, result } = JSON.parse(line);
      waiting.get(id)?.resolve(result);
      waiting.delete(id);
    });
    socket.on("error", () => {}); // "exit" below reports it
    child.once("exit", () => {
      if (game === started) game = null;
      for (const { reject } of waiting.values()) reject(new Error("The game was closed. Call start_game to play again."));
    });
  } catch (error) {
    child.kill();
    throw error;
  } finally {
    server.close();
  }
}

async function findGodot() {
  const candidates = process.env.GODOT
    ? [process.env.GODOT]
    : ["godot", "godot4", "/Applications/Godot.app/Contents/MacOS/Godot"];
  const found = [];
  for (const path of candidates) {
    try {
      const version = (await run(path, ["--version"])).stdout.trim();
      const [major, minor] = version.split(".").map(Number);
      if (major === 4 && minor >= 8) return path;
      found.push(`${path} is version ${version}`);
    } catch {
      found.push(`${path} was not found`);
    }
  }
  throw new Error(`Godot 4.8 or newer is needed (${found.join("; ")}). Install it from https://godotengine.org/download or set the GODOT environment variable to its path.`);
}

// ── MCP over stdio ───────────────────────────────────────────────────────────

const log = (text) => process.stderr.write(`[first-defense] ${text}\n`);
const reply = (id, body) => process.stdout.write(JSON.stringify({ jsonrpc: "2.0", id, ...body }) + "\n");

async function handle({ id, method, params = {} }) {
  if (id === undefined) return; // notifications need no answer
  switch (method) {
    case "initialize":
      return reply(id, { result: {
        protocolVersion: PROTOCOLS.includes(params.protocolVersion) ? params.protocolVersion : PROTOCOLS[0],
        capabilities: { tools: {} },
        serverInfo: { name: "first-defense", title: "First Defense", version: "1.0.0" },
        instructions: INSTRUCTIONS,
      } });
    case "ping":
      return reply(id, { result: {} });
    case "tools/list":
      return reply(id, { result: { tools: TOOLS.map(({ name, description, properties = {}, required = [] }) => ({
        name, description, inputSchema: { type: "object", properties, required },
      })) } });
    case "tools/call":
      try {
        return reply(id, { result: { content: await callTool(params.name, params.arguments ?? {}) } });
      } catch (error) {
        return reply(id, { result: { content: [{ type: "text", text: error.message }], isError: true } });
      }
    default:
      return reply(id, { error: { code: -32601, message: `Method not found: ${method}` } });
  }
}

let queue = Promise.resolve(); // one call at a time, in order
createInterface({ input: process.stdin })
  .on("line", (line) => {
    let message;
    try {
      message = JSON.parse(line);
    } catch {
      return reply(null, { error: { code: -32700, message: "Parse error" } });
    }
    queue = queue.then(() => handle(message)).catch((error) => log(error.stack));
  })
  .on("close", () => process.exit());

for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => process.exit());
process.on("exit", () => game?.child.kill());
