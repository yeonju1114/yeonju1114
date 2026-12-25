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
| SaveGame | `scripts/core/save_game.gd` | 구현됨 (**version 2**: 승무원·인벤토리·미션 포함, version 1 변환. Godot 4.7.2 테스트 통과) |
| CrewRoster | `scripts/core/crew_roster.gd` | 구현됨 (보유 승무원·레벨·경험치 저장용 상태. Godot 4.7.2 테스트 통과) |
| Inventory | `scripts/core/inventory.gd` | 구현됨 (장식 보유 수량·재화 저장용 상태. Godot 4.7.2 테스트 통과) |
| MissionLog | `scripts/core/mission_log.gd` | 구현됨 (미션 큐·진행 중 원정·클리어 기록·스토리 플래그 저장용 상태. 판정·보상은 미구현. Godot 4.7.2 테스트 통과) |
| GameState | `scripts/core/game_state.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| Game (autoload) | `scripts/game/game.gd` | 구현됨 (시작·저장 로직 테스트 통과, 헤드리스 실행 확인. 실제 플레이 중 30초 자동 저장·종료 시 저장은 미검증) |
| MainScreenModel | `scripts/core/main_screen_model.gd` | 구현됨 (Godot 4.7.2 테스트 통과) |
| 메인 화면 | `scenes/main.tscn`, `scripts/ui/main_screen.gd` | 구현됨 (**베타: 탭 5개**, 흐름 테스트 + 내보낸 빌드 실제 클릭 확인) |
| Summon | `scripts/core/summon.gd` | 구현됨 (§11, 베타 기본값) |
| MissionRules | `scripts/core/mission_rules.gd` | 구현됨 (§12, 베타 기본값) |
| BattleView | `scripts/ui/battle_view.gd` | 구현됨 (판정 결과를 보여 주는 연출만, 건너뛰기·배속) |
| HintModel | `scripts/core/hint_model.gd` | 구현됨 (모치 안내 문구 키 선택) |
| ShipLayout 선체 | `scripts/core/ship_layout.gd` | 구현됨 (**v2.1**: 선체 칸 `set_hull_rect`·`can_build_hull`·`build_hull`, 방은 선체 위만(`ERR_NO_HULL`), 저장 `hull`. 테스트 통과) |
| GameState 건축 | `scripts/core/game_state.gd` | 구현됨 (`hull_cost`·`build_hull`·`fit_frame`, design.md §3-5) |
| ShipArt / ShipView / RoomView | `scripts/ui/ship_art.gd`, `ship_view.gd`, `room_view.gd` | 구현됨 (art_design.md §6-3. 그리기는 화면·시안으로 눈 확인) |
| CrewArt / CrewSprite | `scripts/ui/crew_art.gd`, `scripts/ui/crew_sprite.gd` | 구현됨 (**아트 방향 v2.2 시안**: 자연스러운 체형·걷기 동작, art_design.md §7. 그리기는 시안 이미지로 눈 확인, 데이터·걷기는 테스트) |
| VoyageRules | `scripts/core/voyage_rules.gd` | 구현됨 (**v2.2**: 중립·상인·해적 항해 판정, design.md §3-6. 테스트 통과) |
| 함선 등급·조선소 | `data/ship_class.json`, `GameState.buy_ship`·`shipyard_rows` | 구현됨 (**v2.2**: 등급 1~8, 크레딧 구매, design.md §3-5. 테스트 통과) |
| OutfitRules / ShipOutfit | `scripts/core/outfit_rules.gd`, `ship_outfit.gd` | 구현됨 (**v2.3**: 재료·장비·외부 부품·도색, 지원 시설 효과, 저장 `outfit`. design.md §3-7. 테스트 통과) |
| 창고·외형 화면 | `scripts/ui/main_screen.gd` (`storage`·`exterior` 페이지) | 구현됨 (제작·장착·도색·부품 버튼, 흐름 테스트) |
| 함선 카메라 | `scripts/ui/main_screen.gd` (`zoom_camera`·`pan_camera`·`reset_camera`) | 구현됨 (휠 확대, 오른쪽 드래그 이동, 가운데 클릭 맞춤. 테스트 통과) |

1차 베타 범위·기본값·실행 방법은 [BETA.md](BETA.md).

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
| 장식 | 방마다 `deco_spots`개의 지정 지점, 지점당 장식 1개. 같은 `deco_id`를 여러 지점에 배치 가능 (소유 개수 확인은 `Inventory` 담당: 세이브 저장·로드 시 배치 수 ≤ 보유 수 검사. 배치 함수 자체는 검사하지 않음) |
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
| data (v2, 현재) | v1 + `crew_roster: CrewRoster.to_dict()`, `inventory: Inventory.to_dict()`, `missions: MissionLog.to_dict()` (§10). 저장은 항상 v2 |
| v1 변환 | 로드 시 v1이면 `complete_state`: 레이아웃에 배치된 승무원(방·원정)을 레벨 1·경험치 0으로 보유, 배치된 장식을 배치 수만큼 보유, 미션 없음. 다시 저장하면 v2로 기록 |
| 누락·손상 (v2) | 6개 키(`saved_unix, resources, layout, crew_roster, inventory, missions`) 중 하나라도 없거나 `saved_unix`가 0 이상 정수가 아니면 `ERR_MISSING_FIELD`. 항목 형식 오류는 구역별 코드(아래). 기본값으로 메우지 않고 백업 파일로 넘어감 |
| 교차 검사 | 배치된 승무원은 모두 보유(`ERR_INVALID_CREW`), 장식 배치 수 ≤ 보유 수(`ERR_INVALID_INVENTORY`), 원정 중 승무원은 보유 + 레이아웃에서 원정(0) 배치 + 미션 하나에만(`ERR_INVALID_MISSIONS`). 원정(0) 배치인데 미션이 없는 승무원은 허용 (v1 세이브 호환) |
| 체크섬 | 손상 감지용 (재계산 가능하므로 조작 방지 아님). `saved_unix`도 data 안에 있어 체크섬 대상 |
| 검증 순서 | 파싱 → 형식 → 버전(1 ≤ v ≤ `CURRENT_VERSION`=2) → 체크섬 → 데이터 파싱 → (v2) 필수 키 → 자원 형식 → 레이아웃 `from_dict` → (v2) 승무원·인벤토리·미션 형식 → `validate_state`(레이아웃 `validate` + 교차 검사) |
| 저장 | `validate_state` 실패 시 파일을 건드리지 않고 그 오류 코드 반환 → `save.tmp` 작성 → `bak1→bak2`, `main→bak1` 회전 → `tmp→main`. rename 전 대상 파일 삭제 (OS별 덮어쓰기 차이 회피) |
| 로드 | `load_game`: main → bak1 → bak2 순서로 첫 정상 파일 사용, `source` 반환. 전부 실패 시 첫 오류, 파일 없으면 `ERR_NOT_FOUND` |
| 기본 경로 | `user://save/` (`save.json`, `save.bak1.json`, `save.bak2.json`) |
| 오류 코드 | `OK=0`, `ERR_NOT_FOUND`, `ERR_PARSE`, `ERR_FORMAT`, `ERR_VERSION`, `ERR_CHECKSUM`, `ERR_INVALID_LAYOUT`, `ERR_WRITE`, `ERR_INVALID_RESOURCES=8`, `ERR_INVALID_CREW=9`, `ERR_INVALID_INVENTORY=10`, `ERR_INVALID_MISSIONS=11`, `ERR_MISSING_FIELD=12` |
| 자동 저장 | `Game` autoload가 30초마다·창 닫을 때 저장 (§8) |
| 미구현 | Steam Auto-Cloud. 레이아웃 내부 항목의 형식 검사(손상된 방·근무 항목은 아직 런타임 오류 가능) |

## 6. 데이터 파일 (`data/`)

| 파일 | 스키마 | 교차 검증 (`tools/validate_data.py`) |
|---|---|---|
| `crew.json` | `schema/crew.schema.json` | id 중복 금지, `base_efficiency`=등급 표 값, `portrait_parts.base`=race, 특성 수 ≤ 등급 슬롯, id의 종족 표기=race |
| `item.json` | `schema/item.schema.json` | 장비는 slot·craft 필수, power 또는 work > 0, 제작 재료는 material 항목만 |
| `ship_part.json` | `schema/ship_part.schema.json` | 비용 재료는 item.json material 항목만 |
| `ship_class.json` | `schema/ship_class.schema.json` | 등급 중복 금지, 막은 1부터 빈틈없이, 등급이 오를수록 막·골조 감소 금지, `start_hull`은 골조 안, 1등급 외에는 `buy_price` 필수 |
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
| 11 | 세이브 version 2 (승무원·인벤토리·미션, §10) | Claude Code (완료) |
| 12 | 1차 베타: 소환·원정·장식 상점·함급 업그레이드·세이브 v3·한글 화면 (§11~13) | Claude Code (완료) |

## 8. 게임 상태 (`GameState`, `Game` autoload)

| 항목 | 규칙 |
|---|---|
| 상태 | 자원 `{id: BigNum}` + `ShipLayout` + 데이터 정의(방·승무원·장식). 파일은 읽지 않음 (호출 측이 전달) |
| `per_sec()` | 생산 방(`category = production`)마다 §2-2 공식. `style_bonus`는 그 방 근무 승무원 종족과 장식 스타일로, `ambience_bonus`는 함선 전체 방의 분위기로 계산 (§4). 같은 자원은 합산. 없는 승무원·장식 id는 무시, 승무원 레벨은 `crew_roster`의 값(보유하지 않은 승무원은 1) |
| `tick(dt)` | `자원 += per_sec × dt` |
| 건설 | `build_module(id, col, row)`: 배치 오류(ShipLayout 코드)를 먼저 확인하고 비용은 받지 않음 → `build_cost` 부족 시 `ERR_COST` → 차감 후 배치 |
| 레벨업 | 비용 = `build_cost × 1.10^현재 레벨` (**확인 필요**: 설계서 범위 1.07~1.15). 레벨 상한 없음 (슬롯은 표의 마지막 값) |
| 오프라인 | `apply_offline(saved, now)`: 자원별 `OfflineReward.calc` 적용 |
| 새 게임 | 1챕터 함급(`class_scavenger` 4×2) 빈 격자, 고철 50. `apply_start_pack()`으로 시작 승무원·장식·항로코인 지급 (베타 기본값, BETA.md) |
| 세이브 | `to_save()` / `from_save()` → `SaveGame` 형식 그대로 (version 2: `crew_roster`, `inventory`, `missions` 포함). `from_save`는 세 항목이 없으면 v1 변환 규칙으로 채움 |
| 오류 코드 | `OK=0`, `ERR_COST=100` (배치 관련은 ShipLayout 코드 사용) |

`Game` autoload (`scripts/game/game.gd`):

| 항목 | 규칙 |
|---|---|
| 시작 | `data/*.json` 읽기 → `SaveGame.load_game` → 성공하면 오프라인 보상 적용, 파일이 없으면 새 게임 |
| 세이브 손상 | 파일은 있지만 모두 읽지 못하면 새 게임으로 시작하고 **저장을 끔** (백업 회전으로 기존 파일이 지워지는 것을 막음). `load_error`에 오류 코드, `_ready`에서 오류 로그 |
| 루프 | `_process` → `advance(delta, now)`: `tick` + 30초마다 저장. 창 닫기 요청 시 저장 |

테스트: `tests/test_game_state.gd`, `tests/test_game.gd` (시작·오프라인·자동 저장 타이머·손상 세이브, 프레임 없이 실행).

## 9. 메인 화면 (카드 9 + 1차 베타)

범위: 격자·자원·건설·레벨업(카드 9) + 베타의 장식·승무원 탭, 원정·소환·상점 페이지, 전투 연출, 팝업.

| 항목 | 규칙 |
|---|---|
| 구성 | `scenes/main.tscn` (`run/main_scene`) + `scripts/ui/main_screen.gd`. 화면 계산은 `scripts/core/main_screen_model.gd`(`MainScreenModel`, static, 테스트 대상)에 두고 UI는 표시·입력만 |
| 배치 (1280×720, art_design.md §6-2) | 자원 바 `(0,0,1280,32)` / 함선 뷰 `(0,32,928,624)` / 선택 패널 `(928,32,352,624)` + 탭 3개(방·장식·승무원, 베타에서 모두 동작) / 대사 줄 `(0,656,928,32)` = 상태 메시지 / 코인 줄 `(928,656,352,32)` / 하단 메뉴 `(0,688,1280,32)` 버튼 5개: 원정 지도·소환은 페이지 `(0,32,1280,624)`를 열고 외관·스토리·워프는 틀만. 장식 상점 페이지는 장식 탭에서 연다 |
| 방 타일 표시 (베타) | 바닥 위에 근무 승무원 3×6(종족 색), 장식 지점 x = `(i+1) × 방 너비 / (지점 수+1)`에 장식 4×4(스타일 색), 빈 지점은 2×2 점 (art_design.md §2-4 임시 표현) |
| 격자 | 셀 **64×64 고정**, `grid_zoom()` = 맞춤 배율 × 카메라 배율(0.3~2.25)로 확대해 함선 뷰 가운데 정렬(오른쪽 드래그로 이동). 배경·선체·빈 골조는 `ShipView`, 방 내부·장식은 `RoomView`가 그리고(`ShipArt`, art_design.md §6-3), 칸·방 버튼은 투명(선택 시 테두리 15, 올리면 밝게). 근무 승무원은 바닥 위에 `CrewSprite` 캐릭터로 서서 좌우로 걷는다. 빈 골조 칸을 누르면 패널에 **선체 증축** 버튼(meta `hull_build`, 비용 = 현재 함급 `hull_cost`) |
| 색 | `scripts/ui/palette.gd`(`Palette`)의 16색 세트 (art_design.md §2-5). 지금은 `warm_ruin` 고정, 챕터별 스왑은 셰이더 카드에서 |
| 화면 기준 | 1280×720, `stretch/mode = canvas_items`, `aspect = keep`, 최소 창 크기 640×360 (`_ready`에서 설정), F11 전체 화면 |
| 자원 바 | `MainScreenModel.resource_rows(state)`: 보유량 > 0 이거나 초당 생산 > 0 인 자원 + 고철은 항상. 순서는 `RESOURCE_ORDER`(scrap, ore, fuel) 후 나머지 id 사전순. 표시 `보유량 (+초당/s)`, 수치는 `BigNum.format()` |
| 분위기 | `GameState.ambience_bonus()` (§4-1, per_sec과 같은 값)를 정수 %로 표시 |
| 격자 | `rooms(state)`: 방마다 `{instance_id, module_id, name_key, col, row, w, h, level}` (instance_id 순). 빈 셀은 버튼, `cell_owner(state, col, row)`로 클릭한 셀의 방을 찾음 (없으면 0) |
| 빈 셀 선택 | `build_options(state, col, row)`: 모든 방 정의를 `(unlock_chapter, id)` 순으로, 오류 코드는 배치 오류(ShipLayout) → 비용 부족(`GameState.ERR_COST`) → `OK` 순. 오류가 있으면 버튼 비활성 |
| 방 선택 | `room_panel(state, instance_id)`: `{module_id, name_key, level, slots, level_up_cost, error}`. `slots`는 현재 레벨의 근무 슬롯 수(표의 마지막 값 유지), `error`는 `OK` 또는 `ERR_COST` |
| 상태 메시지 | 건설·레벨업 결과 코드를 `error_key(code)`로 텍스트 키(`ui.err.*`)로 바꿔 표시 |
| 텍스트 | 화면 문구는 모두 키(`ui.*`, `res.*`, `module.*`)를 `tr()`로 표시. 번역은 `locale/strings.csv`(`keys,ko,en`), 기본 로캘 `ko`(`Game._ready`). 폰트는 갈무리(Galmuri9 본문 20px, Galmuri11 제목 24px, 안티앨리어싱 끔), `assets/fonts/`에 OFL.txt 동봉 |
| 번역 검사 | `tools/validate_data.py`: CSV 머리줄·키 중복·빈 `ko` 검사. 필수 키 = `module.json`의 `name_key` + 방 자원 `res.<id>` + `scripts/`의 `"ui.*"` 문자열. 베타부터 모든 데이터(승무원·장식·함급·원정 포함)의 `name_key`가 필수. `en` 열은 베타 문구가 비어 있음(이후 번역 카드) |
| 그림 | 에셋 전 단계라 방 타일은 위 규격의 색 블록 (**임시**, 스프라이트로 교체 예정) |
| 갱신 | 0.25초마다 자원 바·패널 갱신. 게임 진행(틱·저장)은 `Game` autoload 담당 그대로 |

테스트: `tests/test_main_screen_model.gd` (자원 행 순서·표시 조건, 격자 방·셀 소유, 건설 목록 오류 우선순위, 방 패널 비용·슬롯, 오류 키), `tests/test_game_state.gd` (`ambience_bonus`), `tests/test_main_screen.gd` (상태 주입 흐름 + 구역·셀 32·가운데 정렬·탭·하단 메뉴·폰트, 실제 데이터로 승무원·장식·상점·소환·원정·함급 흐름), `tests/test_palette.gd` (3세트 16색 값), `tests/test_locale.gd` (ko 번역 로드).

## 10. 세이브 version 2 상태 (승무원·인벤토리·미션)

세 클래스 모두 **저장용 최소 상태**다. 획득(소환·보상)·경험치 곡선·미션 판정 같은 규칙은 담지 않는다. 데이터 정의(`data/*.json`)는 받지 않으며, 없는 id도 그대로 저장한다 (생산 계산에서 무시).

### 10-1. CrewRoster (`scripts/core/crew_roster.gd`)

| 항목 | 규칙 |
|---|---|
| 상태 | `crew_id → {level, exp}` |
| 레벨 | 시작 1, 상한 50 (design.md §4-1). `set_progress`는 범위로 자름 |
| 경험치 | 현재 레벨 안의 진행도. `add_exp`: 필요량 `exp_to_next(L) = 20 × L`을 채울 때마다 레벨업 (베타 기본값, Lv50에서 exp 0) |
| 중복 | `add`는 이미 보유하면 거부. 소환의 중복은 `Summon`이 각성조각으로 바꿈 (§11) |
| 세이브 | `{crew: [{crew_id, level, exp}]}` (id 정렬). 빈 id·중복 id·레벨 범위 밖·정수 아님 → `ERR_INVALID_CREW` |

### 10-2. Inventory (`scripts/core/inventory.gd`)

| 항목 | 규칙 |
|---|---|
| 장식 | `deco_id → 보유 수`. 배치된 장식도 보유에 포함, `available = 보유 − 배치` (방 철거 시 인벤토리 복귀와 일치) |
| 재화 | `currency_id → 정수` (항로 코인 `route_coin`, 신호 코인 `signal_coin` 등, mission.json 보상과 같은 id). 생산 자원(고철·광석…)은 기존대로 `GameState.resources`(BigNum) |
| 각성 조각 | 베타 기본값: 공용 재화 `awakening_shard` (사용처는 이후) |
| 세이브 | `{decorations: {id: 수}, currencies: {id: 수}}`. 0인 재화는 지움. 수가 1 이상 정수가 아니면 `ERR_INVALID_INVENTORY` |

### 10-3. MissionLog (`scripts/core/mission_log.gd`)

| 항목 | 규칙 |
|---|---|
| 큐 | 받을 수 있는 미션 id 목록 (오래된 순) |
| 진행 중 | `{mission_id, crew: [ids], start_unix, end_unix, outcome}`. `end_unix`를 저장하므로 로드에 mission.json이 필요 없음. `outcome`은 `""`(미판정), `great`, `success`, `fail` (design.md §4-2 판정 먼저 확정) |
| 기록 | 클리어 횟수 `mission_id → 수`, 스토리 플래그 목록(정렬) — 프레스티지 유지 대상(design.md §4-2) |
| 배타 규칙 | 원정 승무원은 레이아웃에서 원정(0)에 배치돼 있어야 함. `start`는 큐·레이아웃을 바꾸지 않음 (호출 측 담당) |
| 규칙 | 큐 최대 3개·편성 1~4명·판정·보상은 `GameState`(§12)가 적용. MissionLog는 저장 형식만 담당 |
| 세이브 | `{queue, active, cleared, story_flags}`. 구역 누락·형식 오류 → `ERR_INVALID_MISSIONS` |

테스트: `tests/test_crew_roster.gd`, `tests/test_inventory.gd`, `tests/test_mission_log.gd`, `tests/test_save_game.gd` (v2 왕복, v1 변환·디스크 로드, 필수 키 누락, 구역별 손상, 교차 검사, 잘못된 상태 저장 거부), `tests/test_game_state.gd` (승무원 레벨이 생산에 반영, v2 왕복, v1 상태 보완).


## 11. 소환 (`Summon`, `GameState.summon`)

| 항목 | 규칙 (베타 기본값, [BETA.md](BETA.md)) |
|---|---|
| 비용 | 일반 `route_coin` 10, 고급 `signal_coin` 5 (Inventory 재화) |
| 등급 | `roll_grade(RATES[kind], randf)` → 고급만 천장 `apply_pity` (영웅 10회, 전설 50회) → `progress`에 카운터 저장 |
| 승무원 선택 | `pick_crew`: 그 등급 승무원 중 id 정렬 후 균등. 없으면 낮은 등급, 그다음 높은 등급 |
| 중복 | 각성조각 `awakening_shard` 등급별 1/2/5/10/25 |
| 오류 | 코인 부족 `ERR_COST`, 승무원 데이터 없음 `ERR_NO_DATA` |

## 12. 원정 (`MissionRules`, `GameState` 원정 함수)

| 단계 | 규칙 |
|---|---|
| 도착 | `refresh_missions(now, rng)`: `progress.next_mission_unix`부터 120초마다 1개, 큐 최대 3 (오프라인 시간 포함, 가득 차면 타이머 재시작). 첫 원정은 가장 쉬운 것, 이후 해금 막(`chapter ≤ 현재`) 중 현재 막 3배 가중, 큐 중복 회피 |
| 미리보기 | `mission_preview`: 전투력 합, 성공 확률 `clamp(0.25 + 0.5 × 전투력/난이도, 0.05, 0.95)` |
| 출발 | `dispatch`: 편성 1~4명·보유·중복·원정 중 검사 → **결과를 즉시 판정**(대성공 = 확률의 1/4) → 방에서 빼고 원정(0) 배치 → 큐에서 제거 |
| 귀환 | `ready_missions(now)` → `claim_mission`: 보상(결과 배수), 재화는 Inventory, 스토리 플래그(실패 제외), 클리어 기록, 경험치, 승무원 대기 상태로 복귀 |
| 연출 | `use_battle_view`가 true면 `BattleView`가 결과에 맞춰 HP 막대를 움직임 (판정에 영향 없음) |
| 데이터 | `mission.json`에 `name_key`, `chapter` 필수 추가 (스키마 갱신) |

## 13. 장식 상점·함급·저장 v3

| 항목 | 규칙 |
|---|---|
| 장식 구입 | `buy_decoration`: `source = shop`만, 고철 등급별 가격. 아니면 `ERR_NOT_FOR_SALE` |
| 장식 배치 | `place_decoration`: 남은 수량(`available`) > 0 확인 → 같은 지점의 기존 장식은 인벤토리로 → 배치. **보유 수 확인은 여기서 적용** (§3 확인 필요 해소) |
| 함급 | `ship_upgrade_info`/`upgrade_ship`: `ch{N}_clear` 플래그 + `SHIP_UPGRADE_COST[N]` → 다음 막 함선 격자로 확장. 베타 상한 2막(`ERR_MAX_CHAPTER`) |
| 방 생산 표시 | `room_rate(instance)` (per_sec과 같은 계산) |
| 저장 v3 | data에 `progress` 추가: `{summon_since_hero, summon_since_legend, summons, next_mission_unix}` (0 이상 정수). v1·v2는 기본값으로 채움, 형식 오류 `ERR_INVALID_PROGRESS=13` |
| 새 게임 | `Game.start`가 `apply_start_pack()` + 첫 원정 도착. 불러오기 시 오프라인 보상·원정 도착 후 `offline_summary` (60초 이상이면 팝업) |
