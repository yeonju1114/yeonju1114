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
