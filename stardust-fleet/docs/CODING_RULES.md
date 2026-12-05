# 코딩 규칙 (Claude Code · 로컬 Llama 공통)

| 항목 | 규칙 |
|---|---|
| 엔진 | Godot 4.x, GDScript (Godot 3 문법 금지) |
| 언어 | 코드·식별자·주석은 **영문 ASCII**. 한글 설명은 `docs/` 또는 README |
| 파일 헤더 | 3줄: `# Role:` / `# Usage:` / `# Author: YeonJu / Version : 1.0` |
| 네이밍 | 변수·함수 `snake_case`, 클래스 `PascalCase`, 상수 `UPPER_SNAKE_CASE` |
| 불확실 값 | 추측하지 말고 `NEEDS CONFIRMATION` 주석 |
| 수치 | 밸런스 수치는 코드 상수 또는 `data/` JSON에만 둔다 (하드코딩 분산 금지) |
| 큰 수 | 자원 값은 `BigNum`만 사용 (`float` 직접 누적 금지) |
| 정적 함수 | 계산 모듈은 `static func` + 입력 인자만 사용 (전역 상태 의존 금지, 테스트 용이) |
| 위험 동작 | 파일 삭제·세이브 덮어쓰기는 위 한 줄 경고 주석 |

## Godot 3 → 4 금지·대체표

| 금지 (Godot 3) | 사용 (Godot 4) |
|---|---|
| `onready var` | `@onready var` |
| `export var` | `@export var` |
| `yield(...)` | `await ...` |
| `connect("sig", self, "fn")` | `sig.connect(fn)` |
| `KinematicBody2D` | `CharacterBody2D` |
| `tool` | `@tool` |

`tools/check_forbidden.sh`가 위 패턴을 자동 탐지한다.

## 변경 흐름

1. 명세(`docs/MODULE_SPECS.md`) 확인 → 2. 테스트 먼저 → 3. 구현 → 4. `bash tools/check.sh` 통과 → 5. 병합
