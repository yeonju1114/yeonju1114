# TASK-002 장식물 데이터 14개 추가 (로컬 Llama용)

- Target: `data/decoration.json`
- Array key: `decorations`
- Schema: `data/schema/decoration.schema.json`
- Check: `tasks/checks/TASK-002.py`
- Goal: `data/decoration.json` 의 `decorations` 배열에 장식 14개 추가 (기존 6개 + 14 = 20개)
- Reference: 기존 `deco_plant_01` 등 항목 형식. 새 id는 `deco_<category>_<번호 2자리>` 이며 기존 id와 중복 금지, `name_key`는 `deco.<category>.<번호>` 형식
- Constraints:
  - 스타일 6종(ruin, neon, cozy, tech, organic, void)을 모두 포함하고 스타일별 최소 2개 (기존 항목 포함해서 계산)
  - 카테고리 5종(furniture, plant, light, art, banner)을 모두 포함
  - `grade`와 `ambience_points`는 비례: 1등급 1~2점, 2등급 3~4점, 3등급 5~6점, 4등급 7~8점, 5등급 9~10점
  - 5등급(void 계열 포함)은 최대 1개만 추가, `source`는 shop 6개 이상
  - `size`는 w, h 모두 1~2
  - 기존 항목 수정 금지, JSON 문법 유지
- Done when: `bash tools/check.sh` 의 "DATA CHECK OK"
- Do not touch: `data/schema/`, `scripts/`, `tests/`, 다른 data 파일
- Unsure -> write "NEEDS CONFIRMATION", do not guess
