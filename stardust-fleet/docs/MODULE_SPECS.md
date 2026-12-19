# 모듈 명세 (초기 안 — 수치는 프로토타입에서 튜닝)

기준 설계서: [design.md](design.md) v1.1 (함선 꾸미기). 모든 수치는 **확인 필요(초기 안)** 이다.

## 구현 상태

| 모듈 | 파일 | 상태 |
|---|---|---|
| BigNum | `scripts/core/bignum.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| ModuleProduction | `scripts/core/module_production.gd` | 구현됨 (**v1.1 공식**, Godot 4.7.2 테스트 통과) |
| OfflineReward | `scripts/core/offline_reward.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| Ambience | `scripts/core/ambience.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| ShipLayout | `scripts/core/ship_layout.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| SaveGame | `scripts/core/save_game.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| GameState | `scripts/core/game_state.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| Game (autoload) | `scripts/game/game.gd` | 구현됨 (시작·저장 로직 테스트 통과, 헤드리스 실행 확인. 실제 플레이 중 30초 자동 저장·종료 시 저장은 미검증) |
| MainScreenModel | `scripts/core/main_screen_model.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| 메인 화면 | `scenes/main.tscn`, `scripts/ui/main_screen.gd` | 구현됨 (주입 상태로 흐름 테스트 통과, 헤드리스 실행 확인. 실제 화면 클릭·글자 표시는 미검증) |

## 1. BigNum (`scripts/core/bignum.gd`)

| 항목 | 내용 |
|---|---|
| 표현 | `value = mantissa × 10^exponent`, 정규화: `1 ≤ |mantissa| < 10` (0은 mantissa=0, exponent=0) |
| 생성 | `from_float(v)`, `from_parts(m, e)` |
| 연산 | `add`, `sub`(결과가 음수면 0), `mul`, `mul_float`, `compare`(-1/0/1), `gte`, `to_float`, `copy` |
| 덧셈 컷오프 | 지수 차이가 15 초과면 큰 쪽을 그대로 반환 |
| 포맷 | 지수 6 미만: 정수 문자열, 이상: `"%.2fe%d"` (예: `1.50e9`) |
| 제한 | 음수 비교는 미지원 (자원은 0 이상 가정) |

## 2. 모듈(방) 생산 — `ModuleProduction`

### 2-1. 이전 구현(v1.0, 폐기)

```
multiplier = facility_multiplier × (1 + Σ crew_bonus) × planet_affinity × race_synergy
```

### 2-2. 현재 구현(v1.1)

```
multiplier = level_bonus
           × (1 + Σ crew_bonus)
           × (1 + style_bonus)
           × race_synergy
           × (1 + ambience_bonus)
per_sec    = base_per_sec × multiplier
```

| 항목 | 규칙 |
|---|---|
| 입력 | `module = {main_role, level, slots_by_level}` (module.json 필드 + 인스턴스 레벨), `crews`, `style_bonus`, `ambience_bonus` (둘 다 Ambience가 계산·상한 적용 후 전달, 기본 0) |
| level_bonus | `1 + 0.25 × (module_level − 1)` (기존 facility_multiplier 대체, 레벨 1 미만은 1로 처리) |
| crew_bonus | `GRADE_EFFICIENCY[grade] × role_factor × (1 + 0.02 × (level − 1))` |
| 등급 효율 | 1:0.05 / 2:0.10 / 3:0.20 / 4:0.40 / 5:0.80 |
| role_factor | 승무원 직무 == 방 main_role 이면 1.5, 아니면 0.5 |
| 슬롯 | `slots = slots_by_level[level − 1]` (표보다 높은 레벨은 마지막 값), 앞에서부터 `slots`명만 계산 (초과분 무시) |
| style_bonus | §4-2 참고 (기존 planet_affinity 대체) |
| race_synergy | 같은 종족 3명 이상이면 ×1.15, 아니면 ×1.0 |
| ambience_bonus | §4-1 참고 (함선 전체 값, 모든 생산 방에 동일 적용) |

v1.0 → v1.1 변경 사항(적용 완료): `planet_affinity` 제거 → `style_bonus` 추가, `facility_multiplier` → 레벨 기반 계산, `ambience_bonus` 인자 추가, 클래스명 `ModuleProduction`으로 변경 (테스트도 함께 수정).

## 3. 함선 배치 (ShipLayout)

| 항목 | 규칙 |
|---|---|
| 격자 | 함급(`ship_class.json`)의 `grid_cols × grid_rows` 셀 |
| 방 배치 | 방은 `size.w × size.h` 셀을 차지, 격자 밖·겹침 금지 |
| 해금 | `module.unlock_chapter` ≤ 현재 챕터, 함급이 바뀌어도 기존 방 좌표 유지 (격자는 확장만 가능) |
| 장식 | 방마다 `deco_spots`개의 지정 지점, 지점당 장식 1개. 같은 `deco_id`를 여러 지점에 배치 가능 (소유 개수 확인은 인벤토리 담당, 미구현) |
| 승무원 | 한 명은 한 방(또는 원정)에만 배치, 방의 현재 레벨 슬롯 수 초과 금지 |
| 방 철거 | 장식은 해제 후 목록으로 반환(인벤토리로 복귀), 근무 승무원도 해제 |
| 세이브 | 방 `(id, col, row, level)`, 장식 `(module_instance, spot_index, deco_id)`, 근무 `(crew_id, module_instance)`. 원정 중인 승무원은 `module_instance = 0` |
| 오류 코드 | `OK=0`, `ERR_OUT_OF_GRID`, `ERR_OVERLAP`, `ERR_LOCKED`, `ERR_SHRINK`, `ERR_BAD_SPOT`, `ERR_SPOT_TAKEN`, `ERR_SLOTS_FULL`, `ERR_CREW_BUSY`, `ERR_NO_MODULE` (`ShipLayout` 상수) |

테스트: `tests/test_ship_layout.gd` (격자 경계, 겹침, 해금, 격자 확장/축소, 장식 지점, 슬롯 초과, 승무원 배타 배치, 방 철거, JSON 세이브/로드 왕복). `validate()`는 로드한 데이터의 격자 밖·겹침·장식 지점·슬롯 초과·없는 방 근무를 재검사 (해금 챕터는 재검사 안 함). `from_dict`는 없는 방에 붙은 장식은 버린다. 세이브 파일은 §5-1.

## 4. 분위기·스타일 (Ambience)

### 4-1. 분위기

```
room_ambience  = min(ROOM_CAP, ambience_base + Σ decoration.ambience_points)
ship_ambience  = Σ room_ambience (함선 전체 방)
ambience_bonus = min(AMBIENCE_BONUS_CAP, ship_ambience × AMBIENCE_PER_POINT)
```

| 상수(안) | 값 |
|---|---|
| ROOM_CAP | 20 |
| AMBIENCE_PER_POINT | 0.005 |
| AMBIENCE_BONUS_CAP | 0.5 (최대 +50%) |

### 4-2. 스타일 선호

| 종족 | 선호 스타일(안) |
|---|---|
| human | cozy |
| android | tech |
| demon | neon |
| xeno | organic |
| cyborg | ruin |
| ether | void |

```
style_bonus = min(0.15, 0.03 × (그 방 근무 승무원의 선호 스타일과 일치하는 장식 수))
```

한 장식은 그 방 근무 승무원 중 한 명이라도 선호하면 **1회만** 센다 (결정: 장식당 1회, design.md "장식 1개당 +3%"와 일치).
외계 종족의 "스타일 선호 보너스↑"(design.md §5-2)는 공식 미정 — 확인 필요.

## 5. OfflineReward (`scripts/core/offline_reward.gd`)

```
secs   = clamp(now − saved, 0, MAX_OFFLINE_SEC)   # now <= saved 이면 0 (시계 역행 무시)
reward = per_sec × secs × OFFLINE_EFFICIENCY
```

| 상수 | 값(안) |
|---|---|
| MAX_OFFLINE_SEC | 28800 (8시간) |
| OFFLINE_EFFICIENCY | 0.5 |

### 5-1. 세이브 (`scripts/core/save_game.gd`)

| 항목 | 규칙 |
|---|---|
| 파일 | `{format: "stardust_save", version, checksum, data_json}` — `checksum = sha256(data_json)` |
| data (v1) | `{saved_unix, resources: {id: {m, e}}, layout: ShipLayout.to_dict()}` — 키 정렬 + 정밀도 유지로 직렬화 |
| 체크섬 | 손상 감지용 (재계산 가능하므로 조작 방지 아님). `saved_unix`도 data 안에 있어 체크섬 대상 |
| 검증 순서 | 파싱 → 형식 → 버전(1 ≤ v ≤ `CURRENT_VERSION`) → 체크섬 → 데이터 파싱 → 레이아웃(`from_dict` + `validate`) |
| 저장 | `save.tmp` 작성 → `bak1→bak2`, `main→bak1` 회전 → `tmp→main`. rename 전 대상 파일 삭제 (OS별 덮어쓰기 차이 회피) |
| 로드 | `load_game`: main → bak1 → bak2 순서로 첫 정상 파일 사용, `source` 반환. 전부 실패 시 첫 오류, 파일 없으면 `ERR_NOT_FOUND` |
| 기본 경로 | `user://save/` (`save.json`, `save.bak1.json`, `save.bak2.json`) |
| 오류 코드 | `OK=0`, `ERR_NOT_FOUND`, `ERR_PARSE`, `ERR_FORMAT`, `ERR_VERSION`, `ERR_CHECKSUM`, `ERR_INVALID_LAYOUT`, `ERR_WRITE` |
| 자동 저장 | `Game` autoload가 30초마다·창 닫을 때 저장 (§8) |
| 미구현 | 승무원·인벤토리·미션 저장(시스템 생성 시 version 2), Steam Auto-Cloud |

## 6. 데이터 파일 (`data/`)

| 파일 | 스키마 | 교차 검증 (`tools/validate_data.py`) |
|---|---|---|
| `crew.json` | `schema/crew.schema.json` | id 중복 금지, `base_efficiency`=등급 표 값, `portrait_parts.base`=race, 특성 수 ≤ 등급 슬롯, id의 종족 표기=race |
| `ship_class.json` | `schema/ship_class.schema.json` | 챕터 중복 금지, 챕터가 오를수록 격자 면적 감소 금지 |
| `module.json` | `schema/module.schema.json` | 생산 방은 자원·직무·기본 생산 필수, 슬롯 2 이상 / 비생산 방은 자원 없음·생산 0 / 해금 챕터 함선에 들어가는 크기 |
| `decoration.json` | `schema/decoration.schema.json` | id 중복 금지 |
| `mission.json` | `schema/mission.schema.json` | id 중복 금지 |

등급별 특성 슬롯: 1등급 0, 2·3등급 1, 4등급 2, 5등급 3.

## 7. 다음 구현 대상 (카드 후보)

| 순서 | 모듈 | 담당 |
|---|---|---|
| 1 | 로컬 Godot 실행 결과 반영 (기존 코드 수정) | Claude Code (완료) |
| 2 | 모듈 생산 v1.1 개정 + 테스트 | Claude Code (완료) |
| 3 | ShipLayout (격자·배치 규칙) + 테스트 | Claude Code (완료) |
| 4 | Ambience (분위기·스타일) + 테스트 | Claude Code (완료) |
| 5 | 세이브/로드 (배치 포함) | Claude Code (완료) |
| 6 | 장식 데이터 20개 작성 (TASK-002) | **로컬 Llama** |
| 7 | 악마형 승무원 10명 작성 (TASK-001) | **로컬 Llama** |
| 8 | GameState + 틱 루프 + 자동 저장 (§8) | Claude Code (완료) |
| 9 | 메인 화면 (격자·자원 표시·건설/레벨업, §9) | Claude Code (완료) |
| 10 | 반복 UI 바인딩 (메인 화면 이후) | **로컬 Llama** |

## 8. 게임 상태 (`GameState`, `Game` autoload)

| 항목 | 규칙 |
|---|---|
| 상태 | 자원 `{id: BigNum}` + `ShipLayout` + 데이터 정의(방·승무원·장식). 파일은 읽지 않음 (호출 측이 전달) |
| `per_sec()` | 생산 방(`category = production`)마다 §2-2 공식. `style_bonus`는 그 방 근무 승무원 종족과 장식 스타일로, `ambience_bonus`는 함선 전체 방의 분위기로 계산 (§4). 같은 자원은 합산. 없는 승무원·장식 id는 무시, 승무원 레벨은 아직 저장하지 않아 1 |
| `tick(dt)` | `자원 += per_sec × dt` |
| 건설 | `build_module(id, col, row)`: 배치 오류(ShipLayout 코드)를 먼저 확인하고 비용은 받지 않음 → `build_cost` 부족 시 `ERR_COST` → 차감 후 배치 |
| 레벨업 | 비용 = `build_cost × 1.10^현재 레벨` (**확인 필요**: 설계서 범위 1.07~1.15). 레벨 상한 없음 (슬롯은 표의 마지막 값) |
| 오프라인 | `apply_offline(saved, now)`: 자원별 `OfflineReward.calc` 적용 |
| 새 게임 | 1챕터 함급(`class_scavenger` 4×2) 빈 격자, 고철 50 (**확인 필요**) |
| 세이브 | `to_save()` / `from_save()` → `SaveGame` 형식 그대로 (version 1) |
| 오류 코드 | `OK=0`, `ERR_COST=100` (배치 관련은 ShipLayout 코드 사용) |

`Game` autoload (`scripts/game/game.gd`):

| 항목 | 규칙 |
|---|---|
| 시작 | `data/*.json` 읽기 → `SaveGame.load_game` → 성공하면 오프라인 보상 적용, 파일이 없으면 새 게임 |
| 세이브 손상 | 파일은 있지만 모두 읽지 못하면 새 게임으로 시작하고 **저장을 끔** (백업 회전으로 기존 파일이 지워지는 것을 막음). `load_error`에 오류 코드, `_ready`에서 오류 로그 |
| 루프 | `_process` → `advance(delta, now)`: `tick` + 30초마다 저장. 창 닫기 요청 시 저장 |

테스트: `tests/test_game_state.gd`, `tests/test_game.gd` (시작·오프라인·자동 저장 타이머·손상 세이브, 프레임 없이 실행).

## 9. 메인 화면 (프로토타입, 카드 9)

범위: 카드 9의 **격자 표시·자원 표시·건설·레벨업**만. 승무원 배치·꾸미기 모드·원정·소환 탭은 이후 카드.

| 항목 | 규칙 |
|---|---|
| 구성 | `scenes/main.tscn` (`run/main_scene`) + `scripts/ui/main_screen.gd`. 화면 계산은 `scripts/core/main_screen_model.gd`(`MainScreenModel`, static, 테스트 대상)에 두고 UI는 표시·입력만 |
| 배치 (480×270) | [art_design.md](art_design.md) §2-2 구역: 자원 바 `(0,0,480,16)` / 함선 뷰 `(0,16,304,222)` / 선택 패널 `(304,16,176,222)` + 탭 3개(방만 동작, 장식·승무원은 비활성 틀) / 대사 줄 `(0,238,304,16)` = 상태 메시지 / 하단 메뉴 `(0,254,480,16)` 버튼 5개(비활성 틀) |
| 격자 | 셀 **32×32 고정**, 함선 뷰 가운데 정렬. 방 타일 = 바탕(인덱스 3) + 외곽선 1px(6, 선택 시 15) + 천장 띠 3px(카테고리 색 9/10/11) + 바닥 4px(4). 방 이름·레벨은 타일에 쓰지 않고 툴팁·선택 패널에 표시 |
| 색 | `scripts/ui/palette.gd`(`Palette`)의 16색 세트 (art_design.md §2-5). 지금은 `warm_ruin` 고정, 챕터별 스왑은 셰이더 카드에서 |
| 화면 기준 | `stretch/scale_mode = integer`, 최소 창 크기 480×270 (`_ready`에서 설정) |
| 자원 바 | `MainScreenModel.resource_rows(state)`: 보유량 > 0 이거나 초당 생산 > 0 인 자원 + 고철은 항상. 순서는 `RESOURCE_ORDER`(scrap, ore, fuel) 후 나머지 id 사전순. 표시 `보유량 (+초당/s)`, 수치는 `BigNum.format()` |
| 분위기 | `GameState.ambience_bonus()` (§4-1, per_sec과 같은 값)를 정수 %로 표시 |
| 격자 | `rooms(state)`: 방마다 `{instance_id, module_id, name_key, col, row, w, h, level}` (instance_id 순). 빈 셀은 버튼, `cell_owner(state, col, row)`로 클릭한 셀의 방을 찾음 (없으면 0) |
| 빈 셀 선택 | `build_options(state, col, row)`: 모든 방 정의를 `(unlock_chapter, id)` 순으로, 오류 코드는 배치 오류(ShipLayout) → 비용 부족(`GameState.ERR_COST`) → `OK` 순. 오류가 있으면 버튼 비활성 |
| 방 선택 | `room_panel(state, instance_id)`: `{module_id, name_key, level, slots, level_up_cost, error}`. `slots`는 현재 레벨의 근무 슬롯 수(표의 마지막 값 유지), `error`는 `OK` 또는 `ERR_COST` |
| 상태 메시지 | 건설·레벨업 결과 코드를 `error_key(code)`로 텍스트 키(`ui.err.*`)로 바꿔 표시 |
| 텍스트 | 화면 문구는 모두 키(`ui.*`, `res.*`, `module.*`)를 `tr()`로 표시. 번역은 `locale/strings.csv`(`keys,ko,en`), 기본 로캘 `ko`(`Game._ready`). 폰트는 갈무리(Galmuri9 본문 10px, Galmuri11 제목 12px, 안티앨리어싱 끔), `assets/fonts/`에 OFL.txt 동봉 |
| 번역 검사 | `tools/validate_data.py`: CSV 머리줄·키 중복·빈 `ko` 검사. 필수 키 = `module.json`의 `name_key` + 방 자원 `res.<id>` + `scripts/`의 `"ui.*"` 문자열. 다른 데이터의 `name_key`(승무원·장식·함급)는 아직 안내만 (번역 카드에서 채움) |
| 그림 | 에셋 전 단계라 방 타일은 위 규격의 색 블록 (**임시**, 스프라이트로 교체 예정) |
| 갱신 | 0.25초마다 자원 바·패널 갱신. 게임 진행(틱·저장)은 `Game` autoload 담당 그대로 |

테스트: `tests/test_main_screen_model.gd` (자원 행 순서·표시 조건, 격자 방·셀 소유, 건설 목록 오류 우선순위, 방 패널 비용·슬롯, 오류 키), `tests/test_game_state.gd` (`ambience_bonus`), `tests/test_main_screen.gd` (상태 주입 흐름 + 구역·셀 32·가운데 정렬·탭·하단 틀·폰트), `tests/test_palette.gd` (3세트 16색 값), `tests/test_locale.gd` (ko 번역 로드).
