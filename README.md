# First Defense

`First Defense` is a Godot 4.8-based 2.5D roguelike tower defense prototype.  
It focuses on unit combinations, tag-based synergies, real-time placement, and meta progression (skill tree + relics).

Korean README: [`README.kr.md`](README.kr.md)

## Key Features

- Run-based loop: Lobby -> Battle -> Result
- 3-unit merge (star upgrade) + tag synergies (Nature/Guardian/Poison/Chain/Music/Beast)
- Real-time placement/movement with shop reroll and base-level economy
- Wave-type difficulty variation (Rush/Elite/Swarm/Boss)
- Stage transition system (`MapManager`) and run-scoped relic system (`RelicManager`)
- Between-run permanent progression (`SkillTree` autoload, `user://meta_progress.cfg`)

## Gameplay Flow

1. Start in `Lobby.tscn` to review skill tree/progression and launch a run.
2. In `Main.tscn`, alternate between preparation and combat waves.
3. When the base is destroyed, collect essence in the result panel and return to the lobby.

## Architecture (Mermaid)

```mermaid
flowchart TD
    Lobby[Lobby.tscn<br/>LobbyUI.gd] -->|Start Run| Main[Main.tscn]
    Main -->|game_over / run_ended| Lobby

    subgraph Autoload
      GE[GameEvents.gd<br/>Global Signal Bus]
      ST[SkillTree.gd<br/>Meta Progression]
      UM[UnitManager.gd<br/>Synergy + Combination]
      RM[RelicManager.gd<br/>Run Relics]
    end

    subgraph Main Scene Managers
      WM[WaveManager.gd]
      SM[ShopManager.gd]
      PM[PlacementManager.gd]
      MM[MapManager.gd]
      HUD[HUD.gd]
    end

    WM --> Enemy[Enemy.tscn / Enemy.gd]
    SM --> Unit[Unit.tscn / Unit.gd]
    PM --> Unit
    Unit --> Projectile[Projectile.tscn / Projectile.gd]

    GE <--> WM
    GE <--> SM
    GE <--> PM
    GE <--> MM
    GE <--> HUD
    ST --> WM
    ST --> SM
    ST --> Unit
    RM --> WM
    RM --> SM
    RM --> Unit
    UM --> Unit
    Unit --> UM
```

## Directory Overview

```text
.
├─ scenes/          # Main game scenes (Lobby, Main, Unit, Enemy, ...)
├─ scripts/         # Core gameplay logic (GDScript)
├─ assets/          # Icons, models, BGM, splash images
├─ documents/       # PRD / TDD docs
├─ ios/             # iOS export and Xcode project files
├─ project.godot    # Godot project config
└─ export_presets.cfg
```

## Getting Started

1. Install Godot Engine `4.8`.
2. Open the project via `project.godot`.
3. Click `Run` in the editor.  
   Default entry scene: `res://scenes/Lobby.tscn`

## Tests

```bash
godot --headless --fixed-fps 60 --path . res://tests/regression.tscn
```

Runs the regression suite against the real `Main.tscn` (exit code 1 on failure). Your save file is not touched.

## Documents

- Requirements: `documents/PRD.md`
- Technical Design: `documents/TDD.md`
