# First Defense

**A cozy forest tower defense: merge animal friends and keep the mushrooms away from the cabin.**

[**▶ Play in the browser**](https://martianlee.github.io/godot-first-defense/) · [한국어](README.kr.md)

![Battle on the grassland](documents/screenshots/battle.jpg)

| Boss wave in the volcanic lands | Lobby |
| --- | --- |
| ![Boss wave](documents/screenshots/boss.jpg) | ![Lobby](documents/screenshots/lobby.jpg) |

## The game

- **15 animal units, 6 kinds of mushrooms.** Every one has its own model and ability.
- **Merge three of a kind** into a stronger one, up to 3 stars.
- **Six synergies** (nature, guardian, poison, chain, music, beast) reward a mixed team.
- **Waves with character**: rushes, swarms, tough elites and a boss every 10 waves.
- **Relics** every 5 waves and a **new map** every 10.
- **Permanent growth**: essence from each run buys skills in the lobby.

## Install it on your phone

The web version is an installable app. It opens full screen in landscape and also works offline.

1. Open <https://martianlee.github.io/godot-first-defense/> on the phone.
2. **iPhone (Safari)**: Share → *Add to Home Screen*. **Android (Chrome)**: ⋮ → *Install app* or *Add to Home screen*.
3. Start it once from the new icon while online. After that it runs without a connection.

New versions install themselves the next time you are in the lobby.

## Let an AI play (MCP)

[`mcp/server.mjs`](mcp/server.mjs) is an [MCP](https://modelcontextprotocol.io) server that lets an AI assistant play the real game while you watch. Game time stands still while the AI thinks.

You need [Node.js](https://nodejs.org) 18+ and [Godot](https://godotengine.org/download) 4.8+. There is nothing else to install.

**Claude Code**: open this folder and approve the `first-defense` server; [`.mcp.json`](.mcp.json) is already set up. To use it from any folder:

```bash
claude mcp add --env GODOT=/path/to/godot --scope user first-defense -- node /path/to/godot-first-defense/mcp/server.mjs
```

**Other MCP clients**:

```json
{
  "mcpServers": {
    "first-defense": {
      "command": "node",
      "args": ["/path/to/godot-first-defense/mcp/server.mjs"],
      "env": { "GODOT": "/path/to/godot" }
    }
  }
}
```

`GODOT` is only needed when Godot is not found by itself. Then ask: *"Play First Defense and get as far as you can."*

| Tool | What it does |
| --- | --- |
| `start_game` | New run in a window, or `headless` for full speed without a picture |
| `get_guide`, `get_state` | Rules and unit abilities; everything about the current situation |
| `buy_unit`, `move_unit`, `sell_unit` | Build the team |
| `reroll_shop`, `upgrade_cabin` | Spend gold on better choices |
| `start_wave`, `advance_time` | Let the game run; stops when there is something to decide |
| `choose_relic` | Pick one of the offered relics |
| `take_screenshot`, `stop_game` | See the game; close it |

The AI has its own save file, so your records are not touched.

## Development

Open `project.godot` with Godot 4.8 and press *Run*. After changing a character in `UnitMeshBuilder.gd`, run `godot --path . res://tools/render_portraits.tscn` to redraw the shop pictures. Pushing to `main` deploys the web version to GitHub Pages.

```bash
# Game logic, against the real main scene
godot --headless --fixed-fps 60 --path . res://tests/regression.tscn

# MCP server: starts the game and plays the first wave
node --test mcp/server.test.mjs
```

```text
scenes/      Lobby, main scene, units, enemies
scripts/     Game logic
  GameEvents, UnitManager, SkillTree, RelicManager   shared state and signals
  WaveManager, ShopManager, PlacementManager, MapManager, HUD   one run of the game
  CartoonMesh, UnitMeshBuilder, EnemyMeshBuilder     characters built in code
  AgentPlayer                                        commands for the AI player
mcp/         MCP server
tests/       Regression tests
web/         Offline page of the web app
documents/   Requirements (PRD), technical design (TDD), screenshots
```

```mermaid
flowchart LR
    AI[AI assistant] <-->|MCP, stdio| Server[mcp/server.mjs]
    Server <-->|local socket| Agent[AgentPlayer]
    Agent --> Managers[Wave, Shop, Placement<br/>and Map managers]
    Player[Player] --> HUD --> Managers
    Managers <--> Events[GameEvents signals]
    Managers --> Units --> Enemies
    Events --> HUD
```
