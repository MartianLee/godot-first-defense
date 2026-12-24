# First Defense

`First Defense`는 Godot 4.8 기반의 2.5D 로그라이크 타워 디펜스 프로토타입입니다.  
동물 유닛 조합, 태그 시너지, 실시간 배치, 메타 성장(스킬 트리/유물)을 중심으로 설계되었습니다.

## 핵심 특징

- 로비 → 전투 → 결과로 이어지는 런 기반 루프
- 유닛 3합체(성급 업) + 태그 시너지(자연/수호/독/연쇄/음악/야수)
- 실시간 배치/이동 + 상점 리롤/기지 레벨업 경제 시스템
- 웨이브 타입(러시/정예/군세/보스) 기반 난이도 변주
- 스테이지 전환(MapManager)과 런 단위 유물 시스템(RelicManager)
- 런 간 영구 성장(SkillTree Autoload, `user://meta_progress.cfg`)

## 게임 흐름

1. `Lobby.tscn`에서 스킬 트리/기록 확인 후 시작
2. `Main.tscn`에서 준비 단계와 전투 웨이브 반복
3. 오두막 파괴 시 결과 패널에서 정수 획득 후 로비 복귀

## 아키텍처 (Mermaid)

```mermaid
flowchart TD
    Lobby[Lobby.tscn<br/>LobbyUI.gd] -->|게임 시작| Main[Main.tscn]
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

## 디렉터리 개요

```text
.
├─ scenes/          # Lobby, Main, Unit, Enemy 등 씬
├─ scripts/         # 게임 로직 GDScript
├─ assets/          # 아이콘, 모델, BGM, 스플래시
├─ documents/       # PRD / TDD 문서
├─ ios/             # iOS export/Xcode 관련 파일
├─ project.godot    # Godot 프로젝트 설정
└─ export_presets.cfg
```

## 실행 방법

1. Godot Engine `4.8` 설치
2. 프로젝트 열기: `project.godot`
3. 에디터에서 `Run` 실행  
   기본 시작 씬: `res://scenes/Lobby.tscn`

## 테스트

```bash
godot --headless --fixed-fps 60 --path . res://tests/regression.tscn
```

실제 `Main.tscn`으로 회귀 테스트를 실행합니다(실패 시 종료 코드 1). 기존 세이브 파일은 건드리지 않습니다.

## 문서

- 요구사항: `documents/PRD.md`
- 기술 설계: `documents/TDD.md`

