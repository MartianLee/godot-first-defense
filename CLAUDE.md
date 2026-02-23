# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

**First Defense** — A 2.5D roguelike tower defense game built with Godot 4.6 (Mobile profile). The game features real-time unit placement, autobattler-style unit merging, and elemental synergies.

## Commands

This is a Godot project with no external build system. All development happens through the Godot Editor or CLI.

```bash
# Run the project (opens editor)
godot --path .

# Run the game directly (headless editor launch)
godot --path . scenes/Main.tscn

# Export (requires export templates installed)
godot --path . --export-release "Android" ./build/first-defense.apk
```

In debug builds (`OS.is_debug_build()`), the game auto-starts without the Start screen. In release builds, the Start screen is shown and the scene tree is paused until the player presses Start.

## Architecture

### Autoloads (Singletons)

Two global singletons are registered in `project.godot`:

- **`GameEvents`** (`scripts/GameEvents.gd`) — Signal bus. All cross-system communication goes through this. Systems emit signals here; other systems connect to them. No direct references between managers.
- **`UnitManager`** (`scripts/UnitManager.gd`) — Manages unit combination (3 same-class/same-star units → upgrade) and synergy calculation. Called by `PlacementManager` on drop and by `Unit` on death.

### Scene Structure

`scenes/Main.tscn` is the single gameplay scene containing:
- Manager nodes: `WaveManager`, `ShopManager`, `PlacementManager`
- World nodes: `Base` (cabin), `Path3D` (enemy route), `CameraController`
- HUD: `CanvasLayer` with all UI

### Manager Responsibilities

| Script | Node Type | Role |
|---|---|---|
| `WaveManager.gd` | Node3D | Phase state machine (Preparation ↔ Wave). Spawns enemies into `Path3D`. Scales enemy stats per wave. |
| `ShopManager.gd` | Node | Tracks gold, generates 5 random shop slots, triggers `PlacementManager` drag on purchase. |
| `PlacementManager.gd` | Node3D | Raycasts mouse/touch to handle unit drag-and-drop. Prevents placement on the enemy path. Calls `UnitManager.check_combination()` on drop. |
| `HUD.gd` | CanvasLayer | Renders all UI by reacting to `GameEvents` signals. Shows unit info panel on hover/click. Manages Start/GameOver overlays. |
| `CameraController.gd` | Camera3D | Orthographic quarterView camera. Handles single-finger pan and two-finger pinch-to-zoom. Defers to `PlacementManager` when dragging a unit. |

### Entity Scripts

- **`Unit.gd`** (`CharacterBody3D`) — Added to group `"Unit"`. Has `ClassType` (WARRIOR/ARCHER/MAGE/GUNNER) and `ElementType` (FIRE/ICE/ELECTRIC/EARTH). Uses `Area3D` (`DetectionArea`) to find targets. Warriors attack in melee; ranged classes instantiate `Projectile.tscn`. Applies synergy buffs received via `GameEvents.synergy_updated`.
- **`Enemy.gd`** (`PathFollow3D`) — Added to group `"Enemy"`. Moves along `Path3D` by incrementing `progress`. Supports `apply_slow()` for Ice synergy. Emits `GameEvents.gold_earned` on death, `GameEvents.base_damaged` on reaching the end.
- **`Base.gd`** (Node3D) — Listens to `GameEvents.base_damaged`. Emits `GameEvents.game_over` when health reaches 0.

### Collision Layers

| Layer | Purpose |
|---|---|
| 1 | Ground — used for raycast placement target |
| 2 | Units — used for unit selection/hover raycasts |
| 3 | Enemies — used for projectile hit detection |

### Elemental Synergy System

Synergies activate when 2+ units of the same element are on the field. `UnitManager.update_synergies()` counts elements across all non-dragging `"Unit"` group members and emits `GameEvents.synergy_updated`. Each `Unit` applies its own buffs in `_on_synergy_updated()`.

| Element | Effect (2+ units) |
|---|---|
| FIRE | +30% Attack Damage |
| ICE | Slow enemies on hit |
| ELECTRIC | +30% Attack Speed |
| EARTH | +30% Max HP |

### Unit Cost / Sell Refund

Base costs by class: Warrior 15g, Archer 20g, Mage 30g, Gunner 25g. Stars multiply value by `3^(stars-1)`. Sell refund is 70% of total value.

### Key Conventions

- All inter-system events go through `GameEvents` signals, not direct node references.
- Managers find each other via `get_tree().root.find_child("NodeName", true, false)` — avoid caching these across frames.
- `EnemySpawner.gd` is an older standalone spawner; `WaveManager.gd` is the active wave controller used in `Main.tscn`.
- CSG nodes (`CSGBox`, `CSGCylinder`) are used in prototyping but should be replaced with `ArrayMesh` or Blender assets before mobile release (see PRD §7.4).
