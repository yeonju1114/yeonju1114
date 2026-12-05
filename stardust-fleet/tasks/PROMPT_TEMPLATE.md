# 로컬 Llama 프롬프트 고정 문구

```text
[Role]   Godot 4.x GDScript engineer (or JSON data author)
[Rules]  Godot 4 syntax only (@onready, @export, await, signal.connect).
         No Godot 3 API (onready var, export var, yield, KinematicBody2D).
         English identifiers and comments only (ASCII).
         Follow docs/CODING_RULES.md. If unsure about an API or value,
         write "NEEDS CONFIRMATION" instead of guessing.
[Task]   (tasks/TASK-XXX-*.md 내용 붙여넣기)
[Spec]   (docs/MODULE_SPECS.md 의 해당 절)
[Tests]  (통과해야 할 테스트 코드 또는 검증 명령)
[Output] Only the changed file content. No explanations, no extra files.
```

## 사용 순서

1. 카드 작성 (`tasks/TASK-XXX-*.md`)
2. 위 문구와 함께 모델에 전달
3. 결과 반영 후 `bash tools/check.sh`
4. 실패 시 에러 로그를 그대로 붙여 재요청 (최대 3회)
5. Claude Code 리뷰 후 병합

## 자동 실행 (데이터 카드)

카드에 Target / Array key / Schema / Check 필드가 있으면 위 순서를 한 번에 실행해요.

```bash
.venv/bin/python tools/run_local_task.py tasks/TASK-001-demon-crew-data.md
```

| 항목 | 내용 |
|---|---|
| 모델 | 기본 `qwen3:14b` (Ollama), `LOCAL_MODEL=모델명` 으로 변경 |
| 서버 | Ollama가 꺼져 있으면 켜고, 스크립트가 켠 경우에만 끝나고 꺼요 |
| 검사 | JSON 형식 → 기존 항목·version 불변 → `validate_data.py` → 카드 검사기 (`tasks/checks/`) |
| 재시도 | 실패 메시지를 붙여 최대 3회 |
| 성공 | 대상 파일만 바뀌고 커밋하지 않음 → 리뷰 후 커밋 |
| 실패 | 파일 원상 복구, `tasks/logs/<카드>_<시각>/summary.txt`에 시도별 결과와 가장 가까운 시도 기록 → Claude Code로 에스컬레이션 |
| 범위 | 데이터 카드(JSON 배열에 항목 추가)만. 코드 카드는 위 수동 순서 사용 |
