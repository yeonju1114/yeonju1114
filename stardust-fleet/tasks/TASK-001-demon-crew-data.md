# TASK-001 악마형 승무원 데이터 10명 추가 (로컬 Llama용)

- Target: `data/crew.json`
- Array key: `crew`
- Schema: `data/schema/crew.schema.json`
- Check: `tasks/checks/TASK-001.py`
- Goal: `data/crew.json` 의 `crew` 배열에 race=demon 승무원 10명 추가
- Reference: 기존 `crew_demon_001` 항목 형식. id는 `crew_demon_002` ~ `crew_demon_011`, name_key는 `crew.demon.002` ~ `crew.demon.011`
- Constraints:
  - 등급 분포: 1등급 4명, 2등급 3명, 3등급 2명, 4등급 1명
  - `base_efficiency`는 등급 표 값 (1:0.05 / 2:0.10 / 3:0.20 / 4:0.40)
  - 직무는 combat 중심 (6명), 나머지 4명은 mining/explore/repair 중 분산
  - `traits` 개수는 등급 슬롯 이내 (1등급 0, 2·3등급 1, 4등급 2), 형식 `^[a-z_]+$`
  - `portrait_parts.base` = "demon", head/eye/deco는 0~3 정수
  - 기존 항목 수정 금지, JSON 문법 유지
- Done when: `bash tools/check.sh` 의 "DATA CHECK OK"
- Do not touch: `data/schema/`, `scripts/`, `tests/`
- Unsure -> write "NEEDS CONFIRMATION", do not guess
