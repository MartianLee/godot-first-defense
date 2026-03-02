# [Project: First Defense] 제품 요구 사양서 (PRD)

## 1. 개요
- **장르**: 2.5D 로그라이크 타워 디펜스 (모바일)
- **핵심 컨셉**: 전략적 유닛 조합(오토배틀러 요소)과 **역동적인 실시간 배치**를 통한 거점 방어
- **세계관**: 숲속 깊은 곳, 지식이나 보물이 담긴 '오두막'을 지키기 위해 일어난 귀여운 동물 전사들의 이야기
- **그래픽 스타일**: "덜 만들어진 듯한(Underdone)" 캐주얼 3D. 단순하고 둥글납작한 로우폴리 메시 위주로, 지나치게 다듬어진 느낌 없이 약간 엉성하고 귀여운 질감을 목표로 함. 3D 숲 배경 + 단순 3D 캐릭터 메시.

## 2. 핵심 게임플레이 루프

게임은 세 개의 명확한 단계(Phase)로 구성된다.

### [Phase 1] 로비 (Lobby)
- 앱 실행 시 가장 먼저 진입하는 화면.
- 플레이어는 **스킬 트리(Skill Tree)**를 조회하고, 영구 재화(정수)를 소비하여 노드를 강화하거나 재분배한다.
- 현재까지의 최고 기록(최대 웨이브) 및 보유 정수를 확인할 수 있다.
- **[게임 시작]** 버튼을 누르면 Phase 2로 전환.

### [Phase 2] 전투 (Game Phase)
1. **준비 단계**: 적이 몰려오기 전, 상점에서 유닛을 구매하고 배치. 카운트다운 종료 또는 '웨이브 시작' 버튼으로 즉시 진입 가능.
2. **전투 단계**: 경계가 모호하게 유지됨 — 전투 중에도 실시간으로 유닛을 구매·배치·이동 가능.
3. **성장**: 적 처치 시 골드 획득 → 유닛 강화(조합) 및 추가 구매.
4. 오두막(Base)이 함락되면 Phase 3으로 전환.

### [Phase 3] 결과 (End Phase)
- 해당 런(Run)의 결과를 요약하여 표시: 생존 웨이브 수, 처치한 적 수.
- **정수(精髓, Essence)** 획득량 계산 및 표시.
- **[로비로 돌아가기]** 버튼으로 Phase 1로 복귀 → 스킬 트리 강화 후 다음 런 시작.

## 3. 상세 게임 메카닉

### 3.1. 세계관 및 캐릭터
- **아군 (Player Units)**: 숲속 자연에서 태어난 **개성 있는 수호자**들. 각 유닛은 고유한 외형과 전투 방식을 가지며, 통통하고 단순한 로우폴리 형태. 전체적으로 조금 엉성하고 귀여운 인상.
- **적군 (Enemies)**: **버섯 군단**. 기본 적은 둥글고 통통한 버섯 갓(캡) 아래에 짧은 다리 두 개가 달린 형태. 눈은 단순한 점 두 개. 상위 적은 갓이 더 크거나 뿔이 달리거나 색이 달라지는 식으로 변형. 전체적으로 귀엽지만 약간 섬뜩한 느낌을 목표로 함.
- **거점 (Base)**: 숲속의 작은 오두막. (현재는 체력만 존재하나 추후 방어 기믹 추가 가능)

### 3.2. 유닛 시스템

> **설계 원칙**: 클래스 + 랜덤 원소 조합 방식을 폐기. 각 유닛은 **고유 캐릭터**로서 외형·공격방식·고유 능력이 고정된다. 시너지는 유닛에 고정된 **태그** 조합으로 발동.

- **성급 및 조합**: 동일 유닛 3개 합체 시 성급 상승 (1성 → 2성 → 3성). 결과는 항상 동일 유닛으로 고정.

#### 유닛 로스터 (12종)

---

##### 🗡 근접 계열

**덩굴 골렘 `Vine Golem`** | 태그: `자연` `수호` | 비용: 15G
- 기본 공격: 근접 강타 (고데미지, 느린 공격속도)
- **고유 능력 — 덩굴 채찍**: 공격이 주 타겟 뒤에 있는 적 1명까지 연쇄 적중
- 성급 강화: 2성 → 연쇄 2명 / 3성 → 연쇄 데미지 100% (감쇠 없음)

**거북이 기사 `Tortoise Knight`** | 태그: `수호` `방어` | 비용: 20G
- 기본 공격: 방패 투척 (중거리, 단일 타겟)
- **고유 능력 — 방패 스매시**: 5회 공격마다 방패로 강타하여 주 타겟 2초 기절, 기절 중 받는 데미지 +30%
- 성급 강화: 2성 → 4회마다 발동 / 3성 → 기절 범위로 확장 (반경 1m 광역 기절)

**두더지 병사 `Mole Soldier`** | 태그: `수호` `대지` | 비용: 15G
- 기본 공격: 삽 내리치기 (근접)
- **고유 능력 — 함정 파기**: 일정 시간마다 경로 위에 웅덩이 설치. 적이 밟으면 이동속도 -60%, 3초
- 성급 강화: 2성 → 웅덩이 2개 동시 / 3성 → 웅덩이 밟은 적 완전 정지 3초

---

##### 🎯 원거리 계열

**돌 던지는 원숭이 `Rock Monkey`** | 태그: `야수` `충격` | 비용: 20G
- 기본 공격: 바위 투척 — 짧은 사거리, 착탄 지점 반경 1.5m 스플래시
- **고유 능력 — 과부하**: 3회 연속 공격 후 다음 공격은 스플래시 범위 3배, 데미지 2배
- 성급 강화: 2성 → 2회마다 발동 / 3성 → 과부하 시 적 에어본 0.5초

**독침 개구리 `Poison Dart Frog`** | 태그: `독` `자연` | 비용: 20G
- 기본 공격: 독침 발사 (중거리), 기본 데미지 낮음
- **고유 능력 — 독 중첩**: 공격마다 독 스택 +1, 스택당 초당 데미지 +2, 최대 10스택
- 성급 강화: 2성 → 최대 15스택, 8스택 이상 시 이동속도 -30% / 3성 → 최대 20스택, 사망 시 주변 적에게 독 전이

**씨앗 대포 나무요정 `Seed Cannon Sprite`** | 태그: `자연` `지원` | 비용: 25G
- 기본 공격: 씨앗 포탄 (긴 사거리), 착탄 시 넝쿨이 자라 적 2초 묶음
- **고유 능력 — 수확**: 묶인 적 처치 시 골드 +2 추가 획득
- 성급 강화: 2성 → 묶기 3초, 골드 +3 / 3성 → 착탄 지점에 영구 넝쿨 설치 (자동 묶기)

**번개 다람쥐 `Lightning Squirrel`** | 태그: `전기` `연쇄` | 비용: 25G
- 기본 공격: 번개 발사 — 주 타겟 이후 최대 3마리 연쇄 감전
- **고유 능력 — 과전압**: 같은 적이 연속 2번 감전 시 0.5초 마비
- 성급 강화: 2성 → 연쇄 5마리 / 3성 → 연쇄가 분기 (두 갈래로 나뉨)

**화염 딱따구리 `Flame Woodpecker`** | 태그: `화염` `연쇄` | 비용: 25G
- 기본 공격: 연속 쪼기 — 초당 5회, 게임 내 가장 빠른 공격속도
- **고유 능력 — 발화**: 4초 이상 같은 적 공격 시 화염 부여. 화염 상태 적은 이동속도 -20%, 받는 데미지 +15%
- 성급 강화: 2성 → 발화 시간 2초로 단축 / 3성 → 화염 적 처치 시 주변 적에게 화염 전염

---

##### 🎵 서포터 계열

**노래하는 새 `Songbird`** | 태그: `비행` `음악` | 비용: 20G
- 기본 공격: 없음 (직접 공격 불가)
- **고유 능력 — 전투의 노래**: 반경 3m 내 모든 아군 공격속도 +35%
- **고유 능력 — 화음**: 주변에 `음악` 태그 유닛이 있으면 효과 범위 2배
- 성급 강화: 2성 → 공격속도 +50% / 3성 → 추가로 아군 데미지 +20%

**포자 이끼 구체 `Spore Moss Ball`** | 태그: `자연` `독` | 비용: 20G
- 기본 공격: 없음 (공격 동작 없이 자동 범위 피해)
- **고유 능력 — 포자 방출**: 주변 반경 2.5m 내 모든 적에게 초당 자동 독 데미지
- **고유 능력 — 이끼 재생**: 10초마다 골드 +3 자동 생성
- 성급 강화: 2성 → 범위 3.5m, 골드 +5 / 3성 → 범위 5m, 골드 +8, 독 데미지 2배

**방패 거미 `Shield Spider`** | 태그: `수호` `독` | 비용: 30G
- 기본 공격: 거미줄 투척 — 적 이동속도 -50%, 3초 (데미지 없음)
- **고유 능력 — 독 거미줄**: 거미줄에 걸린 적에게 묶여있는 동안 초당 독 데미지 추가 적용
- 성급 강화: 2성 → 독 데미지 1.5배 / 3성 → 거미줄 해제 후에도 독 3초 지속

**폭발 두꺼비 `Bomb Toad`** | 태그: `충격` `야수` | 비용: 30G
- 기본 공격: 소형 폭탄 투척 (중거리, 착탄 광역)
- **고유 능력 — 자폭**: HP 0 도달 시 반경 4m 내 모든 적에게 최대 HP의 300% 데미지
- **고유 능력 — 재충전**: 자폭 후 15초 뒤 같은 자리에 부활 (1회 한정)
- 성급 강화: 2성 → 자폭 범위 6m, 부활 2회 / 3성 → 자폭 시 화염 부여, 무한 부활

---

##### 🥁 추가 유닛 (신규 3종)

**드럼 비버 `Drum Beaver`** | 태그: `음악` `수호` | 비용: 25G (T2)
- 기본 공격: 드럼 비트 강타 — 정면 원뿔(120°) 근접 광역 타격
- **고유 능력 — 비트 부스트**: 공격마다 반경 3m 내 아군 전체에 공격속도 +8% 스택 (최대 3스택, 5초 유지)
- 성급 강화: 2성 → 최대 5스택 / 3성 → 스택이 전투 내내 사라지지 않음 (누적만 됨)
- **설계 의도**: 음악 시너지 활성화를 위한 필수 2번째 유닛. 수호 태그 겸비로 방어 빌드에 자연 편입

**가시 고슴도치 `Thorn Hedgehog`** | 태그: `야수` `수호` | 비용: 15G (T1)
- 기본 공격: 가시 발사 — 정면 3방향 동시 발사 (짧은 사거리, 관통 없음)
- **고유 능력 — 반격 가시**: 피격 시 공격자에게 받은 피해의 25% 반사 데미지
- 성급 강화: 2성 → 반사 40%, 발사 방향 5개 / 3성 → 반사 60%, 반사 피해 주변 1m 스플래시
- **설계 의도**: T1이라 초반부터 야수 시너지 노릴 수 있음. 탱커 역할 유닛에 반격 속성 부여

**번개 나방 `Thunder Moth`** | 태그: `연쇄` `자연` | 비용: 25G (T2)
- 기본 공격: 번개 가루 — 부채꼴 광역 투사체, 적중 시 2마리 추가 연쇄 감전
- **고유 능력 — 인화 가루**: 화염 상태 적에게 공격 시 연쇄 횟수 +2 추가 (화염 딱따구리와 콤보)
- 성급 강화: 2성 → 부채꼴 범위 1.5배 / 3성 → 인화 가루 효과 2배, 연쇄 피해 +20%
- **설계 의도**: 연쇄 시너지를 3종으로 확장, 자연도 5종으로. 화염 딱따구리와 상호작용하는 복합 빌드 지원

---

#### 태그 시너지

> **시너지 카운트 규칙**: 같은 유닛 종류는 몇 개를 배치하든 태그 카운트 **1**로 취급. 예) 덩굴 골렘 3개 배치 = 자연 1, 수호 1 (3이 아님). 다양한 유닛을 배치해야 시너지가 활성화되도록 유도.

| 태그 | 해당 유닛 | 발동 조건 | 효과 |
|---|---|---|---|
| 🌿 **자연** | 덩굴골렘, 독침개구리, 씨앗요정, 포자이끼, **번개나방** | 3종 이상 | 자연 유닛 공격력 +20%, 처치 골드 +1 추가 |
| 🛡 **수호** | 덩굴골렘, 거북기사, 두더지, 방패거미, **드럼비버**, **가시고슴도치** | 2종 이상 | 수호 유닛 공격속도 +20%, 이동속도 감소 효과 +25% 강화 |
| ☠ **독** | 독침개구리, 포자이끼, 방패거미 | 2종 이상 | 독 지속시간 +50%, 독 스택 10 이상 시 이동속도 추가 -30% |
| ⚡ **연쇄** | 번개다람쥐, 화염딱따구리, **번개나방** | 2종 이상 | 연쇄 1마리 추가, 감전·화염 지속시간 +2초 |
| 🎵 **음악** | 노래하는 새, **드럼비버** | 2종 이상 | 효과 범위 전체 필드, 공격속도 버프 +20% 추가 |
| 🦁 **야수** | 돌원숭이, 폭발두꺼비, **가시고슴도치** | 2종 이상 | 야수 유닛 공격력 +25%, 고유 능력 쿨다운 -20% |

#### 비용 구조 (15종)

| 비용 | 유닛 |
|---|---|
| 15G (T1) | 덩굴 골렘, 두더지 병사, 거북이 기사, 돌 던지는 원숭이, 독침 개구리, **가시 고슴도치** |
| 25G (T2) | 씨앗 대포 나무요정, 번개 다람쥐, 노래하는 새, 포자 이끼 구체, **드럼 비버**, **번개 나방** |
| 30G (T3) | 화염 딱따구리, 방패 거미, 폭발 두꺼비 |

### 3.3. 웨이브 난이도 설계

> **배경**: 현재 웨이브는 단순 선형 스케일링(HP +15/웨이브, 속도 +0.2/웨이브, 수량 +2/웨이브)만 존재한다. 10웨이브 기준 시너지 풀가동 플레이어의 총 DPS가 적의 총 HP 풀을 8초 안에 소진하는 수준이라 유의미한 긴장감이 사라진다. 아래 다섯 가지 축으로 개선을 제안한다.

---

#### A. 스케일링 수식 개선

**현재 (문제)**
```
enemy_hp    = base_hp + (wave - 1) * 15          # 선형, 너무 완만
enemy_speed = base_speed + (wave - 1) * 0.2
enemy_count = 5 + wave * 2
spawn_interval = 0.8 (고정)
```

**제안 (복리 성장 + 스폰 가속)**
```
enemy_hp       = base_hp * pow(1.22, wave - 1)          # 22% 복리 성장
enemy_speed    = base_speed + wave * 0.12               # 소폭 완화
enemy_count    = 5 + wave * 2 + (wave / 5) * 3          # 5웨이브마다 +3 급증
spawn_interval = max(0.35, 0.80 - wave * 0.02)          # 최소 0.35 초까지 단축
```

| 웨이브 | [현재] HP | [제안] HP | [현재] 총 HP 풀 | [제안] 총 HP 풀 |
|---|---|---|---|---|
| 5  | 110  | 217   | 1,650   | 3,679   |
| 10 | 185  | 588   | 4,625   | 16,464  |
| 15 | 260  | 1,596 | 9,100   | 68,628  |
| 20 | 335  | 4,326 | 15,075  | 250,908 |

> 20웨이브 이후부터는 3성 조합 + 풀 시너지를 갖추어도 한 웨이브를 클리어하는 데 체감 시간이 45초 이상 걸리도록 조정하는 것이 목표.

---

#### B. 특수 웨이브 유형 (Wave Type)

5웨이브마다 특수 유형을 삽입하여 단조로운 패턴을 깨뜨린다. 유형은 웨이브 시작 전 HUD에 예고.

| 웨이브 주기 | 유형 | 특징 |
|---|---|---|
| 5, 15, 25 … | **⚡ 러시 웨이브** | 적 수 ×1.8, HP ×0.55, 이동속도 ×1.6. 슬로우·저지 유닛 없으면 뚫린다. |
| 10, 20, 30 … | **🛡 정예 웨이브** | 적 수 ×0.4, HP ×3.0, 받는 데미지 ×0.5. 단단한 소수 적 — DPS 집중 필요. |
| 10의 배수 | **💀 보스 웨이브** | 대장 버섯 1기(HP ×10, 오두막 피해 3) + 일반 잡몹 동반. 정예와 겹칠 수 있음. |
| 7, 14, 21 … | **🌊 군세 웨이브** | 적 수 ×2.5, HP ×0.4, 스폰 간격 ×0.5. 수많은 약한 적 — AoE 유닛 가치 극대화. |

> 특수 웨이브가 겹칠 때는 두 효과 모두 중첩 적용 (예: 20웨이브 = 정예 + 보스).

---

#### C. 적 종류 다양화 (Enemy Variety)

웨이브 진행에 따라 새 적 유형이 순차 등장. 각 적은 **다른 시너지 조합**을 강제한다.

| 등장 시점 | 적 이름 | 특성 | 카운터 전략 |
|---|---|---|---|
| Wave 1+ | **버섯 졸병** | 기본 스탯 | — |
| Wave 4+ | **뛰는 버섯** | 이동속도 +90%, HP ×0.4 | 슬로우(자연/수호 시너지) 필수 |
| Wave 7+ | **철갑 버섯** | HP ×2.2, 물리 피해 ×0.45 | 독·화상 등 지속 피해로 우회 |
| Wave 10+ | **치유 버섯** | HP ×0.8, 인접 적 초당 최대HP 4% 회복 | 치유 버섯 최우선 타겟팅 필요 |
| Wave 13+ | **분열 버섯** | 사망 시 졸병 2기로 분열 (분열체는 HP 35%, 골드 없음) | 독·광역 피해로 분열체 처리 |
| Wave 5·10·15… | **대장 버섯** (보스) | HP ×10, 이동속도 ×0.65, 오두막 피해 3 | 집중 화력 + 슬로우 |

> **구현 우선순위**: 뛰는 버섯 → 철갑 버섯 → 보스 → 치유 버섯 → 분열 버섯 순.
> 각 적은 Enemy.tscn 을 복사한 뒤 파라미터(speed, max_health, damage_to_base)를 다르게 설정하거나 WaveManager 내 spawn_enemy() 에서 유형별 분기 처리.

---

#### D. 골드 경제 재조정

적이 더 강해지면 처치 속도가 느려져 골드 수급이 자연스럽게 줄어든다. 하지만 초반에 골드가 너무 빠르게 쌓이는 문제도 존재하므로 아래와 같이 조정 제안.

| 변경 항목 | 현재 | 제안 |
|---|---|---|
| 졸병 처치 골드 | 5G | 웨이브 10 이전 5G / 이후 4G / 웨이브 20 이후 3G (최소 2G) |
| 웨이브 클리어 보너스 | 없음 | `wave × 2G` 추가 지급 (생존 보상 강화) |
| 보스 처치 골드 | — | +15G |
| 분열 버섯(원본) 처치 | — | +6G (분열체 처치 시 +1G) |
| 철갑/치유 버섯 처치 | — | +8G (난이도 보상) |

---

#### E. 웨이브 예고 시스템

준비 단계 HUD 인트로 패널 하단에 다음 웨이브 위협을 한 줄로 표시.

```
다음 웨이브: ⚡ 러시 — 빠른 버섯 떼. 슬로우 유닛을 경로 앞에 배치하세요.
다음 웨이브: 🛡 정예 — 강철 버섯 등장. 독·지속 피해 유닛을 우선 배치하세요.
다음 웨이브: 💀 보스 포함 — 대장 버섯에게 집중 화력 + 슬로우 필수.
```

구현: `WaveManager.get_wave_type_hint(wave: int) -> String` 함수 작성, `GameEvents.preparation_started` 시그널에 힌트 문자열 포함하거나 별도 시그널 추가.

---

#### F. 구현 우선순위 로드맵

| 우선순위 | 작업 | 예상 난이도 |
|---|---|---|
| 🔴 높음 | HP 스케일링 공식 변경 (WaveManager.spawn_enemy) | 쉬움 |
| 🔴 높음 | 스폰 간격 점진 단축 | 쉬움 |
| 🟡 중간 | 뛰는 버섯·철갑 버섯 적 유형 추가 | 보통 |
| 🟡 중간 | 특수 웨이브 유형 판별 + HUD 예고 | 보통 |
| 🟡 중간 | 웨이브 클리어 골드 보너스 | 쉬움 |
| 🟢 낮음 | 보스 웨이브, 치유 버섯, 분열 버섯 | 어려움 |

---

### 3.4. 유물 시스템 (Relic System)

> **설계 의도**: 매 런마다 전혀 다른 전략을 강제하는 **런 한정 강화 시스템**.
> 스킬 트리(영구 성장)와 달리 유물은 런이 끝나면 초기화되므로, 플레이어는 매 판 "이번 판은 어떤 유물로 어떤 빌드를 狙을 것인가"를 고민하게 된다.

---

#### A. 획득 방식

| 시점 | 내용 | 유물 제시 |
|---|---|---|
| 런 시작 | 시작 유물 선택 | 🟢 일반 3개 중 1개 선택 |
| Wave 3, 6, 9… (3배수) | 웨이브 클리어 후 | 🟢/🔵 혼합 3개 중 1개 |
| Wave 10, 20… (보스 클리어) | 보스 처치 후 | 🟣 희귀 이상 3개 중 1개 |
| Wave 15+ 이후 3배수 | 기존 조건 동일 | 🔵/🟣 혼합 3개 중 1개 |

- 동일 유물은 **중복 획득 불가** (이미 보유 중인 유물은 제시 풀에서 제외)
- 유물 선택 화면은 **웨이브 클리어 후 결과 배너가 사라질 때** 자동 팝업

---

#### B. 희귀도 체계

| 등급 | 테두리 색 | 등장 비중 | 특징 |
|---|---|---|---|
| 🟢 **일반** (Common) | 회색 | 60% | 단순 수치 강화. 어떤 빌드에도 유용 |
| 🔵 **비범** (Uncommon) | 파란색 | 28% | 특수 조건부 효과. 빌드 방향 강화 |
| 🟣 **희귀** (Rare) | 보라색 | 10% | 플레이 스타일을 크게 바꾸는 강력한 효과 |
| 🟡 **전설** (Legendary) | 황금색 | 2% | 런 내 최강 효과. 거의 등장 안 함 |

---

#### C. 유물 목록 (28종)

##### 🗡 전투 유물 (Combat)

| 등급 | 이름 | 효과 |
|---|---|---|
| 🟢 | **낡은 방패** | 모든 유닛 최대 HP +15% |
| 🟢 | **예리한 돌** | 모든 유닛 공격력 +10% |
| 🟢 | **빛의 깃털** | 모든 유닛 공격속도 +12% |
| 🔵 | **달빛 검** | 웨이브 시작 시 무작위 유닛 1기 "달빛 축복": 공격력 +50% (해당 웨이브 동안) |
| 🔵 | **독수리 눈** | 모든 유닛 공격 사거리 +1.5 |
| 🔵 | **흡혈의 인장** | 유닛이 적을 처치할 때마다 해당 유닛 HP 최대치의 6% 회복 |
| 🟣 | **폭발 룬** | 모든 유닛 공격 착탄 시 반경 1m 내 적에게 20% 추가 광역 피해 |
| 🟡 | **무한의 검** | 배치된 유닛 수 × 5%만큼 전체 유닛 공격력 증가 (최대 +60%) |

---

##### 💰 경제 유물 (Economy)

| 등급 | 이름 | 효과 |
|---|---|---|
| 🟢 | **무역상의 계약** | 모든 유닛 구매 가격 -3G (최소 1G) |
| 🟢 | **은행가의 인장** | 매 준비 단계 시작 시 +8G |
| 🟢 | **운의 주사위** | 상점 리롤 비용 -2G (최소 1G) |
| 🔵 | **약탈자의 도끼** | 적 처치 시 12% 확률로 +5G 추가 획득 |
| 🔵 | **현명한 투자** | 웨이브 클리어 보너스 골드 ×2 |
| 🟣 | **마이다스의 손** | 유닛 판매 환급률 100% (원가 전액 환불) |
| 🟡 | **황금 심장** | 오두막 HP가 피해를 받을 때마다 +12G 획득 (고위험 고수익) |

---

##### ✨ 시너지 유물 (Synergy)

> 해당 태그 시너지가 **발동 중**일 때만 효과 적용.

| 등급 | 이름 | 태그 | 효과 |
|---|---|---|---|
| 🔵 | **자연의 경전** | 🌿 자연 | 자연 유닛 처치 골드 +2, 자연 시너지 발동 시 적 이동속도 추가 -15% |
| 🔵 | **강철 서약** | 🛡 수호 | 수호 유닛 사망 시 주변 아군 공격력 +25% (5초) |
| 🔵 | **독 집대성** | ☠ 독 | 독 사망한 적 주변 2m 적에게 스택 4 즉시 전이 |
| 🔵 | **연쇄 공명** | ⚡ 연쇄 | 연쇄 공격 첫 타겟에게 15% 추가 피해 |
| 🔵 | **하늘의 화음** | 🎵 음악 | 음악 시너지 활성 시 아군 전체 최대 HP +20% 추가 |
| 🔵 | **야수의 분노** | 🐾 야수 | 야수 유닛 HP 50% 이하일 때 공격력 +35% |

---

##### 🎲 특수 유물 (Special)

| 등급 | 이름 | 효과 |
|---|---|---|
| 🟢 | **오래된 도감** | 상점에 동일 유닛이 2개 이상 등장할 확률 +30% (조합 빌드 지원) |
| 🔵 | **연금 장치** | 3합체(별 조합) 성공 시마다 +10G 환급 |
| 🔵 | **시간 왜곡 장치** | 준비 단계 시간 +8초 |
| 🟣 | **신비한 알** | 매 5웨이브 클리어마다 무작위 1성 유닛 1기 무료 지급 |
| 🟣 | **분신의 거울** | 웨이브 시작 시 공격력 최고 유닛의 환영 복사본 소환 (HP 50%, 판매 불가, 웨이브 종료 시 소멸) |
| 🟣 | **재생의 심장** | 웨이브 클리어 시 오두막 HP +2 회복 |
| 🟡 | **운명의 왕관** | 보유 유물 수 × 4%만큼 모든 유닛 공격력 증가 (유물 10개 = +40%) |

---

#### D. 유물 선택 UI

```
┌─────────────────────────────────────────────────────┐
│           ✨  유물을 선택하세요  (Wave 6 클리어)         │
├──────────────┬──────────────┬──────────────────────┤
│  [🔵 비범]   │  [🟢 일반]   │      [🔵 비범]        │
│              │              │                       │
│  독수리 눈   │  예리한 돌   │    연금 장치           │
│              │              │                       │
│ 모든 유닛   │ 모든 유닛   │ 3합체 성공 시          │
│ 사거리 +1.5 │ 공격력 +10% │ +10G 환급             │
└──────────────┴──────────────┴──────────────────────┘
```

- 패널은 화면 중앙에 반투명 배경과 함께 페이드인
- 카드 탭 시 즉시 선택 확정, 효과 적용
- 선택 후 HUD 하단 유물 표시줄에 아이콘 추가

---

#### E. HUD 유물 표시

```
[ 낡은 방패 🛡 ] [ 독수리 눈 👁 ] [ 연금 장치 ⚙ ] …
```

- HUD 하단 또는 왼쪽에 소형 아이콘 나열
- 탭(터치) 시 툴팁 팝업 (이름 + 효과 설명)
- 최대 표시 수 초과 시 "+N" 으로 접어서 표시

---

#### F. 구현 아키텍처

```
RelicManager (Node, 매 런마다 초기화)
  ├─ active_relics: Array[Dictionary]   # 현재 보유 유물 목록
  ├─ RELIC_DATA: Dictionary             # 전체 유물 정의 (const)
  │
  ├─ hook: on_wave_start(wave)          # 달빛 검 등
  ├─ hook: on_wave_clear(wave)          # 웨이브 클리어 보너스 ×2 등
  ├─ hook: on_unit_sold(unit)           # 마이다스의 손 등
  ├─ hook: on_unit_combined(result)     # 연금 장치 등
  ├─ hook: on_enemy_killed(enemy)       # 약탈자의 도끼 등
  ├─ hook: on_base_damaged(amount)      # 황금 심장 등
  └─ hook: get_stat_multipliers()       # 낡은 방패 · 예리한 돌 등 — 유닛 초기화 시 적용
```

- `RelicManager`는 `Main.tscn`의 노드로 배치 (Autoload 아님 — 런마다 초기화 필요)
- 유닛의 스탯은 `Unit._ready()` 시 `RelicManager.get_stat_multipliers()`를 호출해 배율 적용
- `GameEvents`에 `relic_acquired(relic: Dictionary)` 시그널 추가

---

#### G. 구현 우선순위 로드맵

| 우선순위 | 작업 | 비고 |
|---|---|---|
| 🔴 높음 | RELIC_DATA 상수 정의 + RelicManager 뼈대 | 훅 연결 전 데이터 먼저 |
| 🔴 높음 | 유물 선택 UI 패널 (HUD에 추가) | 3카드 선택 흐름 |
| 🟡 중간 | 수치 배율형 유물 (낡은 방패 · 예리한 돌 등 7종) | 가장 구현이 쉬움 |
| 🟡 중간 | 훅 기반 유물 (약탈자의 도끼 · 연금 장치 등) | GameEvents 훅 연결 |
| 🟡 중간 | HUD 유물 표시 줄 + 툴팁 | UX 완성도 |
| 🟢 낮음 | 시너지 유물 (태그 조건부 효과) | 시너지 시스템과 통합 |
| 🟢 낮음 | 전설 유물 (분신의 거울 · 운명의 왕관 등) | 복잡한 효과 |

---

### 3.5. 전투 및 배치 메카닉
- **실시간 배치 전환**: 전투가 진행 중인 상황에서도 유닛의 위치를 자유롭게 변경하여 적의 경로에 대응 가능
- **긴급 구매**: 전투 도중 부족한 화력을 메꾸기 위해 상점에서 즉시 유닛을 구매하여 전장에 투입하는 전략적 플레이 지원

---

### 3.6. 기지 레벨 시스템 (Base Level System)

> **설계 의도**: 런 내에서 "골드를 지금 유닛에 쓸 것인가, 기지 레벨에 투자해 더 강한 유닛 풀을 열 것인가"라는 **경제 선택**을 제공. TFT 경험치 레벨업 / 하스스톤 배틀그라운드 주점 티어업과 동일한 구조. 초반에는 유닛 풀을 좁게 제한해 조합이 쉽고, 레벨업으로 전략 선택지를 점진적으로 넓힘.

---

#### A. 기지 레벨 단계 (Lv 1 ~ 5)

| 레벨 | 레벨업 비용 | 상점 유닛 풀 | 슬롯 수 |
|---|---|---|---|
| **1** (시작) | — | T1 유닛 5종 (덩굴 골렘·두더지·거북기사·돌원숭이·독침개구리·가시고슴도치 중 5종) | 5개 |
| **2** | **8G** | T2 유닛 추가 (드럼 비버, 포자 이끼) 등장 시작 | 5개 |
| **3** | **12G** | T2 유닛 추가 (씨앗 대포, 번개 다람쥐, 번개 나방, 노래하는 새) 전부 해금 | 5개 |
| **4** | **20G** | T3 유닛 (화염 딱따구리, 방패 거미) 해금, 슬롯 +1 | 6개 |
| **5** | **30G** | T3 마지막 유닛 (폭발 두꺼비) 해금, 슬롯 +1 | 7개 |

총 레벨업 비용: **70G** — 전투 골드 수급을 고려했을 때 Wave 8~10 쯤 Lv3 도달이 목표 페이스.

> **핵심 원리**: 낮은 레벨에서 유닛 풀이 좁을수록 상점에서 같은 유닛이 중복으로 뜰 확률이 높아져 **조합(2성·3성)이 훨씬 쉬워진다**. 레벨업은 전략의 다양성을 위해 비용을 치르는 것.

---

#### B. 레벨별 상점 등장 풀

| 티어 | 해당 유닛 | Lv1 | Lv2 | Lv3 | Lv4 | Lv5 |
|---|---|---|---|---|---|---|
| T1 (6종) | 가시고슴도치 포함 기본 6종 | ✅ | ✅ | ✅ | ✅ | ✅ |
| T2-A (2종) | 드럼 비버, 포자 이끼 | ❌ | ✅ | ✅ | ✅ | ✅ |
| T2-B (4종) | 씨앗 대포, 번개 다람쥐, 번개 나방, 노래하는 새 | ❌ | ❌ | ✅ | ✅ | ✅ |
| T3-A (2종) | 화염 딱따구리, 방패 거미 | ❌ | ❌ | ❌ | ✅ | ✅ |
| T3-B (1종) | 폭발 두꺼비 | ❌ | ❌ | ❌ | ❌ | ✅ |

---

#### C. 전략적 선택 구조

```
[Wave 1~3]  T1 유닛으로 빠른 조합 → 2성 완성
                ↓ 골드 여유 시
[Wave 4~6]  8G 투자 → Lv2 해금 → 지원 유닛(드럼 비버·포자 이끼) 등장
                ↓
[Wave 7~9]  12G 투자 → Lv3 해금 → 원거리 특화 유닛 전부 개방
                ↓ 보스 클리어 후
[Wave 10+]  20G 투자 → Lv4 해금 → T3 유닛 + 슬롯 6개 → 빌드 완성
```

---

#### D. UI

- 상점 UI 상단에 **기지 레벨 표시** (★ 3 / 5) 및 **레벨업 버튼** (비용 표시)
- 레벨업 불가 시 버튼 비활성화 (골드 부족 또는 최대 레벨)
- 레벨업 시 새로 해금된 유닛 이름을 짧은 토스트로 표시 ("🔓 드럼 비버 해금!")

---

#### E. 구현 아키텍처

```
ShopManager
  ├─ base_level: int = 1
  ├─ LEVEL_UP_COSTS: [12, 22, 36, 60]
  ├─ UNIT_POOL_BY_LEVEL: Dictionary   # 레벨 → 접근 가능한 unit_type 목록
  ├─ upgrade_base() -> bool           # 골드 지불 후 base_level += 1, 상점 즉시 리프레시
  └─ _generate_slots()                # base_level에 따라 접근 가능한 풀에서만 뽑음
```

- `GameEvents`에 `base_level_changed(level: int)` 시그널 추가
- 상점 UI에 레벨업 버튼 추가 (HUD.gd 또는 ShopManager 내 빌드)

---

#### F. 구현 우선순위

| 우선순위 | 작업 |
|---|---|
| 🔴 높음 | ShopManager에 `base_level`, `UNIT_POOL_BY_LEVEL` 추가 및 `_generate_slots()` 필터링 |
| 🔴 높음 | 레벨업 버튼 UI (비용 표시 + 레벨업 처리) |
| 🟡 중간 | 레벨업 시 신규 유닛 해금 토스트 |
| 🟢 낮음 | 스킬트리 연동 (전략적 매복 보너스 등 조정) |

---

## 4. 메타 프로그레션 (Meta Progression)

### 4.1. 영구 재화: 정수(精髓, Essence)
- **획득**: 런 종료 시 아래 공식으로 계산하여 지급.
  ```
  획득 정수 = (처치한 적 수 × 1) + (생존 웨이브 수 × 5)
  ```
  예시: 5웨이브 생존, 적 120마리 처치 → 120 + 25 = **145 정수**
- **용도**: 스킬 트리 노드 해금 및 스킬 포인트 재분배(리셋) 비용.
- **저장**: 기기 로컬에 영구 저장. 런이 종료되거나 앱을 재시작해도 유지.

---

### 4.2. 스킬 트리 (Skill Tree)

스킬 트리는 **전역(Global) 뿌리**와 **태그별(Per-Tag) 가지**로 구성된다.
태그 가지는 전역 Tier 1 노드를 하나 이상 해금한 후 접근 가능.

#### 스킬 포인트 재분배 (Reset)
- 소비한 정수의 **10%** 를 추가로 지불하면 모든 포인트를 회수하여 재분배 가능.
  예시: 총 500 정수 소비 → 리셋 비용 50 정수.
- 해금 여부(노드 활성화 상태)가 아닌, 정수만 반환됨.

---

#### [전역 트리 (Global Tree)]

| Tier | 노드명 | 효과 | 비용 (정수) | 선행 조건 |
|---|---|---|---|---|
| 1 | 숲의 힘 | 모든 유닛 공격력 +5% / +10% / +15% | 50 / 100 / 150 | — |
| 1 | 숲의 가호 | 모든 유닛 최대 HP +10% / +20% / +30% | 50 / 100 / 150 | — |
| 1 | 생명의 오두막 | 오두막 최대 HP +3 / +6 / +10 | 50 / 100 / 150 | — |
| 2 | 전략적 매복 | 런 시작 시 추가 골드 +15 / +30 / +50 | 150 / 200 / 300 | 전역 T1 중 1개 이상 |
| 2 | 황금 숲 | 적 처치 시 골드 +1 추가 획득 | 200 | 전역 T1 중 1개 이상 |
| 2 | 응급 보급 | 런 시작 시 무작위 1성 유닛 1기 무료 지급 | 250 | 전역 T1 중 1개 이상 |
| 3 | 오두막 재생 | 웨이브 클리어 시 오두막 HP 1 회복 | 400 | 전역 T2 중 1개 이상 |
| 3 | 태그의 연결 | 태그 시너지 발동 조건: 3기 → 2기 (2기 조건은 1기) | 500 | 전역 T2 중 2개 이상 |

---

#### [태그별 트리 (Per-Tag Trees)]

**🌿 자연 태그** _(덩굴 골렘, 독침 개구리, 씨앗 대포 나무요정, 포자 이끼 구체)_

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 생명의 뿌리 | 자연 유닛 공격력 +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 1 | 풍요의 땅 | 씨앗 대포·포자이끼 골드 생성량 +1 / +2 | 75 / 150 | 전역 T1 해금 |
| 2 | 독의 번성 | 자연 유닛의 독 데미지 +30% | 200 | 자연 T1 중 1개 |
| 2 | 연쇄 성장 | 자연 유닛 공격이 타겟 뒤 적 1명에게 30% 데미지 추가 | 250 | 자연 T1 중 1개 |

**☠ 독 태그** _(독침 개구리, 포자 이끼 구체, 방패 거미)_

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 맹독 | 독 스택 최대치 +5 | 75 / 150 | 전역 T1 해금 |
| 1 | 지속 감염 | 독 지속시간 +2초 / +4초 | 75 / 150 | 전역 T1 해금 |
| 2 | 독 폭발 | 독 스택 최대치 도달 시 즉시 스택 전량 폭발 데미지 | 200 | 독 T1 중 1개 |
| 2 | 전염 | 독 사망 시 주변 적 2명에게 독 전이 | 250 | 독 T1 중 1개 |

**⚡ 연쇄 태그** _(번개 다람쥐, 화염 딱따구리)_

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 과부하 | 연쇄 공격력 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 1 | 도체 | 연쇄 횟수 +1 / +2 | 75 / 150 | 전역 T1 해금 |
| 2 | 임계점 | 감전·화염 상태 적이 사망 시 주변 1m 범위 폭발 | 200 | 연쇄 T1 중 1개 |
| 2 | 무한 연쇄 | 연쇄가 이미 맞은 적도 다시 튈 수 있음 (최대 1회) | 250 | 연쇄 T1 중 1개 |

**🦁 야수 태그** _(돌 던지는 원숭이, 폭발 두꺼비)_

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 야생의 본능 | 야수 유닛 공격력 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 1 | 고유 능력 강화 | 야수 유닛 고유 능력 쿨다운 -15% / -30% | 75 / 150 | 전역 T1 해금 |
| 2 | 대폭발 | 돌원숭이 과부하·두꺼비 자폭 범위 +50% | 200 | 야수 T1 중 1개 |
| 2 | 불굴 | 폭발 두꺼비 부활 횟수 +1, 돌원숭이 과부하 데미지 +50% | 250 | 야수 T1 중 1개 |

**🛡 수호 태그** _(덩굴 골렘, 거북이 기사, 두더지 병사, 방패 거미)_

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 저지 강화 | 수호 유닛 이동속도 감소 효과 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 1 | 경계 태세 | 수호 유닛 공격속도 +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 2 | 연쇄 저지 | 수호 유닛 이동속도 감소가 인접 적 1명에게도 전파 | 200 | 수호 T1 중 1개 |
| 2 | 난공불락 | 거북이 기사 기절 시간 +1초, 두더지 웅덩이 지속시간 +2초 | 250 | 수호 T1 중 1개 |

---

### 4.3. 스킨 시스템
- 동물 전사들의 외형을 꾸밀 수 있는 스킨 (향후 별도 재화로 구매 예정).

## 5. 기술 및 비주얼 요구사항

### 5.1. 비주얼 디자인 방향
- **"덜 만들어진 듯한" 3D (Underdone 3D)**: 고해상도 PBR 텍스처나 복잡한 리깅 없이, **단순한 색면(Flat/Cel Shading)** 위주의 로우폴리 메시로 캐릭터와 오브젝트를 표현. 완성도보다 귀여움과 개성을 우선.
- **캐릭터 실루엣 원칙**:
    - 몸통은 크고 둥글게, 팔다리는 짧고 가늘게 — 전형적인 "chibi" 비율이 아니라 더 단순하고 직관적인 덩어리 형태.
    - 아군 유닛은 식물/자연 소재(나무, 버섯, 덩굴, 이끼, 씨앗)에서 외형 모티프를 가져옴.
    - 적군(버섯 군단)은 갓 + 다리 두 개의 기본 실루엣을 공유하며, 등급/종류마다 갓의 색·크기·뿔 유무로 차별화.
- **텍스처**: 단색 또는 아주 단순한 2색 그라데이션. 음영은 Godot의 `StandardMaterial3D` + Cel Shading 또는 밝기를 낮춘 Unshaded 플랫 컬러 사용 가능.
- **애니메이션**: 복잡한 스켈레탈 애니메이션 대신, 메시 전체를 단순히 위아래로 바운스하거나 y축 회전 같은 단순한 트윈(Tween) 기반 움직임으로도 충분.

### 5.2. 기술 구현
- **기술적 구현**: 단순 3D 메시(로우폴리) 직접 사용. Godot CSGBox/CSGSphere는 프로토타이핑에만 사용하고, 릴리즈 전 Blender로 제작한 간단한 .glb 에셋으로 교체.
- **카메라**: 숲의 입체감을 살린 고정 쿼터뷰 (직교 투영)
- **UI/UX**: 실시간 전투 상황에서의 빠른 드래그 앤 드롭 및 상점 이용을 위한 직관적 인터페이스

## 6. 수익화 전략 (Monetization)

> **기본 방침**: 게임 흐름을 강제로 끊는 광고는 지양. 플레이어가 자발적으로 선택하는 **보상형(Rewarded)** 광고를 중심으로 구성하되, 자연스러운 전환점에만 전면 광고(Interstitial)를 삽입.

### 6.1. 광고 배치 설계

#### A. 보상형 광고 (Rewarded Ad) — 핵심 수익원

| 위치 | 트리거 | 보상 내용 | 비고 |
|---|---|---|---|
| 준비 단계 (Preparation Phase) | 카운트다운 중 "광고 보고 추가 골드" 버튼 | 골드 +30 지급 | 웨이브당 1회 제한, 웨이브당 보여주면 너무 피로도가 큰 것 같아서 base hp가 줄어든 웨이브에만 보여주는 것으로 변경 |
| 상점 (Shop) | "광고 보고 무료 리롤" 버튼 | Reroll 1회 무료 | 현재 Reroll 버튼 옆에 배치 |
| 게임 오버 직후 | "포기하지 않겠어!" 버튼 | 오두막 HP +3 회복 후 즉시 부활 | 런당 1회 제한, 광고 취소 시 패배 처리 |
| 결과 화면 (End Phase) | "더 많은 정수 획득" 버튼 | 획득 정수 ×1.5 배율 적용 | 결과 계산 직후 제시, 너무 UI 상에서 튀지 않게 디자인되면 좋겠음 |

#### B. 전면 광고 (Interstitial Ad) — 보조 수익원

| 위치 | 트리거 | 빈도 제한 | 비고 |
|---|---|---|---|
| 게임 오버 → 로비 복귀 | "로비로 돌아가기" 버튼 탭 후 | 3회 게임 오버마다 1회 | 첫 런에는 절대 미표시, 유저의 피로도를 줄일 방법 고안 필요 e.g) 웨이브 신기록 경신 시에는 무조건 보여준다던지, 대신 최고기록보다 낮으면 안보여주기 |

> ❌ **절대 삽입 금지 구간**: 전투 진행 중(Wave Combat Phase), 유닛 드래그 중, 적 웨이브 도중.

#### C. 배너 광고 (Banner Ad) — 비권장

이 게임의 쿼터뷰 특성상 하단/상단 배너가 게임 맵을 가릴 위험이 높음. **도입하지 않는 것을 권장**. 만약 도입 시 결과 화면 및 로비 화면에서만 표시할 것.

### 6.2. 광고 UX 원칙
- 보상형 광고는 플레이어가 **능동적으로 선택**해야만 재생. 강제 재생 금지.
- 전면 광고는 반드시 **로딩/전환 모션과 함께** 표시하여 맥락 단절 최소화.
- 광고 재생 실패(네트워크 오류 등) 시 보상을 지급하지 않으며, UI에 "광고를 불러올 수 없습니다" 안내.
- iOS/Android 개인정보 동의(ATT, GDPR) 팝업은 **첫 실행 시 1회**만 표시.

---

## 8. 향후 확장 계획
- 오두막의 업그레이드 (자동 포탑 설치, 마법 장벽 등)
- 더 다양한 동물 종족 및 원소 시너지 효과 확장
- 다양한 숲 테마 (단풍 숲, 눈 덮인 숲 등)

---

## 9. 모바일 출시 필수 요구사항 (Mobile Release Critical Checklist)

> **경고**: 아래 항목들은 선택 사항이 아닌 **출시 승인(Review) 및 사용자 경험(UX) 방어**를 위한 필수 항목임.
> **범례**: `[x]` 구현 완료 / `[-]` 부분 구현 / `[ ]` 미구현

---

### 9.1. 화면 방향 (Screen Orientation)
- **[미구현 — P0]**
    - [ ] **가로 모드(Landscape) 고정**: 쿼터뷰 전략 게임 특성상 세로 모드는 조작 불가. `project.godot`에 `display/window/handheld/orientation = "landscape"` 설정 필수.
    - [ ] 가로 모드 고정 후 모든 UI 앵커 재검토.

### 9.2. 터치 인터페이스 및 조작 (Touch & Input)
- **멀티터치 지원**:
    - [x] **핀치 투 줌 (Pinch-to-Zoom)**: `CameraController.gd`에 구현 완료.
    - [x] **팬 (Pan)**: `CameraController.gd`에 단일 손가락 드래그 구현 완료.
- **터치 타겟 크기**:
    - [ ] 모든 버튼 및 상호작용 요소는 최소 **44×44 pt** 이상 확인. (상점 슬롯, 레벨업 버튼 등 검토 필요)
    - [x] 유닛 드래그 시 손가락이 유닛을 가리지 않도록 **터치 오프셋 80px(Y축 상향)**: `PlacementManager.gd`에 `TOUCH_OFFSET_Y = 80.0` 구현 완료.
- **드래그 UX**:
    - [ ] 드래그 중 화면 밖으로 나갔을 때 유닛 자동 반환 처리.
    - [ ] 두 손가락 터치 중 유닛 드래그 입력 무시 (핀치줌 우선).

### 9.3. 화면 대응 및 UI (Screen & Safe Area)
- **세이프 에어리어 [미구현 — P0]**:
    - [ ] **노치·다이나믹 아일랜드 대응**: HUD, 로비 UI의 최상단/최하단 요소가 잘리지 않도록 `DisplayServer.get_display_safe_area()` 기반 MarginContainer 적용.
    - [ ] **다양한 화면비**: 16:9, 18:9, 19.5:9 및 태블릿 4:3에서 UI 레이아웃 확인.
- **가독성**:
    - [-] 최소 폰트 크기 14pt 권장 — 일부 버튼(13pt)이 미달. 소형 화면 검토 필요.

### 9.4. 앱 수명주기 및 안정성 (Lifecycle & Stability)
- **백그라운드 처리 [미구현 — P0]**:
    - [ ] **자동 일시정지**: `_notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)`에서 `get_tree().paused = true` 처리. BGM도 함께 일시정지.
    - [ ] **포그라운드 복귀 시 재개**: `NOTIFICATION_WM_WINDOW_FOCUS_IN`에서 일시정지 해제 + BGM 재생 재개.
    - [ ] **상태 저장**: 런 중 강제 종료 후 재실행 시 복구 (권장 — 현재 메타 데이터만 저장).
- **종료 방지 [미구현 — P0]**:
    - [ ] Android 뒤로가기(`NOTIFICATION_WM_GO_BACK_REQUEST`) 시 "종료하시겠습니까?" 팝업. 로비에서는 앱 종료, 전투 중에는 무시.

### 9.5. 최적화 및 성능 (Optimization)
- **렌더링**:
    - [ ] **CSG 노드 제거**: `CSGBox`, `CSGCylinder`를 Blender `.glb` 에셋으로 교체.
    - [ ] **배터리 관리**: 로비·결과 화면에서 `Engine.max_fps = 30` 적용.
- **메모리**:
    - [ ] 적·유닛 오브젝트 풀링(Object Pooling) 적용 — 웨이브 후반 다수 스폰 시 GC 스파이크 방지.
- **최소 지원 사양 [누락 — 명시 필요]**:
    - [ ] **iOS**: iPhone 8 이상 (A11 Bionic), iOS 16+
    - [ ] **Android**: Adreno 618 / Mali-G76 이상, Android 9 (API 28)+, RAM 3GB+

### 9.6. 피드백 및 편의기능 (Feedback & QoL)
- **햅틱 피드백 [미구현]**:
    - [ ] 유닛 배치 성공: 짧은 진동 (50ms). `Input.vibrate_handheld(50)` 사용.
    - [ ] 적 처치: 초단 진동 (20ms).
    - [ ] 골드 부족 경고: 패턴 진동 (30ms × 2회).
- **설정 메뉴 [미구현]**:
    - [ ] **사운드**: BGM / SFX 볼륨 개별 슬라이더 (`AudioServer.set_bus_volume_db`).
    - [ ] **진동**: On/Off 토글.
    - [ ] 로비 탭에 설정 탭 추가 또는 헤더에 ⚙️ 버튼.

### 9.7. 최초 실행 경험 (FTUE / Onboarding)
- **[부분구현 — P1]**
    - [-] 웨이브 1 준비 단계 안내 팝업 존재 (HUD.gd `intro_instruction_label`). 그러나 상점 사용법·유닛 조합 등 핵심 루프 설명 없음.
    - [ ] **첫 실행 감지**: `SkillTree.run_history.is_empty()`가 true이면 FTUE 모드 진입.
    - [ ] **단계별 하이라이트 튜토리얼**: ① 상점에서 유닛 구매 → ② 배치 → ③ 3개 합체 → ④ 웨이브 시작. 각 단계에서 해당 UI 요소 강조 + 화살표 힌트.
    - [ ] 튜토리얼 스킵 버튼 제공.

### 9.8. 접근성 (Accessibility)
- **색각이상자 [누락 — P2]**:
    - [ ] 시너지 UI가 색상에만 의존 중 (🌿녹색, ⚡노란색 등). 색상 외에 아이콘·테두리 패턴으로도 구분 가능하도록 보완.
    - [ ] 설정에 색각이상 모드(고대비 팔레트) 옵션 추가 검토.
- **폰트 크기**:
    - [ ] 최소 폰트 사이즈를 시스템 설정에서 조절 가능하도록 `ThemeDB` 기반 배율 적용 검토.

### 9.9. 앱 크기 및 스토어 정책 (App Size & Store Compliance)
- **앱 크기 목표 [누락]**:
    - [ ] 초기 다운로드 크기 목표: **50MB 이하** (iOS OTA 한도 200MB이나 첫인상 중요).
    - [ ] BGM 3곡(약 10MB) + 3D 에셋이 주요 용량. 필요 시 OGG 변환 검토.
- **권한 관리**:
    - [ ] 불필요한 권한 제거. `AndroidManifest.xml` 및 `Info.plist` 검수.
- **계정 및 데이터**:
    - [ ] "계정 삭제" 버튼 (Apple App Store 필수 — 로컬 저장만 해도 `user://meta_progress.cfg` 삭제 기능 제공).
    - [ ] 개인정보 처리방침 URL 앱 내 링크 제공.

---

## 10. 모바일 출시 개선 로드맵

> §9의 미구현 항목을 우선순위(P0~P2)로 정리. P0은 심사 거절 및 크래시 위험이 있어 출시 전 필수.

### P0 — 출시 전 필수 (스토어 심사 통과 / 크래시 방지)

| 항목 | 구현 위치 | 방법 요약 |
|---|---|---|
| Landscape 고정 | `project.godot` | `display/window/handheld/orientation = "landscape"` 한 줄 추가 |
| Safe Area 대응 | `HUD.gd`, `LobbyUI.gd` | `_ready()`에서 `DisplayServer.get_display_safe_area()`로 MarginContainer 패딩 동적 설정 |
| 자동 일시정지 | `GameEvents.gd` 또는 메인 씬 | `_notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT/IN)`으로 `get_tree().paused` 토글 + BGM 일시정지 |
| Android 뒤로가기 | `LobbyUI.gd`, `HUD.gd` | `NOTIFICATION_WM_GO_BACK_REQUEST` 처리 — 로비: 종료 확인 팝업, 게임 중: 무시 |

### P1 — 출시 품질 향상 (스토어 평점 방어)

| 항목 | 구현 위치 | 방법 요약 |
|---|---|---|
| FTUE 튜토리얼 | `HUD.gd` + `SkillTree.gd` | `run_history.is_empty()` 감지 → 4단계 하이라이트 오버레이 |
| 설정 메뉴 (사운드/진동) | `LobbyUI.gd` 새 탭 또는 헤더 ⚙️ | `AudioServer.set_bus_volume_db()` + `Input.vibrate_handheld()` |
| 햅틱 피드백 | `PlacementManager.gd`, `Unit.gd` | 유닛 배치·처치 이벤트에 `Input.vibrate_handheld(ms)` |
| 배터리 절약 FPS 제한 | `LobbyUI.gd`, `HUD.gd` | 로비/결과 화면에서 `Engine.max_fps = 30`, 전투 중 60 |
| 터치 타겟 최소 44pt | 전체 UI | 상점 슬롯·레벨업 버튼 `custom_minimum_size.y >= 44` 검토 |

### P2 — 장기 품질 향상

| 항목 | 비고 |
|---|---|
| 색각이상자 모드 | 시너지 UI에 색상 외 패턴·테두리 추가 |
| 오브젝트 풀링 | 웨이브 후반 Enemy 다수 스폰 GC 스파이크 방지 |
| OGG 변환 | MP3(현재) → OGG Vorbis: 용량 10~20% 절감 + 앱 크기 50MB 이하 목표 |
| CSG 제거 | 현재 프로토타입 CSGBox → .glb 에셋 교체 |
| 앱 내 개인정보 처리방침 링크 | Apple/Google 필수 — 로비 하단 작은 텍스트 버튼 |

---

## 11. 구글 플레이 10만 다운로드 전략

> **목표**: 구글 플레이 누적 다운로드 100,000건 달성
> **핵심 전제**: 10만은 유기적 성장만으로는 한계가 있으며, 아래 경로를 순서대로 달성해야 함.

```
코어 루프 완성 → D1 리텐션 40%+ 확보
      ↓
수익화 연동(보상형 광고) → UA 자금 마련
      ↓
UA 캠페인(Meta / Google Ads) → 유저 유입
      ↓
D7 리텐션 + 바이럴로 유기적 증폭
      ↓
10만 달성
```

---

### 11.1. 현황 진단

| 구분 | 현황 | 위험도 |
|---|---|---|
| 비주얼 | CSG 프로토타입 메시, 애니메이션 없음 | 🔴 치명적 — 스토어 CTR 직결 |
| D1 리텐션 | 튜토리얼 없음, 첫 3분 경험 미설계 | 🔴 치명적 |
| 콘텐츠 볼륨 | 맵 1개, 유물 미구현, 챌린지 없음 | 🟠 높음 |
| 바이럴 장치 | 결과 공유 없음, 소셜 기능 없음 | 🟠 높음 |
| 수익화 | 광고 SDK 미연동 (설계만 존재) | 🟡 중간 |

**강점**: Tower Defense + Auto Battler 혼합 장르 (Rush Royale·Random Dice 성공 레퍼런스 존재), 귀여운 세계관, 시너지·메타 프로그레션 뼈대 존재.

---

### 11.2. 우선순위별 개선 항목

#### 🔴 P0 — 출시 전 필수 (D1 리텐션 & 스토어 CTR)

**① 비주얼 완성**

스토어에서 유저가 설치를 결정하는 시간은 **3초(아이콘 + 첫 스크린샷)**. 현재 CSG 박스 메시로는 노출이 발생해도 전환이 어렵다.

- 최소 요건: 유닛 5~6종, 적 3~4종, 배경 `.glb` 에셋 완성
- 아이콘: 메인 유닛 1기가 강조된 고채도·심플 디자인
- 스토어 스크린샷 5장 구성:
  1. 웨이브 전투 장면 (폭발·파티클 포함)
  2. 유닛 3개 합성 순간
  3. 시너지 활성화 UI 클로즈업
  4. 보스 등장 컷
  5. 로비/스킬 트리 성장 화면

**② FTUE 튜토리얼**

모바일 타워 디펜스의 D1 리텐션 평균은 25~35%. 튜토리얼이 잘 된 게임은 **40~50%**. 현재 Wave 1 안내 텍스트는 이 기준에 미달.

- 첫 실행 강제 튜토리얼 (스킵 불가, 5분 이내): 유닛 구매 → 배치 → 적 처치 → 합성 → 시너지 발동까지 하이라이트+화살표 안내
- 튜토리얼 완료 보상: 골드 +30, 유닛 1기 무료 지급
- 구현 위치: `SkillTree.run_history.is_empty()` 감지 → FTUE 모드 진입 (§9.7)

**③ SFX 효과음**

BGM은 추가됐으나 SFX가 없으면 합성·처치·배치가 허전하게 느껴져 게임감(Game Feel)이 떨어짐. 무료 리소스(Kenney.nl, Freesound.org) 활용.

- 최소 필요: 타격음, 합성 성공음, 골드 획득음, 배치음, 웨이브 클리어 스팅어

---

#### 🟠 P1 — D7~D30 리텐션 (재방문 이유 만들기)

**④ 유물(Relic) 시스템 구현**

PRD §3.4에 28개 유물이 설계되어 있으나 미구현. 유물은 **매 런을 다르게 만드는 핵심 장치**이며, 이것 없이는 10회 플레이 후 "다 같은 게임"이 됨.

- 준비 단계마다 3개 중 1개 선택하는 드래프트 UI
- 런마다 유물 조합이 달라져 빌드 다양성 확보
- 도감(§ 로비 탭)과 연동: 새 유물 발견 시 등록

**⑤ 데일리 미션 + 출석 보상**

매일 앱을 열 이유를 제공해 D7 리텐션을 높임.

```
일일 미션 예시:
  - "음악 시너지로 Wave 5 클리어" → 정수 +15
  - "Wave 3에서 적 20기 처치" → 골드 +50

주간 미션:
  - "총 누적 적 200기 처치" → 희귀 유물 도감 해금

출석 보상:
  - 7일 연속 접속 → 스킬 트리 포인트 +50
```

**⑥ 결과 공유 기능**

가장 저비용 바이럴 장치. 결과 화면에서 자동 생성된 이미지를 SNS에 공유.

- 공유 카드 내용: `"Wave 38 클리어 ✦ 시너지: 독+야수+수호 | First Defense"`
- 공유 시 보너스 정수 +5 지급 (인센티브 공유)
- Godot `DisplayServer.get_screen_image()` + `OS.shell_open()` 활용

---

#### 🟡 P2 — 경쟁력 강화 (스토어 평점 4.0+ 유지)

**⑦ 맵 2~3개 추가**

| 맵 | 특성 | 해금 조건 |
|---|---|---|
| 숲속 직선 경로 (현재) | 기본 | 기본 제공 |
| 구불구불한 강변 경로 | 배치 면적 좁음 → 난이도 상승 | Wave 10 클리어 |
| 두 갈래 분기 경로 | 병력 분산 필요 | Wave 20 클리어 |

**⑧ 업적 시스템**

중기 목표 제공으로 장기 플레이 동기 부여.

```
"첫 번째 3성 유닛 달성" → 정수 +20
"Wave 20 생존" → 정수 +30
"5종 시너지 동시 활성화" → 희귀 칭호
"유물 10종 수집" → 특별 아이콘 해금
```

**⑨ 챌린지 모드**

주간 조건 챌린지 + 글로벌 순위로 재방문 + 경쟁 유도.

```
예: "이번 주 조건 — 수호 태그 유닛만 사용, Wave 15 이상 버텨라"
결과: 전 세계 랭킹 노출 → 소셜 경쟁
```

---

#### 🟢 P3 — UA & 마케팅 준비

**⑩ 수익화 연동 (AdMob)**

광고 수익으로 UA 비용을 충당하는 구조 없이는 10만 달성이 어려움. PRD §6.1이 이미 설계되어 있으므로 SDK 연동만 하면 됨.

- Godot 4용 AdMob 플러그인 연동
- 보상형 광고 우선 (리롤 1회, 정수 ×1.5 등)
- LTV 측정 후 CPI(설치 단가) 결정 → UA 캠페인 규모 산정

**⑪ ASO (App Store Optimization)**

| 항목 | 권장 내용 |
|---|---|
| 앱 이름 | "First Defense - 숲의 수호자" (키워드 포함) |
| 설명 키워드 | 타워 디펜스, 합체, 오토배틀러, 로그라이크, 전략 게임 |
| 장르 태그 | Strategy → Tower Defense + Roguelike |
| 출시 타겟 국가 | 한국 우선, 동남아시아 동시 (태국·인도네시아 — 타워디펜스 강세) |
| 리뷰 관리 | 튜토리얼 완료 후 "어떠셨나요?" 인앱 평가 요청 |

---

### 11.3. KPI 목표치

| 지표 | 목표 | 비고 |
|---|---|---|
| D1 리텐션 | **40%+** | 튜토리얼 완성 시 달성 가능 |
| D7 리텐션 | **15%+** | 유물+데일리 미션 필요 |
| D30 리텐션 | **5%+** | 챌린지+콘텐츠 업데이트 필요 |
| 평균 세션 길이 | **10분+** | 웨이브 구조상 자연스럽게 달성 가능 |
| 스토어 평점 | **4.2+** | 업적·공유 기능 완성 후 리뷰 요청 |

---

### 11.4. 최종 체크리스트

```
🔴 출시 전 필수
[ ] 게임 3D 에셋 완성 (유닛·적·배경)
[ ] FTUE 튜토리얼 구현
[ ] SFX 효과음 추가

🟠 D7 리텐션 확보
[ ] 유물 시스템 구현 (런 다양성의 핵심)
[ ] 데일리 미션 + 출석 보상
[ ] 결과 공유 기능

🟡 경쟁력 강화
[ ] AdMob 보상형 광고 연동
[ ] 맵 2개 추가
[ ] 업적 시스템
[ ] 스토어 에셋 완성 (아이콘·스크린샷·홍보 영상)

🟢 UA 준비
[ ] LTV 측정 → CPI 기준 수립
[ ] ASO 최적화
[ ] UA 캠페인 집행
```

---

## 부록 A. BGM 생성 프롬프트 (suno.ai)

> suno.ai에서 각 트랙을 생성할 때 아래 프롬프트를 **"Style of Music"** 입력란에 붙여넣고, **"Song Description"**에 한 줄 메모를 추가한다.

---

### Track 1. 로비 (Lobby / Title)
**Song Description**: 숲속 오두막 마을의 평화로운 아침, 모험을 앞둔 설렘

```
cozy forest adventure, whimsical, cheerful, uplifting, orchestral with light acoustic guitar and marimba, playful woodwind melody, gentle percussion, storybook feel, warm, bright, 90 BPM, loop-friendly
```

---

### Track 2. 준비 단계 (Preparation Phase)
**Song Description**: 웨이브가 오기 전 분주하게 유닛을 배치하는 긴장된 준비 시간

```
tense preparation, strategic, building anticipation, light Celtic fiddle over steady drum pattern, pizzicato strings, rising tension, moderate tempo 110 BPM, loopable, no sudden breaks, tower defense game music
```

---

### Track 3. 전투 (Battle / Wave Active)
**Song Description**: 버섯 군단이 몰려오는 격렬한 전투

```
fast-paced battle, action, heroic, driving rhythm, energetic Celtic fiddle and brass stabs, relentless percussion, adventurous, 140 BPM, loopable, mobile game combat music
```

---

### Track 4. 보스 웨이브 (Boss Wave)
**Song Description**: 대장 버섯 등장, 압도적인 위기감

```
epic boss battle, ominous, dramatic, heavy percussion with choir oohs, dark orchestral, intense brass, low string ostinato, danger, 130 BPM, mobile tower defense boss theme
```

---

### Track 5. 스팅어 (Stingers — 짧은 연출음)

#### 5-a. 웨이브 클리어
```
short fanfare, victory, bright brass, 3 seconds, triumphant sting, game jingle
```

#### 5-b. 게임 오버
```
short defeat sting, sad, descending melody, muted brass, 3 seconds, game over jingle, melancholic
```

#### 5-c. 레벨업 / 조합 성공
```
short upgrade chime, magical sparkle, harp glissando, ascending notes, 2 seconds, positive feedback jingle
```

---

## 부록 B. 3D 에셋 생성 프롬프트 메모

> Nano Banana로 이미지 생성 후 Meshy.ai (Meshy-4, Art Style: Cartoon, Topology: Quad, Poly: Low) 로 3D 변환.
> 모든 이미지는 **흰색 배경, 정면 3/4뷰, 전신 노출** 조건을 공유.

### 공통 Meshy 설정
| 항목 | 값 |
|---|---|
| Model | Meshy-4 |
| Art Style | Cartoon |
| Topology | Quad |
| Target Poly Count | Low |

---

### [적군] 버섯 졸병 (기본 Enemy)

```
A cute enemy character for a tower defense mobile game.
Round chubby mushroom cap body, flat top, slightly lopsided.
Two short stubby legs underneath, no arms.
Two small dot eyes on the front of the cap.
Low-poly flat cel-shaded style, slightly rough and unpolished 3D look.
Muted dark purple and gray color scheme with pale yellow spots on the cap.
Simple, clean design with bold outlines.
Full body visible, centered on a pure white background.
Front-facing 3/4 view, neutral idle pose.
No background elements, no shadows, no text.
Game asset concept art style.
```

**등급별 색상 변형**
- 2티어: `dark red cap with black spots, two small horns on top`
- 3티어: `glowing orange cap, three curved spikes, larger body`

---

### [아군] 덩굴 골렘 (전사 / Warrior)

```
A cute plant guardian character for a tower defense mobile game.
Large round chunky body made of thick twisted vines and bark.
Short stubby legs, wide and stable stance.
Two big round fists made of gnarled vine knots, raised in a guard pose.
Broad leafy shoulder pads made of large dark green leaves.
Two small glowing dot eyes peeking through the vines.
Low-poly flat cel-shaded style, slightly rough unpolished 3D look.
Deep earthy brown vines with dark green leaves, mossy texture suggestion only, no fine detail.
Bold outlines, simple clean silhouette.
Full body visible, centered on a pure white background.
Front-facing 3/4 view, defensive guard pose.
No background, no shadows, no text.
Game asset concept art style.
```

**성급별 변형**
- ⭐ 1성: 기본 프롬프트
- ⭐⭐ 2성: `larger body, extra vine tendrils wrapping the arms, small flower on chest`
- ⭐⭐⭐ 3성: `massive body, glowing green eyes, ancient runes carved into bark, large blooming flower on shoulder`

---

### [아군] 선인장 인형 (총잡이 / Gunner)

```
A cute plant guardian character for a tower defense mobile game.
Chubby round barrel cactus body, short and squat.
Two short stubby cactus arms sticking out to the sides, small spines on the body.
Holding a large seed pod cannon in one arm, slightly raised and aimed forward.
Two small round dot eyes on the front, simple stitched smile.
Low-poly flat cel-shaded style, slightly rough unpolished 3D look.
Bright lime green body with darker green spines, warm sandy yellow seed pod.
Bold outlines, simple clean design, no fine texture details.
Full body visible, centered on a pure white background.
Front-facing 3/4 view, idle ready pose.
No background, no shadows, no text.
Game asset concept art style.
```

**성급별 변형**
- ⭐ 1성: 기본 프롬프트
- ⭐⭐ 2성: `larger body, two seed pod cannons, small flower blooming on top of the head`
- ⭐⭐⭐ 3성: `very large body, golden seed pod cannon, multiple flowers on head, glowing green eyes, extra cactus arms`

---

### [아군] 이끼 버섯 (마법사 / Mage)

```
A cute plant guardian character for a tower defense mobile game.
Round soft body made of dense moss, like a fluffy green sphere.
Short stubby legs barely visible under the mossy body.
Wearing a large wide mushroom cap as a hat, slightly tilted.
Holding a glowing crystal staff made of a twisted twig, tip glowing soft purple.
Two large round sleepy dot eyes on the front.
Low-poly flat cel-shaded style, slightly rough unpolished 3D look.
Deep moss green body, muted violet mushroom cap with pale spots, soft purple glow on staff.
Bold outlines, simple clean silhouette, no fine texture details.
Full body visible, centered on a pure white background.
Front-facing 3/4 view, calm casting pose.
No background, no shadows, no text.
Game asset concept art style.
```

**성급별 변형**
- ⭐ 1성: 기본 프롬프트
- ⭐⭐ 2성: `larger mushroom hat, two glowing orbs orbiting the body, brighter purple glow`
- ⭐⭐⭐ 3성: `enormous mushroom hat, three glowing orbs, ancient glowing runes on the cap, eyes fully glowing purple`

---

### [아군] 나무 요정 (궁수 / Archer)

```
A cute plant guardian character for a tower defense mobile game.
Slim but still rounded small body made of pale smooth wood, like a young sapling.
Slightly longer arms than other units, holding a bow made of a curved green branch.
Small fresh green leaf wings on the back, decorative not functional.
Small acorn cap on the head as a helmet.
Two bright alert dot eyes, small leafy eyebrows.
Low-poly flat cel-shaded style, slightly rough unpolished 3D look.
Light warm wood beige body, bright fresh green leaves and bow, small brown acorn cap.
Bold outlines, simple clean silhouette, no fine texture details.
Full body visible, centered on a pure white background.
Front-facing 3/4 view, aiming pose with bow slightly drawn.
No background, no shadows, no text.
Game asset concept art style.
```

**성급별 변형**
- ⭐ 1성: 기본 프롬프트
- ⭐⭐ 2성: `larger body, two sets of leaf wings, quiver full of glowing seed arrows on back`
- ⭐⭐⭐ 3성: `golden bark body, large blooming flower bow, glowing green eyes, full leaf armor`
