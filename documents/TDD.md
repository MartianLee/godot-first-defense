# [Project: First Defense] 기술 설계 문서 (TDD)

## 1. 시스템 아키텍처 개요
본 프로젝트는 Godot Engine의 노드 기반 구조와 **Signal-driven(신호 기반)** 아키텍처를 결합하여 시스템 간 결합도를 낮추고 확장성을 높였습니다.

### 1.1. 핵심 아키텍처 패턴
- **Global Signal Bus (GameEvents.gd)**: 싱글톤(Autoload)을 활용하여 전역적인 상태 변화(골드, 체력, 웨이브, 시너지)를 전파.
- **Manager-driven Logic**: 각 핵심 기능(Shop, Wave, Unit, Placement)을 전담하는 매니저 노드들이 `Main` 씬에 위치하여 중앙 제어.

## 2. 주요 시스템 상세

### 2.1. 전투 및 엔티티 (Entities)
- **Unit (Animal Warrior)**: `CharacterBody3D` 기반. 2D 빌보드 스프라이트 사용. `Area3D`로 적을 감지하며, 클래스 및 시너지에 따른 속성 데미지를 연산.
- **Enemy (Dark Soldier)**: `PathFollow3D` 기반. `Path3D` 경로를 따라 이동하며, 체력과 속도 정보를 보유. 빙결(Slow) 등 상태 이상 로직 포함.
- **Projectile**: 투사체 기반 공격 유닛들을 위한 물리 개체. 타겟 추적 및 충돌 판정.

### 2.2. 유닛 관리 및 조합 (UnitManager)
- **Combination**: 새로운 유닛 배치 시 전수 조사를 통해 동일 유닛 3개를 찾아 상위 성급으로 병합.
- **Synergy**: 전장에 배치된 유닛들의 원소(Element) 속성을 실시간 카운팅하여 버프 데이터를 모든 유닛 및 UI에 전파.

### 2.3. 상점 및 경제 (ShopManager)
- **Random Slots**: 리롤(Reroll) 시 랜덤 시드 기반으로 클래스 및 원소를 조합한 5개의 유닛 생성.
- **Placement Linking**: 구매 즉시 `PlacementManager`의 드래그 상태로 연결하여 끊김 없는 사용자 경험 제공.

### 2.4. 웨이브 및 게임 흐름 (WaveManager)
- **Phase State Machine**: `Preparation(준비)`과 `Wave(전투)` 상태를 전환.
- **Scaling Difficulty**: 웨이브 번호에 비례하여 적의 스탯(HP, Speed, Count)을 동적으로 증가시킴.

## 3. UI/UX 시스템 (HUD)
- **Context-aware Info**: 유닛 클릭/호버 시 해당 인스턴스의 정보를 읽어와 우측 패널에 실시간 렌더링.
- **Input Raycasting**: 3D 공간의 마우스 좌표를 레이캐스팅하여 유닛(Layer 2)과 바닥(Layer 1)을 구분하여 선택 및 이동 처리.

## 4. 데이터 구조 및 레이어 설정
- **Layer 1 (Ground)**: 유닛 배치 및 이동 영역.
- **Layer 2 (Units)**: 아군 유닛 선택 및 합체 감지.
- **Layer 3 (Enemies)**: 적 유닛 피격 판정 전용.

## 5. 향후 확장 고려 사항
- 유닛 데이터의 리소스화 (JSON 또는 Godot Resource 기반 데이터 시트 분리).
- 애니메이션 상태 머신(AnimationTree) 도입을 통한 스프라이트 연출 강화.
