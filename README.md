# NANACA CRASH - Godot Edition

나나카 크래시 게임의 Godot 4.4 포팅 버전입니다.

## 게임 설명

나나카를 조작하여 타이치를 최대한 멀리 날려보내는 게임입니다!

## 게임 방법

1. **시작**: 게임이 시작되면 자동으로 초기 킥으로 날아갑니다
2. **Aerial Crash**: 마우스 클릭으로 공중에서 방향 전환 + 가속 (3회 제한)
   - 하강 중 클릭: 상승으로 전환
   - 상승 중 클릭: 하강으로 전환
3. **특수 캐릭터**: 필드에 있는 캐릭터들과 충돌하여 더 멀리 날아가세요!

## 특수 캐릭터 종류

- **KICK (노란색)**: 높은 상승력 + 좋은 전진력
- **PUNCH (빨간색)**: 균형잡힌 부스트
- **BLOCK (파란색)**: 플레이어를 차단
- **STOP (빨강)**: 강제 정지

## 게임 오버

- 속도가 너무 느려지고 땅에 있으면 게임 오버
- 2초 후 자동으로 재시작

## 실행 방법

```bash
godot --path /Users/heejaekim/projects/nanaca-crash
```

또는 Godot 에디터에서 프로젝트를 열고 F5를 누르세요.

## 기술 스택

- **엔진**: Godot 4.4.1
- **언어**: GDScript
- **원본**: [nanaca-crash-web](../nanaca-crash-web)

## 게임 구조

```
nanaca-crash/
├── scripts/
│   ├── player.gd          # 플레이어 물리 및 로직
│   ├── character.gd       # 특수 캐릭터 시스템
│   ├── game_world.gd      # 게임 월드 관리
│   └── game_ui.gd         # UI 업데이트
├── scenes/
│   ├── player.tscn        # 플레이어 씬
│   ├── character_*.tscn   # 캐릭터 타입별 씬
│   └── game_world.tscn    # 메인 게임 씬
└── assets/
    └── sprites/           # 원본 웹 버전의 스프라이트
