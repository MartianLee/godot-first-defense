# [Project: First Defense] 기술 설계 문서 (TDD)

## 1. 시스템 아키텍처 개요
본 프로젝트는 Godot Engine의 노드 기반 구조와 **Signal-driven(신호 기반)** 아키텍처를 결합하여 시스템 간 결합도를 낮추고 확장성을 높였습니다.

### 1.1. 핵심 아키텍처 패턴
- **Global Signal Bus (GameEvents.gd)**: 싱글톤(Autoload)을 활용하여 전역적인 상태 변화(골드, 체력, 웨이브, 시너지, 정수)를 전파.
- **Manager-driven Logic**: 각 핵심 기능(Shop, Wave, Unit, Placement)을 전담하는 매니저 노드들이 `Main` 씬에 위치하여 중앙 제어.
- **Meta Singleton (SkillTree.gd)**: 런 간 영구 데이터(스킬 해금 상태, 정수)를 관리하는 Autoload. 씬 전환 후에도 상태를 유지하며, 각 시스템이 런 시작 시 이 싱글톤에서 버프 값을 읽어 적용.

### 1.2. 씬 구조 (Scene Flow)
```
[앱 실행]
    │
    ▼
scenes/Lobby.tscn         ← Phase 1: 로비. 스킬 트리 편집 및 게임 시작.
    │  [게임 시작] 버튼
    ▼
scenes/Main.tscn          ← Phase 2: 전투. 기존 게임플레이 씬.
    │  Base.die() → GameEvents.game_over 발생
    ▼
scenes/Main.tscn 내 EndPhasePanel 표시  ← Phase 3: 결과. 정수 지급 및 통계.
    │  [로비로 돌아가기] 버튼
    ▼
scenes/Lobby.tscn         ← 루프 반복
```

**씬 전환 방식**: `get_tree().change_scene_to_file()`을 사용. Autoload 싱글톤(`GameEvents`, `UnitManager`, `SkillTree`)은 씬 전환에 영향을 받지 않고 상태를 유지.

---

## 2. 주요 시스템 상세

### 2.1. 전투 및 엔티티 (Entities)
- **Unit (Animal Warrior)**: `CharacterBody3D` 기반. 2D 빌보드 스프라이트 사용. `Area3D`로 적을 감지하며, 클래스 및 시너지에 따른 속성 데미지를 연산. `_ready()` 시점에 `SkillTree` 싱글톤에서 영구 버프 배율을 읽어 스탯에 반영.
- **Enemy (Dark Soldier)**: `PathFollow3D` 기반. `Path3D` 경로를 따라 이동하며, 체력과 속도 정보를 보유. 빙결(Slow) 등 상태 이상 로직 포함. 사망 시 `GameEvents.enemy_defeated` 신호 발생.
- **Projectile**: 투사체 기반 공격 유닛들을 위한 물리 개체. 타겟 추적 및 충돌 판정.

### 2.2. 유닛 관리 및 조합 (UnitManager)
- **Combination**: 새로운 유닛 배치 시 전수 조사를 통해 동일 유닛 3개를 찾아 상위 성급으로 병합.
- **Synergy**: 전장에 배치된 유닛들의 원소(Element) 속성을 실시간 카운팅하여 버프 데이터를 모든 유닛 및 UI에 전파. 시너지 발동 임계값(기본 2)은 `SkillTree.get_synergy_threshold()` 로 읽어 '원소의 연결' 노드 효과를 반영.

### 2.3. 상점 및 경제 (ShopManager)
- **Random Slots**: 리롤(Reroll) 시 랜덤 시드 기반으로 클래스 및 원소를 조합한 5개의 유닛 생성.
- **Placement Linking**: 구매 즉시 `PlacementManager`의 드래그 상태로 연결하여 끊김 없는 사용자 경험 제공.
- **Starting Bonuses (스킬 트리 연동)**:
  - `_ready()` 시 `SkillTree.get_starting_gold_bonus()` 값을 초기 골드에 추가.
  - `SkillTree.is_unlocked("global_emergency_supply")` 가 `true` 이면 무작위 1성 유닛 1기를 무료로 필드에 배치.

### 2.4. 웨이브 및 게임 흐름 (WaveManager)
- **Phase State Machine**: `Preparation(준비)`과 `Wave(전투)` 상태를 전환.
- **Scaling Difficulty**: 웨이브 번호에 비례하여 적의 스탯(HP, Speed, Count)을 동적으로 증가시킴.
- **런 통계 추적**: 적 처치 수(`enemies_killed`)와 생존 웨이브 수(`current_wave`)를 내부적으로 누적. `game_over` 신호 수신 시 정수 획득량을 계산하여 `GameEvents.run_ended` 신호 발생.
  ```
  획득 정수 = (enemies_killed × 1) + (current_wave × 5)
  ```
- **스킬 트리 연동**:
  - 적 스폰 시 `SkillTree.is_unlocked("global_golden_forest")` 확인 → `enemy.gold_reward += 1`.
  - `GameEvents.wave_finished` 발생 시 `SkillTree.is_unlocked("global_cabin_regen")` 확인 → `GameEvents.base_healed.emit(1)`.

### 2.5. 메타 프로그레션 — 스킬 트리 (SkillTree.gd)

**역할**: Autoload 싱글톤. 모든 런에 걸쳐 영구적으로 유지되는 스킬 해금 상태와 정수 잔액을 관리.

#### 데이터 모델
```gdscript
# SkillTree.gd 내부 상태
var essence: int = 0           # 보유 정수
var total_spent: int = 0       # 누적 소비 정수 (리셋 비용 계산용)
var best_wave: int = 0         # 최고 기록

# 각 노드의 현재 레벨. 미해금 = 0.
var node_levels: Dictionary = {
    # Global
    "global_warrior_training": 0,   # max 3
    "global_forest_protection": 0,  # max 3
    "global_cabin_health": 0,       # max 3
    "global_ambush": 0,             # max 3
    "global_golden_forest": 0,      # max 1
    "global_emergency_supply": 0,   # max 1
    "global_cabin_regen": 0,        # max 1
    "global_elemental_link": 0,     # max 1
    # Warrior
    "warrior_steel_will": 0,        # max 2
    "warrior_berserker": 0,         # max 2
    "warrior_taunt": 0,             # max 1
    "warrior_aoe_strike": 0,        # max 1
    # Archer
    "archer_hawks_eye": 0,          # max 2
    "archer_rapid_fire": 0,         # max 2
    "archer_poison_arrow": 0,       # max 1
    "archer_pierce": 0,             # max 1
    # Mage
    "mage_concentration": 0,        # max 2
    "mage_amplification": 0,        # max 2
    "mage_mana_flow": 0,            # max 1
    "mage_elemental_burst": 0,      # max 1
    # Gunner
    "gunner_fast_mag": 0,           # max 2
    "gunner_piercing_bullet": 0,    # max 2
    "gunner_critical": 0,           # max 1
    "gunner_barrage": 0,            # max 1
}
```

#### 노드 비용 테이블
```gdscript
const NODE_COSTS: Dictionary = {
    # Global T1 (레벨당 비용)
    "global_warrior_training":   [50, 100, 150],
    "global_forest_protection":  [50, 100, 150],
    "global_cabin_health":       [50, 100, 150],
    # Global T2
    "global_ambush":             [150, 200, 300],
    "global_golden_forest":      [200],
    "global_emergency_supply":   [250],
    # Global T3
    "global_cabin_regen":        [400],
    "global_elemental_link":     [500],
    # Class T1
    "warrior_steel_will":        [75, 150],
    "warrior_berserker":         [75, 150],
    "archer_hawks_eye":          [75, 150],
    "archer_rapid_fire":         [75, 150],
    "mage_concentration":        [75, 150],
    "mage_amplification":        [75, 150],
    "gunner_fast_mag":           [75, 150],
    "gunner_piercing_bullet":    [75, 150],
    # Class T2
    "warrior_taunt":             [200],
    "warrior_aoe_strike":        [250],
    "archer_poison_arrow":       [200],
    "archer_pierce":             [250],
    "mage_mana_flow":            [200],
    "mage_elemental_burst":      [250],
    "gunner_critical":           [200],
    "gunner_barrage":            [250],
}
```

#### 선행 조건 (Prerequisite) 검사
```gdscript
const NODE_PREREQUISITES: Dictionary = {
    # Global T2: 전역 T1 중 1개 이상 해금
    "global_ambush":           {"type": "any_of", "nodes": ["global_warrior_training", "global_forest_protection", "global_cabin_health"]},
    "global_golden_forest":    {"type": "any_of", "nodes": ["global_warrior_training", "global_forest_protection", "global_cabin_health"]},
    "global_emergency_supply": {"type": "any_of", "nodes": ["global_warrior_training", "global_forest_protection", "global_cabin_health"]},
    # Global T3: 전역 T2 중 조건 수 이상 해금
    "global_cabin_regen":      {"type": "min_count", "nodes": ["global_ambush", "global_golden_forest", "global_emergency_supply"], "count": 1},
    "global_elemental_link":   {"type": "min_count", "nodes": ["global_ambush", "global_golden_forest", "global_emergency_supply"], "count": 2},
    # Class T1: 전역 T1 중 1개 이상 해금
    "warrior_steel_will":      {"type": "any_of", "nodes": ["global_warrior_training", "global_forest_protection", "global_cabin_health"]},
    # ... (동일 패턴으로 모든 Class T1 노드 적용)
    # Class T2: 해당 클래스 T1 중 1개 이상
    "warrior_taunt":           {"type": "any_of", "nodes": ["warrior_steel_will", "warrior_berserker"]},
    "warrior_aoe_strike":      {"type": "any_of", "nodes": ["warrior_steel_will", "warrior_berserker"]},
    # ... (동일 패턴)
}
```

#### 주요 메서드
| 메서드 | 반환 | 설명 |
|---|---|---|
| `can_unlock(node_id)` | `bool` | 정수 충분 + 선행 조건 충족 여부 확인 |
| `unlock_or_upgrade(node_id)` | `bool` | 노드 레벨 +1, 정수 차감. 성공 시 저장 및 신호 발생. |
| `can_reset()` | `bool` | `total_spent * 0.1` 이하의 정수 보유 확인 |
| `reset_all()` | `void` | 모든 노드 레벨 0으로 초기화, 소비한 정수 전액 환급 후 리셋 비용 차감 |
| `get_damage_multiplier(class_type)` | `float` | 전역 + 클래스별 공격력 배율 합산 |
| `get_hp_multiplier(class_type)` | `float` | 전역 + 클래스별 HP 배율 합산 |
| `get_attack_speed_multiplier(class_type)` | `float` | 클래스별 공격 속도 배율 |
| `get_range_multiplier(class_type)` | `float` | 클래스별 사거리 배율 |
| `get_base_hp_bonus()` | `int` | 오두막 최대 HP 추가량 |
| `get_starting_gold_bonus()` | `int` | 런 시작 추가 골드 |
| `get_synergy_threshold()` | `int` | 시너지 발동 최소 유닛 수 (기본 2, '원소의 연결' 해금 시 1) |
| `is_unlocked(node_id)` | `bool` | 해당 노드가 레벨 1 이상인지 확인 |
| `add_essence(amount)` | `void` | 정수 추가 후 `GameEvents.essence_changed` 발생 |
| `save()` | `void` | `user://meta_progress.cfg` 에 전체 상태 저장 |
| `load_data()` | `void` | 저장 파일 로드. `_ready()` 에서 자동 호출. |

#### 영구 저장 포맷 (`user://meta_progress.cfg`)
`ConfigFile` 포맷 사용.
```ini
[meta]
essence = 1500
total_spent = 800
best_wave = 12

[skill_nodes]
global_warrior_training = 2
warrior_steel_will = 1
archer_rapid_fire = 2
```

---

## 3. UI/UX 시스템

### 3.1. HUD (scenes/Main.tscn 내 CanvasLayer)
- **Context-aware Info**: 유닛 클릭/호버 시 해당 인스턴스의 정보를 읽어와 우측 패널에 실시간 렌더링.
- **Input Raycasting**: 3D 공간의 마우스 좌표를 레이캐스팅하여 유닛(Layer 2)과 바닥(Layer 1)을 구분하여 선택 및 이동 처리.
- **End Phase Panel**: `GameOverPanel`을 결과 화면으로 확장. 생존 웨이브, 처치 적 수, 획득 정수를 표시. **[로비로 돌아가기]** 버튼이 `Lobby.tscn`으로 씬 전환.

### 3.2. 로비 UI (scenes/Lobby.tscn)
로비 씬은 단일 `CanvasLayer` 기반 2D UI로 구성.

```
┌─────────────────────────────────────────────┐
│  [최고 기록: Wave 12]   [정수: 1,500 💎]      │  ← 상단 상태 바
├──────────┬──────────────────────┬───────────┤
│          │   전역 트리           │ 노드 상세  │
│  클래스   │  [T1] [T1] [T1]      │           │
│  선택     │     ↓    ↓    ↓      │ 노드명     │
│  탭       │  [T2] [T2] [T2]      │ 효과 설명  │
│  (전사)   │         ↓            │ 현재 레벨  │
│  (궁수)   │  [T3]    [T3]        │ 비용       │
│  (마법사) │                      │           │
│  (총잡이) │── 클래스별 트리 ──    │ [해금/강화]│
│           │  [T1] [T1]           │ [리셋]    │
│           │     ↓    ↓           │           │
│           │  [T2] [T2]           │           │
├───────────┴──────────────────────┴───────────┤
│              [게임 시작]                       │  ← 하단 고정 버튼
└─────────────────────────────────────────────┘
```

**노드 버튼 상태 표시**:
- 해금 가능(정수 충분 + 선행 조건 충족): 밝은 색, 활성화
- 선행 조건 미충족: 회색, 잠금 아이콘
- 정수 부족: 어두운 색, 비용 강조 표시
- 최대 레벨 달성: 금색 테두리, 비활성화

**리셋 버튼**: 패널 하단. 리셋 비용(`total_spent × 10%`)을 버튼 레이블에 표시. 정수가 부족하면 비활성화.

---

## 4. 데이터 구조 및 레이어 설정

### 4.1. 충돌 레이어
- **Layer 1 (Ground)**: 유닛 배치 및 이동 영역.
- **Layer 2 (Units)**: 아군 유닛 선택 및 합체 감지.
- **Layer 3 (Enemies)**: 적 유닛 피격 판정 전용.

### 4.2. GameEvents 신호 전체 목록

**기존 신호**
```gdscript
signal base_damaged(amount: int)
signal base_health_changed(current: float, max_health: float)
signal game_over

signal gold_earned(amount: int)
signal gold_spent(amount: int)
signal gold_changed(current_gold: int)

signal wave_started(wave_number: int)
signal wave_finished(wave_number: int)
signal preparation_started(duration: float)
signal shop_refreshed(items: Array)

signal synergy_updated(active_synergies: Dictionary)
```

**신규 추가 신호**
```gdscript
# 적 한 마리가 처치됐을 때 (gold_earned와 분리하여 통계 집계에 활용)
signal enemy_defeated

# 런 종료 시 결과 데이터 전달 (WaveManager → EndPhasePanel, SkillTree)
signal run_ended(waves_survived: int, enemies_killed: int, essence_earned: int)

# 정수 잔액 변동 시 (SkillTree → 로비 UI)
signal essence_changed(current: int)

# 오두막 재생 스킬 트리 효과 적용 시
signal base_healed(amount: int)
```

---

## 5. 시스템 간 연동 흐름 요약

### 런 시작 시 (Main.tscn _ready 흐름)
```
ShopManager._ready()
    └─ SkillTree.get_starting_gold_bonus() → 초기 골드에 합산
    └─ SkillTree.is_unlocked("global_emergency_supply") → 무료 유닛 배치

Unit._ready()  (각 유닛 인스턴스)
    └─ SkillTree.get_damage_multiplier(class_type) → attack_damage에 적용
    └─ SkillTree.get_hp_multiplier(class_type)     → max_health에 적용
    └─ SkillTree.get_attack_speed_multiplier(class_type) → attack_speed에 적용
    └─ SkillTree.get_range_multiplier(class_type)  → attack_range에 적용

Base._ready()
    └─ SkillTree.get_base_hp_bonus() → max_health에 합산
```

### 런 종료 시 (GameEvents.game_over 수신 흐름)
```
WaveManager._on_game_over()
    └─ essence = (enemies_killed × 1) + (current_wave × 5)
    └─ GameEvents.run_ended.emit(current_wave, enemies_killed, essence)

SkillTree._on_run_ended(waves, kills, essence)
    └─ add_essence(essence)
    └─ best_wave 갱신
    └─ save()

EndPhasePanel._on_run_ended(waves, kills, essence)
    └─ 결과 UI 표시
```

---

## 6. 향후 확장 고려 사항
- 유닛 데이터의 리소스화 (JSON 또는 Godot Resource 기반 데이터 시트 분리). 스킬 트리 노드 정의도 동일 방식으로 외부화 가능.
- 애니메이션 상태 머신(AnimationTree) 도입을 통한 스프라이트 연출 강화.
- 스킬 트리 노드 연결선을 `Line2D`로 시각화하여 트리 구조 직관성 향상.
- 클라우드 저장 연동 (`user://meta_progress.cfg`를 서버 동기화).
