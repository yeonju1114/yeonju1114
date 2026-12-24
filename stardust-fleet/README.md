# 별먼지 선단 (Stardust Fleet)

방치형 도트 게임 (Godot 4 + GDScript, Steam 목표). **모토: 내 함선을 도시처럼 꾸미고 키운다.** 기획은 [docs/design.md](docs/design.md) (v1.1).

## 폴더 구조

| 경로 | 내용 |
|---|---|
| `docs/design.md` | 통합 설계서 |
| `docs/art_design.md` | 디자인 설계도 v1.0 (12/20 확정) (화면 배치·팔레트·스프라이트 규격·폰트·번역, 목업은 `docs/art/`) |
| `docs/CODING_RULES.md` | Claude Code·로컬 Llama 공통 코딩 규칙 |
| `docs/MODULE_SPECS.md` | 모듈 명세 (공식·상수·데이터 규칙) |
| `docs/BETA.md` | **1차 베타 범위·기본값·실행 방법·검증 기록** |
| `data/` | `crew`, `ship_class`, `module`, `decoration`, `mission` JSON + `schema/` |
| `scripts/core/` | 순수 로직 (BigNum, ModuleProduction(v1.1), Ambience, ShipLayout, OfflineReward, SaveGame, GameState, MainScreenModel) |
| `scripts/game/` | `game.gd` autoload `Game` (데이터·세이브 로드, 틱 루프, 30초 자동 저장) |
| `scripts/ui/`, `scenes/` | 메인 화면 (`main.tscn`: 오른쪽 패널 방·장식·승무원 탭, 원정 지도·소환·상점 페이지, 전투 연출, 팝업) |
| `export_presets.cfg` | Windows·macOS·Linux 내보내기 설정 (`../build/` 로 출력) |
| `assets/fonts/` | 갈무리 Galmuri9·Galmuri11 (SIL OFL 1.1, `OFL.txt` 동봉) |
| `locale/strings.csv` | 화면 문구 번역 (`keys,ko,en`, 기본 로캘 ko) |
| `tests/` | 헤드리스 테스트 러너(`run_tests.gd`, 런타임 오류도 FAIL 처리) + 테스트 |
| `tools/` | `check.sh`(품질 게이트), `validate_data.py`, `check_forbidden.sh`, `run_local_task.py`(로컬 모델 자동 실행) |
| `tasks/` | 로컬 Llama용 작업 카드·프롬프트, `checks/`(카드 조건 검사기) |

## 맥 최초 설정 (1회)

```bash
bash tools/setup_mac.sh            # 계획만 출력 (dryrun)
bash tools/setup_mac.sh --apply    # Godot(cask)·venv·jsonschema 설치 후 check.sh 실행
```

Homebrew가 필요하다. 설정 결과는 `tools/check.local.conf`(git 제외)에 저장된다.

## 사용법

```bash
pip install jsonschema                 # 데이터 검증용 (1회)
export GODOT_BIN=/path/to/godot4       # 필요 시 tools/check.conf 에서도 설정 가능
bash tools/check.sh                    # 금지 문법 → 데이터 검증 → Godot 테스트 → 도구 테스트
```

Godot가 없으면 3단계(GDScript 테스트)는 건너뛰며, 이 경우 **GDScript 코드는 미검증** 상태다.

## 역할 분담

| 담당 | 작업 |
|---|---|
| Claude Code | 구조·명세·테스트·핵심 로직·스팀 연동·리뷰 |
| 로컬 Llama | 데이터 대량 작성, 반복 UI, 단순 테스트 확장 (카드 단위) |

데이터 카드 자동 실행 (Ollama 필요, 기본 모델 `qwen3:14b`, 자세한 내용은 [tasks/PROMPT_TEMPLATE.md](tasks/PROMPT_TEMPLATE.md)):

```bash
.venv/bin/python tools/run_local_task.py tasks/TASK-001-demon-crew-data.md
```

## 확인 필요

- `project.godot` 의 `config/features` 는 4.7 (Godot 4.7.2에서 검증). 다른 버전을 쓰면 맞춰 수정
- 모든 수치는 초기 안 (프로토타입에서 튜닝)
- 모듈 생산(`module_production.gd`)은 v1.1 공식. `style_bonus`·`ambience_bonus`는 `Ambience`가 계산해 전달 (MODULE_SPECS §4)
- 레벨업 비용 증가율 1.10, 새 게임 시작 고철 50은 초기 안 (MODULE_SPECS §8)
- 화면은 베타: 방 타일·승무원·장식은 색 블록(임시). 글자는 `locale/strings.csv` + 갈무리 폰트
- 1차 베타 기본값(경험치 곡선, 시작 구성, 소환·원정 수치 등)은 [docs/BETA.md](docs/BETA.md)

## 빌드 (내보내기)

```bash
godot --headless --path . --export-release macOS   ../build/macos/StardustFleet.zip
godot --headless --path . --export-release Windows ../build/windows/StardustFleet.exe
```

Godot 4.7.2 내보내기 템플릿이 필요하다. macOS는 ad-hoc 서명만 된다(공증 없음).
