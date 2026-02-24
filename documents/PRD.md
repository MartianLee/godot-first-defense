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
- **아군 (Player Units)**: 사람 형태보다는 **식물 기반의 수호자**들. 통통하고 단순한 식물 실루엣을 가지며, 팔다리가 짧고 몸통이 크고 둥근 로우폴리 형태. 예) 전사 = 굵은 줄기에 잎사귀 갑옷을 두른 덩굴 골렘, 궁수 = 긴 가지 팔로 활을 쏘는 나무 요정, 마법사 = 버섯 모자를 쓴 이끼 구체, 총잡이 = 씨앗 포드를 발사하는 선인장 인형. 전체적으로 조금 엉성하고 귀여운 인상.
- **적군 (Enemies)**: **버섯 군단**. 기본 적은 둥글고 통통한 버섯 갓(캡) 아래에 짧은 다리 두 개가 달린 형태. 눈은 단순한 점 두 개. 상위 적은 갓이 더 크거나 뿔이 달리거나 색이 달라지는 식으로 변형. 전체적으로 귀엽지만 약간 섬뜩한 느낌을 목표로 함.
- **거점 (Base)**: 숲속의 작은 오두막. (현재는 체력만 존재하나 추후 방어 기믹 추가 가능)

### 3.2. 유닛 시스템
- **클래스 (Class)**: 직업에 따른 고유 공격 패턴 보유
    - **전사**: 근접 저지 및 범위 공격
    - **궁수**: 빠른 단일 타겟 원거리 공격
    - **마법사**: 느리지만 강력한 원소 마법(광역)
    - **총잡이**: 직선 관통 또는 연사 공격
- **원소 속성 (Element)**: 화염, 냉기, 전기, 땅 (속성 간 시너지 발생)
- **성급 및 조합**: 동일 유닛 3개 합체 시스템 (1성 -> 2성 -> 3성)

### 3.3. 전투 및 배치 메카닉
- **실시간 배치 전환**: 전투가 진행 중인 상황에서도 유닛의 위치를 자유롭게 변경하여 적의 경로에 대응 가능
- **긴급 구매**: 전투 도중 부족한 화력을 메꾸기 위해 상점에서 즉시 유닛을 구매하여 전장에 투입하는 전략적 플레이 지원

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

스킬 트리는 **전역(Global) 뿌리**와 **클래스별(Per-Class) 가지**로 구성된다.
클래스 가지는 해당 전역 Tier 1 노드를 하나 이상 해금한 후 접근 가능.

#### 스킬 포인트 재분배 (Reset)
- 소비한 정수의 **10%** 를 추가로 지불하면 모든 포인트를 회수하여 재분배 가능.
  예시: 총 500 정수 소비 → 리셋 비용 50 정수.
- 해금 여부(노드 활성화 상태)가 아닌, 정수만 반환됨.

---

#### [전역 트리 (Global Tree)]

| Tier | 노드명 | 효과 | 비용 (정수) | 선행 조건 |
|---|---|---|---|---|
| 1 | 전사 훈련 | 모든 유닛 공격력 +5% / +10% / +15% (3레벨) | 50 / 100 / 150 | — |
| 1 | 숲의 가호 | 모든 유닛 최대 HP +10% / +20% / +30% | 50 / 100 / 150 | — |
| 1 | 생명의 오두막 | 오두막 최대 HP +3 / +6 / +10 | 50 / 100 / 150 | — |
| 2 | 전략적 매복 | 런 시작 시 추가 골드 +15 / +30 / +50 | 150 / 200 / 300 | 전역 T1 중 1개 이상 |
| 2 | 황금 숲 | 적 처치 시 골드 +1 추가 획득 | 200 | 전역 T1 중 1개 이상 |
| 2 | 응급 보급 | 런 시작 시 무작위 1성 유닛 1기 무료 지급 | 250 | 전역 T1 중 1개 이상 |
| 3 | 오두막 재생 | 웨이브 클리어 시 오두막 HP 1 회복 | 400 | 전역 T2 중 1개 이상 |
| 3 | 원소의 연결 | 원소 시너지 발동 조건: 2개 → 1개 | 500 | 전역 T2 중 2개 이상 |

---

#### [클래스별 트리 (Per-Class Trees)]

**전사 (Bear Warrior)**

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 강철 의지 | 전사 최대 HP +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 1 | 광전사의 분노 | 전사 공격력 +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 2 | 도발 | 전사가 인접한 적의 우선 타겟이 됨 (적이 가장 가까운 전사를 먼저 공격) | 200 | 전사 T1 중 1개 |
| 2 | 광역 강타 | 전사 공격이 근접한 추가 적 1명에게 50% 데미지 | 250 | 전사 T1 중 1개 |

**궁수 (Rabbit Archer)**

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 매의 눈 | 궁수 사거리 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 1 | 연속사 | 궁수 공격 속도 +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 2 | 독화살 | 궁수 공격에 20% 확률로 독 부여 (2초 동안 초당 추가 데미지) | 200 | 궁수 T1 중 1개 |
| 2 | 꿰뚫는 화살 | 궁수 투사체가 추가 적 1명을 관통 | 250 | 궁수 T1 중 1개 |

**마법사 (Cat Mage)**

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 마법 집중 | 마법사 공격력 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 1 | 원소 증폭 | 마법사 광역 공격 범위 +20% / +40% | 75 / 150 | 전역 T1 해금 |
| 2 | 마나 흐름 | 마법사 공격 속도 +20% | 200 | 마법사 T1 중 1개 |
| 2 | 원소 폭발 | 마법사 10회 공격마다 자동으로 다음 공격이 2배 데미지 | 250 | 마법사 T1 중 1개 |

**총잡이 (Fox Gunner)**

| Tier | 노드명 | 효과 | 비용 | 선행 조건 |
|---|---|---|---|---|
| 1 | 고속 탄창 | 총잡이 공격 속도 +15% / +30% | 75 / 150 | 전역 T1 해금 |
| 1 | 관통 탄환 | 총잡이 투사체가 추가 적 1 / 2명을 관통 | 75 / 150 | 전역 T1 해금 |
| 2 | 조준 사격 | 총잡이 치명타 확률 15%, 치명타 시 데미지 2배 | 200 | 총잡이 T1 중 1개 |
| 2 | 포격 지원 | 총잡이가 5번 공격할 때마다 자동으로 소형 폭발 투사체 발사 (근처 범위 피해) | 250 | 총잡이 T1 중 1개 |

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

## 6. 향후 확장 계획
- 오두막의 업그레이드 (자동 포탑 설치, 마법 장벽 등)
- 더 다양한 동물 종족 및 원소 시너지 효과 확장
- 다양한 숲 테마 (단풍 숲, 눈 덮인 숲 등)

## 7. 모바일 출시 필수 요구사항 (Mobile Release Critical Checklist)
> **경고**: 아래 항목들은 선택 사항이 아닌 **출시 승인(Review) 및 사용자 경험(UX) 방어**를 위한 필수 항목임.

### 7.1. 터치 인터페이스 및 조작 (Touch & Input)
- **멀티터치 지원**:
    - [ ] **핀치 투 줌 (Pinch-to-Zoom)**: 두 손가락으로 카메라 줌인/아웃 지원 필수.
    - [ ] **팬 (Pan)**: 한 손가락 드래그로 카메라 시점 이동 구현 (경계 제한 설정 필수).
- **터치 타겟 크기**:
    - [ ] 모든 버튼 및 상호작용 요소는 최소 **44x44 pt (약 7-9mm)** 이상이어야 함. (현재 버튼 크기 검토 필요)
    - [ ] 유닛 드래그 시 손가락이 유닛을 가리지 않도록 **터치 오프셋(Y축 상향)** 적용 필수.

### 7.2. 화면 대응 및 UI (Screen & Safe Area)
- **세이프 에어리어 (Safe Area)**:
    - [ ] **노치(Notch) 및 다이나믹 아일랜드 대응**: 상단/좌우 UI가 잘리지 않도록 `MarginContainer` 및 `Safe Area` API 적용.
    - [ ] **다양한 화면비**: 16:9, 18:9, 19.5:9, 4:3 (태블릿) 등 모든 비율에서 UI가 깨지지 않도록 앵커(Anchor) 재설정.
- **가독성**:
    - [ ] 모바일 작은 화면(5인치 기준)에서도 텍스트가 읽혀야 함. 최소 폰트 크기 14pt 이상 권장.

### 7.3. 앱 수명주기 및 안정성 (Lifecycle & Stability)
- **백그라운드 처리**:
    - [ ] **자동 일시정지 (Auto-Pause)**: 홈 버튼, 전화 수신, 알림 등으로 앱이 백그라운드로 갈 때 게임 자동 일시정지 필수.
    - [ ] **상태 저장**: 앱 강제 종료 후 재실행 시 진행 중이던 웨이브 상태 복구 기능 (선택적이나 권장).
- **종료 방지**:
    - [ ] 뒤로가기(Android Back Button) 키 입력 시 바로 종료되지 않고 "종료하시겠습니까?" 팝업 출력.

### 7.4. 최적화 및 성능 (Optimization)
- **렌더링**:
    - [ ] **CSG 노드 제거**: 현재 프로토타입에 사용된 `CSGBox`, `CSGCylinder` 등은 실시간 연산 비용이 높으므로 반드시 **ArrayMesh**로 변환하거나 모델링 툴(Blender)로 제작된 에셋으로 교체.
    - [ ] **배터리 관리**: 메뉴 화면 등 정적인 장면에서는 프레임 속도(FPS) 제한 (예: 30fps).
- **리소스**:
    - [ ] 텍스처 압축: 모바일 포맷(ETC2, ASTC) 적용 확인.

### 7.5. 피드백 및 편의기능 (Feedback & QoL)
- **햅틱 피드백 (Haptics)**:
    - [ ] 유닛 배치 성공, 적 처치, 버튼 클릭 시 미세한 진동 피드백 추가 (설정에서 On/Off 가능해야 함).
- **설정 메뉴**:
    - [ ] **사운드**: BGM / SFX(효과음) 볼륨 개별 조절.
    - [ ] **진동**: On/Off.

### 7.6. 스토어 정책 준수 (Store Compliance)
- **권한 관리**:
    - [ ] 불필요한 권한(위치, 카메라 등) 모두 제거. `AndroidManifest.xml` 및 `Info.plist` 검수.
- **계정 및 데이터**:
    - [ ] (추후 적용 시) "계정 삭제" 버튼 필수 (Apple App Store 필수 정책).

---

## 부록. 3D 에셋 생성 프롬프트 메모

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
