# TASK-XXX 제목

- Goal: (한 파일, 한 목적)
- Reference: (따라야 할 기존 파일·항목)
- Constraints: Godot 4 문법만, 영문 ASCII 식별자, docs/CODING_RULES.md 준수
- Done when: `bash tools/check.sh` 통과 (+ 추가 테스트 이름)
- Do not touch: (수정 금지 파일)
- Unsure -> write "NEEDS CONFIRMATION", do not guess
- Retry policy: 실패 시 에러 로그를 붙여 재시도 최대 3회, 이후 Claude Code로 에스컬레이션
