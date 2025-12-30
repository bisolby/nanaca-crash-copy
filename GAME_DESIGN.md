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

## 2. 현재 구현 상태 (v0.5)

### ✅ 구현 완료

#### 발사 시스템
- [x] 각도 선택: -10° ~ -80° (자동 진동, 클릭으로 선택)
- [x] 파워 선택: 100 ~ 3000 (자동 진동, 클릭으로 발사)
- [x] 시각화: 노란색 화살표(각도), 주황색 바(파워)
- [x] 발사 시 1.5배 줌, 게임 중 동적 줌 (0.5x ~ 1.0x)

#### Aerial Crash 시스템 ⭐
- [x] **상승 중**: 게이지 자동 충전 (초당 50%, 2초에 100%)
- [x] **하강 가능**: 게이지 100% + 화면 안 → 클릭으로 하강 발동
- [x] **하강 중**: Aerial 횟수 소모 → 클릭으로 상승 발동 (3회 제한)
- [x] **속도 기반 Force**: 현재 속도 > 3000 시 1.2배 부스트
- [x] **화면 체크**: 화면 안에서만 상승/하강 가능
- [x] **화살표 인디케이터**: 발동 가능 시 왼쪽 중간에 60x60 크기로 표시
- [x] **액션 이벤트**: 상승/하강 시 줌인 연출 (0.8초 일시정지)

#### 물리 엔진
- [x] 중력: 980.0 (일정)
- [x] 공기 저항: 0.998 (약함)
- [x] 지면 마찰: 0.97 (강함)
- [x] 바운스: 0.5 (속도 절반)
- [x] 자연스러운 포물선 궤적

#### 캐릭터 시스템 (6종)
- [x] **KICK** (30%): 속도 x2, 각도 -45°, 액션 연출
- [x] **PUNCH** (25%): 속도 x2.5, 각도 -60°, 액션 연출
- [x] **UP** (15%): 속도 75%, 각도를 -90°와 중간으로 조정
- [x] **BLOCK** (15%): Shield 획득 (UP/DOWN 1회 방어)
- [x] **DOWN** (10%): 속도 50%, 각도 유지
- [x] **STOP** (5%): 강제 정지

#### Shield 시스템
- [x] BLOCK 충돌 시 Shield 획득
- [x] Shield 보유 중 UP/DOWN 만나면 효과 무효화
- [x] Shield 방어 시 파란색 애니메이션 연출
- [x] UI에 [SHIELD] 표시

#### 무한 스크롤링
- [x] 동적 캐릭터 스폰 (800 간격)
- [x] 동적 지면 생성 (2000 단위)
- [x] ParallaxBackground (0.5배속)
- [x] 자동 정리 (화면 밖 객체 제거)

#### UI 시스템
- [x] 실시간 통계: 거리, 높이, 속도, Aerial 횟수
- [x] Aerial 게이지 바 (오렌지색, 300px)
- [x] 다음 캐릭터 미리보기 (3명)
- [x] 상태별 액션 안내 메시지
- [x] Shield 상태 표시

#### 게임 종료
- [x] 조건: 지면 + 속도 < 10 + 2초 대기
- [x] 결과 표시: 거리, 최대 높이
- [x] 자동 재시작 (2초 후)

#### 카메라 시스템
- [x] 플레이어 추적 (X+200 오프셋)
- [x] 하단 고정 (지면 기준)
- [x] 동적 줌: 높이 기반 (0.5x ~ 1.0x)
- [x] 액션 이벤트 줌인 (1.5배)

### ❌ 미구현
- [ ] 점수 및 콤보 시스템
- [ ] Special 콤보
- [ ] 랭킹 시스템
- [ ] 사운드 효과
- [ ] 파티클 효과

---

## 3. 좌표계 및 물리

### Godot 2D 좌표계
```
		↑ -Y (위)
		|
←───────┼───────→ X
  -X    |    +X (오른쪽)
		|
		↓ +Y (아래)
```

### 주요 상수
- **GROUND_Y**: `580` (지면 위치)
- **VIEWPORT**: `1152 x 600`
- **GRAVITY**: `980.0`
- **AERIAL_BOOST_FORCE**: `3000.0` (최소값)

### 속도와 방향
- `velocity.y < 0` → 상승 중 ⬆️
- `velocity.y > 0` → 하강 중 ⬇️
- `velocity.y = 0` → 정지

### 각도 표기
- `0°` = 오른쪽 →
- `-45°` = 오른쪽 위 ↗
- `-90°` = 위 ↑
- `45°` = 오른쪽 아래 ↘
- `90°` = 아래 ↓

---

## 4. 상세 시스템 설명

### 4.1 Aerial Crash 메커니즘

#### 게이지 충전 (상승 중)
```gdscript
const GAUGE_CHARGE_RATE = 50.0  # 초당 50%

if is_ascending and aerial_gauge < 100.0:
	aerial_gauge += GAUGE_CHARGE_RATE * delta
```

#### 하강 발동 (상승 중 + 게이지 100%)
```gdscript
func can_descend() -> bool:
	return not is_grounded and is_ascending and
		   aerial_gauge >= 100.0 and is_on_screen()

# 발동 시
var force = max(velocity.length() * 1.2, 3000.0)
velocity = Vector2(cos(45°) * force, sin(45°) * force)
aerial_gauge = 0.0
```

#### 상승 발동 (하강 중 + Aerial 남음)
```gdscript
func can_ascend() -> bool:
	return not is_grounded and not is_ascending and
		   aerial_crashes_remaining > 0 and
		   global_position.y < 530 and is_on_screen()

# 발동 시
aerial_crashes_remaining -= 1
var force = max(velocity.length() * 1.2, 3000.0)
velocity = Vector2(cos(-45°) * force, sin(-45°) * force)
```

### 4.2 캐릭터 효과

#### KICK (30%)
```gdscript
var new_speed = max(current_speed * 2, 3000.0)
var new_angle = deg_to_rad(-45)
# 액션 이벤트: 줌인 → 0.8초 대기 → 줌아웃
```

#### PUNCH (25%)
```gdscript
var new_speed = max(current_speed * 2.5, 3000.0)
var new_angle = deg_to_rad(-60)
# 액션 이벤트: 줌인 → 0.8초 대기 → 줌아웃
```

#### UP (15%)
```gdscript
if player.has_shield:
	# Shield 방어: 효과 무효화, 애니메이션 표시
	player.has_shield = false
else:
	# 속도 75%, 각도는 현재와 -90°의 중간
	var new_speed = current_speed * 0.75
	var new_angle = (current_angle + deg_to_rad(-90)) / 2.0
```

#### BLOCK (15%)
```gdscript
# Shield 획득
player.has_shield = true
# 파란색 효과
```

#### DOWN (10%)
```gdscript
if player.has_shield:
	# Shield 방어: 효과 무효화, 애니메이션 표시
	player.has_shield = false
else:
	# 속도 50%, 각도 유지
	var new_speed = current_speed * 0.5
```

#### STOP (5%)
```gdscript
# 강제 정지
player.velocity = Vector2.ZERO
```

### 4.3 Shield 시스템

#### 획득
- BLOCK 캐릭터 충돌 시 자동 획득
- 1회용 (UP 또는 DOWN 1회 방어)

#### 방어 연출
- BLOCK 스프라이트가 플레이어 앞에 나타남
- 파란색(0.5, 0.5, 1) → 흰색 페이드
- 1.5배 → 2.0배 확대
- 0.2초 후 사라짐

#### UI 표시
```
Aerial Crashes: 3 [SHIELD]
```

---

## 5. 파일 구조

```
scripts/
├── player.gd              # 플레이어 물리, Aerial, Shield
├── character.gd           # 캐릭터 베이스 (6종)
├── game_world.gd          # 게임 월드, 스폰, 액션 이벤트
├── game_ui.gd             # UI 업데이트, 화살표 인디케이터
├── launch_system.gd       # 발사 시스템 (각도, 파워)
└── launch_ui.gd           # 발사 UI

scenes/
├── game_world.tscn        # 메인 씬
├── player.tscn            # 플레이어
├── character_kick.tscn    # KICK 캐릭터
├── character_punch.tscn   # PUNCH 캐릭터
├── character_block.tscn   # BLOCK (Shield) 캐릭터
├── character_stop.tscn    # STOP 캐릭터
├── character_up.tscn      # UP 캐릭터
└── character_down.tscn    # DOWN 캐릭터

assets/sprites/
├── kicker-kick.png        # KICK 스프라이트
├── kicker-punch.png       # PUNCH 스프라이트
├── kicker-block.png       # BLOCK 스프라이트
├── kicker-stop.png        # STOP 스프라이트
├── kicker-up.png          # UP 스프라이트
├── kicker-down.png        # DOWN 스프라이트
├── move-kick.png          # KICK 액션 연출
├── move-punch.png         # PUNCH 액션 연출
├── arrow-up.png           # 상승 화살표
├── arrow-down.png         # 하강 화살표
└── background.png         # 배경
```

---

## 6. 향후 개발 계획

### Phase 1: 점수 시스템 (우선순위: 높음)
- [ ] 거리 기반 점수 (1m = 10점)
- [ ] 캐릭터 충돌 점수
- [ ] 콤보 시스템 (연속 충돌 배율)
- [ ] 실시간 점수 UI
- [ ] 최종 결과 화면

### Phase 2: 사운드 및 이펙트 (우선순위: 중간)
- [ ] BGM
- [ ] 효과음 (발사, 충돌, Aerial)
- [ ] 파티클 효과 (충돌, 부스트)
- [ ] 화면 쉐이크

### Phase 3: 추가 콘텐츠 (우선순위: 낮음)
- [ ] Special 콤보 시스템
- [ ] 추가 캐릭터
- [ ] 랭킹 시스템 (로컬 저장)
- [ ] 설정 메뉴

---

## 7. 참고 자료

- **원작 게임**: NANACA†CRASH!! (Flash)
- **원작 위키**: https://namu.wiki/w/NANACA†CRASH!!
- **현재 프로젝트**: Godot 4.4.1, GDScript

---

## 8. 변경 이력

- **2025-12-30**: v0.5 업데이트
  - Aerial Crash 시스템 완전 구현
  - UP/DOWN 캐릭터 추가
  - Shield 시스템 구현
  - 화살표 인디케이터 추가
  - 액션 이벤트 연출 완성
  - 구현 상태 대폭 업데이트

- **2025-12-28**: 초안 작성
  - 나무위키 분석 기반
  - 현재 구현 상태 정리
  - Phase별 구현 계획 수립
