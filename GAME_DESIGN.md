# NANACA CRASH 게임 기획 문서

## 1. 게임 개요

**장르**: 2D 물리 기반 비행 거리 게임
**목표**: 캐릭터를 최대한 멀리 날려보내기
**원작**: NANACA†CRASH!! (Flash 게임)

### 핵심 게임플레이
1. 발사 시 각도와 파워 선택
2. 비행 중 마우스 클릭으로 Aerial Crash 발동 (상승/하강 전환)
3. 캐릭터와 충돌하여 가속/감속/특수 효과 획득
4. 최대 거리 도달 시 게임 종료

---

## 2. 현재 구현 상태 (v0.1)

### ✅ 구현 완료
- [x] 발사 시스템 (각도: -10° ~ -80°, 파워: 300~800)
- [x] 기본 물리 엔진 (중력, 속도, 바운스)
- [x] 무한 스크롤링 (배경, 지면, 캐릭터 동적 생성)
- [x] 4종 캐릭터 (KICK, PUNCH, BLOCK, STOP)
- [x] 기본 UI (거리, 높이, 속도, Aerial 횟수)
- [x] 다음 캐릭터 미리보기 (3명)

### ⏳ 부분 구현
- [ ] Aerial Crash (함수만 있고 실제 동작 안함)
- [ ] 캐릭터 효과 (단순 가속만 구현, 다양성 부족)

### ❌ 미구현
- [ ] 상승/하강 상태 기반 Aerial Crash
- [ ] 게임 종료 조건
- [ ] 점수 및 콤보 시스템
- [ ] Special 콤보
- [ ] C.F.F. (코믹 역장) 시스템
- [ ] 게이지 시스템
- [ ] 다양한 캐릭터 효과

---

## 3. 구현 계획 (우선순위별)

### Phase 1: 핵심 게임플레이 (필수)

#### 1.1 Aerial Crash 시스템 ⭐⭐⭐
**중요도**: 최우선 (게임의 핵심 조작)

**기능 설명**:
- 플레이어가 공중에서 마우스 클릭 시 비행 방향 전환
- **하강 중 클릭**: 상승으로 전환 (3회 제한)
- **상승 중 클릭**: 게이지 충전 → 하강으로 강제 전환

**구현 요소**:
```gdscript
# player.gd에 추가
var is_ascending: bool  # 상승 중인지 하강 중인지
var aerial_gauge: float = 0.0  # 게이지 (0.0 ~ 100.0)

func aerial_crash():
    if aerial_crashes_remaining <= 0:
        return

    if is_ascending:
        # 상승 중: 게이지 충전 후 하강 전환
        aerial_gauge += 33.3  # 1/3 충전
        velocity.y = abs(velocity.y)  # 하강으로 전환
    else:
        # 하강 중: 상승으로 전환
        aerial_crashes_remaining -= 1
        velocity.y = -abs(velocity.y) * 1.2  # 상승 + 부스트
```

**UI 추가**:
- Aerial 게이지 바 (화면 중앙 상단)
- Aerial 남은 횟수 아이콘 표시

---

#### 1.2 게임 종료 조건 ⭐⭐⭐
**중요도**: 필수

**종료 조건**:
1. **완전 정지**: 속도가 0이고 지면에 2초 이상 정지
2. **화면 밖 이탈**: Y 좌표가 일정 범위 벗어남
3. **STOP 캐릭터 충돌**: 미사토(STOP) 일반 충돌 시 즉시 종료

**구현**:
```gdscript
# game_world.gd에 추가
var stop_timer: float = 0.0
const STOP_TIME_LIMIT = 2.0

func _process(delta):
    if player.is_grounded and player.velocity.length() < 10.0:
        stop_timer += delta
        if stop_timer >= STOP_TIME_LIMIT:
            end_game()
    else:
        stop_timer = 0.0
```

**결과 화면**:
- 최종 거리
- 최대 높이
- 총 점수
- 콤보 수
- 재시작 버튼

---

#### 1.3 다양한 캐릭터 효과 ⭐⭐
**중요도**: 높음

**원작 캐릭터 효과**:

| 캐릭터 | 효과 | 우선순위 |
|--------|------|----------|
| 키리 (KICK) | 속도 x2, 각도 -45° | ✅ 구현됨 |
| 미키 (PUNCH) | 속도 x2.5, 각도 -60° | ✅ 구현됨 |
| 사쿠라바 (BLOCK) | **각도 90° 반전** | ⭐ 필수 |
| 미사토 (STOP) | **강제 정지** (Special 시 초가속) | ⭐⭐⭐ 최우선 |
| 토모키 (SLOW) | 속도 x0.5 감속 | ⭐ 중요 |
| 요코 (SHIELD) | 다른 캐릭터 효과 차단 | ⭐ 선택 |

**구현 우선순위**:
1. **미사토 (STOP)**: 강제 정지 - 게임에 긴장감 추가
2. **사쿠라바 (BLOCK)**: 각도 반전 - 전략적 요소
3. **토모키 (SLOW)**: 감속 - 난이도 조절
4. **요코 (SHIELD)**: C.F.F. 시스템과 연계

**미사토 구현 예시**:
```gdscript
# character.gd
CharacterType.STOP:
    if is_special_active:
        # Special 상태: 초가속
        player.velocity = Vector2(5000, -3000)
    else:
        # 일반 상태: 강제 정지
        player.velocity = Vector2(0, 0)
        player.is_stopped = true
        game_world.end_game()
```

**사쿠라바 구현 예시**:
```gdscript
CharacterType.BLOCK:
    # 각도 90도 반전 (상승 중 → 하강, 하강 중 → 상승)
    player.velocity.y = -player.velocity.y
    # 속도는 유지하거나 약간 증가
    player.velocity *= 1.1
```

---

### Phase 2: 게임성 확장 (중요)

#### 2.1 점수 및 콤보 시스템 ⭐⭐
**중요도**: 높음

**점수 계산 요소**:
- 비행 거리: 1m = 10점
- 캐릭터 충돌: 타입별 점수 차등
  - KICK: 100점
  - PUNCH: 200점
  - BLOCK: 150점
  - STOP: 0점 (게임 종료)
- Aerial Crash: 50점
- 콤보 배율: 연속 충돌 시 x1.5, x2.0, x2.5...

**콤보 시스템**:
```gdscript
var combo_count: int = 0
var combo_timer: float = 0.0
const COMBO_TIMEOUT = 3.0

func on_character_hit():
    combo_count += 1
    combo_timer = COMBO_TIMEOUT
    var score = base_score * (1.0 + combo_count * 0.5)
```

**UI 추가**:
- 점수 표시 (좌상단)
- 콤보 카운터 (중앙, 큰 폰트로 강조)
- 획득 점수 팝업 (충돌 위치에 표시)

---

#### 2.2 Special 콤보 시스템 ⭐
**중요도**: 중간

**Special 발동 조건**:
- 특정 캐릭터 조합 순서대로 충돌
- 예: KICK → PUNCH → KICK = "Rising Combo"
- 예: PUNCH → PUNCH → PUNCH = "Triple Punch"

**Special 효과**:
- 초가속 (속도 x3)
- 각도 최적화 (-45°)
- 추가 점수 (1000점)
- Aerial 횟수 +1 보너스

**구현**:
```gdscript
var collision_history: Array[int] = []

func check_special_combo():
    if collision_history == [0, 1, 0]:  # KICK-PUNCH-KICK
        activate_special("Rising Combo")
    elif collision_history.slice(-3) == [1, 1, 1]:  # PUNCH x3
        activate_special("Triple Punch")
```

---

#### 2.3 게이지 시스템 ⭐
**중요도**: 중간

**게이지 타입**:
1. **Aerial 게이지**: 상승 중 클릭 시 충전
   - 100% 도달 시 강제 하강
   - 충전 속도: 33.3%/클릭
   - UI: 화면 중앙 상단, 수평 바

2. **Special 게이지**: 캐릭터 충돌 시 충전
   - 100% 도달 시 Special 발동 가능
   - 충전량: 캐릭터별 차등
   - UI: 화면 하단, 원형 게이지

---

### Phase 3: 고급 기능 (선택)

#### 3.1 C.F.F. (코믹 역장) 시스템 ⭐
**중요도**: 낮음 (완성도 향상)

**발동 조건**:
- 요코(SHIELD) 캐릭터 충돌 후
- 100m 단위 지점에서 여성 캐릭터 충돌 시

**4가지 효과**:
1. **Double Impact**: 충돌 효과 2배
2. **Charge Blast**: 초가속 + 각도 -30°
3. **Parachute**: 느린 하강 + 안전 착지
4. **Bound Boost**: 지면 바운스 시 높이 3배

**구현 플래그**:
```gdscript
var cff_active: bool = false
var cff_next_milestone: float = 100.0

func on_shield_collision():
    cff_active = true
    cff_next_milestone = floor(total_distance / 100) * 100 + 100
```

---

#### 3.2 추가 캐릭터 및 변형
- 각 캐릭터의 "분노" 버전 (효과 2배)
- 랜덤 이벤트 캐릭터 (극저확률, 극강 효과)

---

## 4. 기술적 구현 방향

### 4.1 파일 구조
```
scripts/
├── player.gd              # 플레이어 물리, Aerial
├── character.gd           # 캐릭터 베이스 (확장 예정)
├── game_world.gd          # 게임 월드, 스폰 관리
├── game_ui.gd             # UI 업데이트
├── launch_system.gd       # 발사 시스템
├── score_manager.gd       # NEW: 점수/콤보 관리
├── special_system.gd      # NEW: Special 콤보
└── cff_system.gd          # NEW: C.F.F. 시스템

scenes/
├── game_world.tscn
├── player.tscn
├── character_kick.tscn
├── character_punch.tscn
├── character_block.tscn
├── character_stop.tscn
├── character_slow.tscn    # NEW
├── character_shield.tscn  # NEW
└── ui/
    ├── result_screen.tscn # NEW
    └── gauge_ui.tscn      # NEW
```

### 4.2 상태 관리
```gdscript
# game_world.gd
enum GameState {
    LAUNCHING,    # 발사 중 (각도/파워 선택)
    FLYING,       # 비행 중
    GAME_OVER     # 게임 종료
}

var game_state: GameState = GameState.LAUNCHING
```

### 4.3 데이터 관리
```gdscript
# 게임 결과 데이터
class_name GameResult

var final_distance: float
var max_height: float
var total_score: int
var max_combo: int
var character_hits: Dictionary  # {character_type: count}
var aerial_used: int
var specials_activated: int
```

---

## 5. 개발 로드맵

### Week 1: 핵심 게임플레이
- [ ] Aerial Crash 시스템 완성
- [ ] 게임 종료 조건 구현
- [ ] 미사토(STOP) 강제 정지 효과
- [ ] 결과 화면 UI

### Week 2: 캐릭터 다양성
- [ ] 사쿠라바(BLOCK) 각도 반전
- [ ] 토모키(SLOW) 감속 효과
- [ ] 캐릭터 스프라이트 추가
- [ ] 캐릭터 효과 시각화 (파티클, 사운드)

### Week 3: 점수 시스템
- [ ] 점수 계산 로직
- [ ] 콤보 시스템
- [ ] 점수 UI (실시간, 팝업)
- [ ] 랭킹 시스템 (로컬 저장)

### Week 4: 고급 기능
- [ ] Special 콤보 시스템
- [ ] 게이지 UI
- [ ] C.F.F. 시스템
- [ ] 추가 폴리싱 (애니메이션, 사운드, 이펙트)

---

## 6. 참고 자료

- **원작 게임**: NANACA†CRASH!! (Flash)
- **원작 위키**: https://namu.wiki/w/NANACA†CRASH!!
- **현재 프로젝트**: Godot 4.4.1, GDScript

---

## 7. 변경 이력

- **2025-12-28**: 초안 작성
  - 나무위키 분석 기반
  - 현재 구현 상태 정리
  - Phase별 구현 계획 수립
