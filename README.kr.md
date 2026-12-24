# First Defense

**동물 친구들을 합체시켜 숲속 오두막을 버섯 군단에게서 지키는 타워 디펜스입니다.**

[**▶ 브라우저에서 바로 플레이**](https://martianlee.github.io/godot-first-defense/) · [English](README.md)

![초원 전투](documents/screenshots/battle.jpg)

| 화산 지대의 보스 웨이브 | 로비 |
| --- | --- |
| ![보스 웨이브](documents/screenshots/boss.jpg) | ![로비](documents/screenshots/lobby.jpg) |

## 게임 소개

- **동물 유닛 15종과 버섯 적 6종.** 생김새와 능력이 모두 다릅니다.
- **같은 유닛 셋을 모으면 합체**해 최대 3성까지 강해집니다.
- **시너지 6종**(자연, 수호, 독, 연쇄, 음악, 야수)이 있어 여러 유닛을 섞을수록 유리합니다.
- **웨이브마다 다른 적**: 빠른 러시, 물량 군세, 단단한 정예가 나오고 10웨이브마다 보스가 등장합니다.
- **5웨이브마다 유물**을 고르고, **10웨이브마다 맵**이 바뀝니다.
- **영구 성장**: 한 판이 끝나면 얻는 정수로 로비에서 스킬을 올립니다.

## 휴대폰에 설치하기

웹 버전을 앱처럼 설치할 수 있습니다. 가로 전체 화면으로 열리고 오프라인에서도 실행됩니다.

1. 휴대폰에서 <https://martianlee.github.io/godot-first-defense/>를 엽니다.
2. **아이폰(Safari)**: 공유 → *홈 화면에 추가*. **안드로이드(Chrome)**: ⋮ → *앱 설치* 또는 *홈 화면에 추가*.
3. 인터넷에 연결된 상태에서 새 아이콘으로 한 번 실행합니다. 그다음부터는 오프라인에서도 됩니다.

새 버전은 로비에 있을 때 자동으로 적용됩니다.

## AI에게 플레이시키기 (MCP)

[`mcp/server.mjs`](mcp/server.mjs)는 AI가 실제 게임을 플레이하게 해 주는 [MCP](https://modelcontextprotocol.io) 서버입니다. 게임 창이 열려 AI가 플레이하는 모습을 볼 수 있고, AI가 생각하는 동안에는 게임 시간이 멈춥니다.

[Node.js](https://nodejs.org) 18 이상과 [Godot](https://godotengine.org/download) 4.8 이상이 필요합니다. 그 밖에 설치할 것은 없습니다.

**Claude Code**: 이 폴더를 열고 `first-defense` 서버를 승인하면 됩니다. 설정은 [`.mcp.json`](.mcp.json)에 들어 있습니다. 다른 폴더에서도 쓰려면 다음 명령으로 등록합니다.

```bash
claude mcp add --env GODOT=/path/to/godot --scope user first-defense -- node /path/to/godot-first-defense/mcp/server.mjs
```

**다른 MCP 클라이언트**:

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

`GODOT`은 Godot을 자동으로 찾지 못할 때만 적습니다. 연결한 뒤 *"First Defense를 최대한 멀리까지 플레이해 줘"* 라고 말하면 됩니다.

| 도구 | 하는 일 |
| --- | --- |
| `start_game` | 창을 띄워 새 판을 시작합니다. `headless`로 하면 화면 없이 빠르게 진행합니다 |
| `get_guide`, `get_state` | 규칙과 유닛 능력, 현재 상황을 알려 줍니다 |
| `buy_unit`, `move_unit`, `sell_unit` | 유닛을 사고, 옮기고, 팝니다 |
| `reroll_shop`, `upgrade_cabin` | 상점을 새로 고치거나 오두막을 올립니다 |
| `start_wave`, `advance_time` | 게임을 진행합니다. 결정할 일이 생기면 멈춥니다 |
| `choose_relic` | 제시된 유물 중 하나를 고릅니다 |
| `take_screenshot`, `stop_game` | 화면을 보거나 게임을 닫습니다 |

AI는 세이브 파일을 따로 쓰므로 내 기록은 바뀌지 않습니다.

## 개발

Godot 4.8로 `project.godot`을 열고 *실행*을 누릅니다. `UnitMeshBuilder.gd`에서 캐릭터를 고쳤다면 `godot --path . res://tools/render_portraits.tscn`으로 상점 그림을 다시 만듭니다. `main`에 푸시하면 웹 버전이 GitHub Pages에 배포됩니다.

```bash
# 실제 메인 씬으로 게임 로직 검사
godot --headless --fixed-fps 60 --path . res://tests/regression.tscn

# MCP 서버 검사: 게임을 띄워 1웨이브를 플레이
node --test mcp/server.test.mjs
```

```text
scenes/      로비, 메인 씬, 유닛, 적
scripts/     게임 로직
  GameEvents, UnitManager, SkillTree, RelicManager   공용 상태와 시그널
  WaveManager, ShopManager, PlacementManager, MapManager, HUD   한 판의 진행
  CartoonMesh, UnitMeshBuilder, EnemyMeshBuilder     코드로 만드는 캐릭터
  AgentPlayer                                        AI 플레이어용 명령
mcp/         MCP 서버
tests/       회귀 테스트
web/         웹 앱의 오프라인 안내 페이지
documents/   요구사항(PRD), 기술 설계(TDD), 스크린샷
```
