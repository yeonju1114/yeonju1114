# 모듈 명세 (초기 안 — 수치는 프로토타입에서 튜닝)

기준 설계서: [design.md](design.md). 모든 수치는 **확인 필요(초기 안)** 이다.

## 1. BigNum (`scripts/core/bignum.gd`)

| 항목 | 내용 |
|---|---|
| 표현 | `value = mantissa × 10^exponent`, 정규화: `1 ≤ |mantissa| < 10` (0은 mantissa=0, exponent=0) |
| 생성 | `from_float(v)`, `from_parts(m, e)` |
| 연산 | `add`, `mul`, `mul_float`, `compare`(-1/0/1), `gte`, `to_float`, `copy` |
| 덧셈 컷오프 | 지수 차이가 15 초과면 큰 쪽을 그대로 반환 |
| 포맷 | 지수 6 미만: 정수 문자열, 이상: `"%.2fe%d"` (예: `1.50e9`) |
| 제한 | 음수 비교는 미지원 (자원은 0 이상 가정) |

## 2. ColonyProduction (`scripts/core/colony_production.gd`)

```
multiplier = facility_multiplier
           × (1 + Σ crew_bonus)
           × planet_affinity
           × race_synergy
per_sec    = base_per_sec × multiplier
```

| 항목 | 규칙 |
|---|---|
| crew_bonus | `GRADE_EFFICIENCY[grade] × role_factor × (1 + 0.02 × (level − 1))` |
| 등급 효율 | 1:0.05 / 2:0.10 / 3:0.20 / 4:0.40 / 5:0.80 |
| role_factor | 승무원 직무 == 식민지 main_role 이면 1.5, 아니면 0.5 |
| 슬롯 | 앞에서부터 `slots`명만 계산 (초과분 무시) |
| planet_affinity | 배치된 승무원의 `race_affinity[race]`(없으면 1.0) 평균, 승무원 없으면 1.0 |
| race_synergy | 같은 종족 3명 이상이면 ×1.15, 아니면 ×1.0 |
| 입력 dict | colony: `main_role, slots, race_affinity, facility_multiplier` / crew: `grade, race, role, level` |

## 3. OfflineReward (`scripts/core/offline_reward.gd`)

```
secs   = clamp(now − saved, 0, MAX_OFFLINE_SEC)   # now <= saved 이면 0 (시계 역행 무시)
reward = per_sec × secs × OFFLINE_EFFICIENCY
```

| 상수 | 값(안) |
|---|---|
| MAX_OFFLINE_SEC | 28800 (8시간) |
| OFFLINE_EFFICIENCY | 0.5 |

## 4. 데이터 파일 (`data/`)

| 파일 | 스키마 | 교차 검증 (`tools/validate_data.py`) |
|---|---|---|
| `crew.json` | `schema/crew.schema.json` | id 중복 금지, `base_efficiency`=등급 표 값, `portrait_parts.base`=race, 특성 수 ≤ 등급 슬롯, id의 종족 표기=race |
| `colony.json` | `schema/colony.schema.json` | id 중복 금지 |
| `mission.json` | `schema/mission.schema.json` | id 중복 금지 |

등급별 특성 슬롯: 1등급 0, 2·3등급 1, 4등급 2, 5등급 3.

## 5. 다음 구현 대상 (카드 후보)

| 순서 | 모듈 | 담당 |
|---|---|---|
| 1 | 세이브/로드 (JSON + 버전 + 체크섬) | Claude Code |
| 2 | 미션 판정(a): 성공률·결과 확정 | Claude Code |
| 3 | 소환(천장 포함) | Claude Code |
| 4 | 승무원·미션 데이터 대량 작성 | **로컬 Llama** |
| 5 | 반복 UI 바인딩 | **로컬 Llama** |
