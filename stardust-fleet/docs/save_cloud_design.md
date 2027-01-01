# Steam 클라우드 저장 · 종료 흐름 설계 v3.9-e

작성: YeonJu / 2027-01-02 / 상태: 구현 (Ju 2027-01-02 "권장안대로 모두 구현"), Steam 실제 시험은 아직
근거: 지금 코드(`game.gd` 30초 자동 저장 + 창 닫기 저장, `SaveGame` 임시 파일 → 본 파일, 백업 2개), Steamworks 공식 문서 Steam Cloud ↗︎ https://partner.steamgames.com/doc/features/cloud , Godot 문서 데이터 경로 ↗︎ https://github.com/godotengine/godot-docs/blob/4.5/tutorials/io/data_paths.md
시안: `docs/art/v39_e_save.png`

## 0. 결론
- 게임 코드에 Steam API를 넣지 않고 **Steam Auto-Cloud**(Steamworks 관리 화면 설정만)로 저장 폴더를 동기화한다. Steam은 게임 시작 전에 내려받고, 게임이 끝난 뒤 바뀐 파일을 올린다.
- 그러려면 저장 폴더가 OS마다 정해진 곳에 있어야 한다 → Godot `use_custom_user_dir`를 켜서 `Godot/app_userdata/...` 대신 게임 이름 폴더로 옮긴다.
- 게임 쪽에서 할 일은 **끝낼 때 반드시 저장**, **한 PC에 Steam 사용자가 여럿일 때 폴더 나누기**, **설정 파일은 동기화에서 빼기** 세 가지.

## 1. 저장 위치
| | 지금 (기본) | 제안 (`use_custom_user_dir` 켬, 이름 `StardustFleet`) |
|---|---|---|
| Windows | `%AppData%\Godot\app_userdata\Stardust Fleet\save\` | `%AppData%\StardustFleet\save\` |
| macOS | `~/Library/Application Support/Godot/app_userdata/Stardust Fleet/save/` | `~/Library/Application Support/StardustFleet/save/` |
| Linux | `~/.local/share/godot/app_userdata/Stardust Fleet/save/` | `~/.local/share/StardustFleet/save/` |
- 폴더 이름에 띄어쓰기를 빼서 경로 문제를 줄인다.
- 옮길 때: 첫 실행에서 옛 폴더에 저장이 있고 새 폴더가 비어 있으면 한 번 복사(옛 파일은 지우지 않음).

## 2. Auto-Cloud 설정 (Steamworks 관리 화면)
| 항목 | 값 |
|---|---|
| 사용자당 용량 | 1 MB (저장 1개 약 6 KB × 3 = 20 KB 안팎) |
| 사용자당 파일 수 | 20 |
| Root (기본) | `WinAppDataRoaming`, Subdirectory `StardustFleet/save`, Pattern `*.json`, OS 전체 |
| Root Override (macOS) | New Root `MacAppSupport`, 같은 Subdirectory |
| Root Override (Linux) | New Root `LinuxXdgDataHome`, 같은 Subdirectory |
- 동기화 대상: `save.json`, `save.bak1.json`, `save.bak2.json`. `save.tmp`, 설정 파일(`settings.cfg`), 스크린샷·개발용 폴더(`shot/`)는 패턴에서 빠진다.
- Windows·macOS·Linux가 같은 저장을 나눠 쓴다(세 OS 모두 JSON 같은 형식).

## 3. 한 PC에 Steam 사용자가 여럿일 때
- Auto-Cloud Subdirectory에 `{64BitSteamID}`를 넣을 수 있다(공식 문서). 제안: Subdirectory `StardustFleet/save/{64BitSteamID}`.
- 그러면 게임도 같은 폴더에 써야 하므로 GodotSteam으로 Steam ID를 읽어 `user://save/<SteamID>/`에 저장한다. Steam 없이 실행(개발·itch 판)하면 지금처럼 `user://save/`.
- 확인 필요: GodotSteam의 Steam ID 함수 이름과 버전(구현 때 GodotSteam 문서로 확인).

## 4. 종료 흐름
```
창 닫기 / Alt+F4 / 메뉴 '끝내기'
  → 진행 중인 연출 건너뛰기(전투·함대전)
  → 저장 (임시 파일 → 본 파일, 백업 회전)
     ├ 성공 → 종료 → Steam이 파일 올림
     └ 실패 → 창: "저장하지 못했어요. 그래도 끝낼까요?" [다시 시도] [그래도 끝내기] [돌아가기]
```
- 지금: 창 닫기 알림에서 저장만 하고 실패해도 그냥 끝난다 → 실패 창을 추가.
- 자동 저장 30초 + **게임 창이 포커스를 잃을 때**(다른 창으로 전환) 한 번 더 저장(강제 종료·전원 꺼짐 대비).
- 저장 중 표시: 오른쪽 아래 작은 "저장됨" 글자 1초(30초마다 깜빡이지 않게 사람이 한 일 뒤에만).

## 5. 시작 흐름과 충돌
```
Steam이 클라우드 파일 내려받음 → 게임 시작
  → 본 파일 읽기 → 실패하면 백업 1 → 백업 2 (지금과 같음)
  → 저장 시각이 지금보다 미래면(다른 PC 시계가 빠름) 꺼 둔 시간 보상 0으로 계산
  → 꺼 둔 동안 얻은 것 창
```
- 두 PC에서 동시에 한 경우의 충돌 창은 Steam 클라이언트가 띄운다(게임 쪽 일 없음). 확인 필요: 실제 문구와 동작은 테스트로 확인.
- 꺼 둔 시간 보상은 최대 8시간이라, PC 시계 차이로 크게 이득 볼 수는 없다.

## 6. 시험 (공식 문서의 방법)
- Steam 콘솔(`steam://open/console`)에서 `testappcloudpaths <AppId>`, `set_spew_level 4 4` → 게임 실행 → 올림/내림 기록 확인 → 두 번째 PC와 각 OS에서 반복 → `testappcloudpaths 0`, `set_spew_level 0 0`으로 되돌림.
- 로그: Steam 설치 폴더 `logs/cloud_log.txt`.
- 게임 쪽 자동 테스트: 폴더 옮기기(옛 → 새 한 번 복사), Steam ID 폴더, 저장 실패 창, 미래 시각 저장.

## 7. 열린 질문 (권장안)
- Q1. 게임 코드 없이 Auto-Cloud로 → 권장: Auto-Cloud.
- Q2. 저장 폴더를 게임 이름 폴더로 옮길지 → 권장: 옮김(첫 실행에 옛 저장 복사).
- Q3. Steam 사용자마다 폴더 나누기 → 권장: 나눔(`{64BitSteamID}`).
- Q4. 저장 실패 때 끝내기 전 확인 창 → 권장: 넣음.

## 8. 구현 (2027-01-02)
- `project.godot`: `use_custom_user_dir` 켬, 이름 `StardustFleet` → 저장은 1장 표의 새 폴더.
- 첫 실행: `SaveGame.migrate(SaveGame.legacy_dir(), user://save/)`로 옛 `Godot/app_userdata/Stardust Fleet/save/`의 본 파일·백업을 한 번 복사(새 폴더에 본 파일이 있으면 안 함, 옛 파일은 둠). `--save-dir=` 개발 실행은 옮기지 않음.
- Steam: GodotSteam 싱글턴이 있고 `steamInitEx()` 상태가 0이면 `getSteamID()`로 `user://save/<SteamID>/`에 저장(그 폴더가 비었으면 `user://save/`의 저장을 한 번 복사). 없으면 `user://save/`. NEEDS CONFIRMATION: 함수 이름은 GodotSteam 문서로 맞췄고 Steam에서 실제로 돌려 보지는 않음. Auto-Cloud Subdirectory는 `StardustFleet/save/{64BitSteamID}`.
- 창 닫기: 자동 종료를 끄고(`set_auto_accept_quit(false)`) 저장 → 성공이면 종료, 실패면 "저장하지 못했어요" 창 [다시 시도] [그래도 끝내기] [돌아가기]. 로드 오류로 저장이 꺼진 경우와 화면이 없을 때는 그냥 종료.
- 다른 창으로 전환(포커스 잃음)할 때 한 번 더 저장. 클릭한 뒤의 저장에만 오른쪽 아래 "저장됨" 1초.
- 미래 시각 저장: 꺼 둔 시간 0초(이미 `OfflineReward`가 음수를 0으로 막음, 테스트 추가).
- Steamworks 관리 화면 설정(2장 표)은 게임 코드 밖이라 출시 준비 때 직접 입력.
