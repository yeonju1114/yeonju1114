# Binary Garden 애드온 v4.1 — 상단 BGM 바 + 툴 간소화

기존 테마 코드는 수정하지 않고 **2곳에 삽입만** 합니다 (CSS 1블록, `<script>` 1블록). 현재 라이브 테마(녹색 팔레트, 툴 15종)를 그대로 유지합니다.
레포의 `theme/binary-garden-v4.xml`(v4.0.1)은 구버전이므로 업로드 기준으로 쓰지 마세요.

## 적용 (권장: 패처)
1. Blogger → 테마 → 백업/복원 → **현재 테마 XML 다운로드** (원본 보관)
2. `patcher.html` 을 브라우저로 열고 XML 을 끌어다 놓기 → `…-addon.xml` 다운로드
3. 테마 → 복원 → 패치된 XML 업로드, 블로그에서 확인
4. 문제 시 1번 백업을 복원하면 원복

패처는 `]]></b:skin>` 1개, `var BLOG_CONFIG` 1개를 확인하고, 이미 패치된 파일은 거부합니다.

## 수동 적용
- `addon.css.txt` 내용을 `]]></b:skin>` 바로 앞에 붙여넣기
- `addon.script.html` 전체를 `var BLOG_CONFIG` 가 있는 `<script>` 바로 앞에 붙여넣기

## 동작
- 상단 바: ▶/⏸, 곡명(클릭 시 8곡 패널), 이전/다음, 볼륨. 기본 볼륨 50 (마스터 게인 0.2, 약 -14 dB), 2.5초 페이드인
- 곡·볼륨·위치를 localStorage(`bgfm.v1`)에 저장. 브라우저 자동재생 정책상 페이지 이동 후에는 첫 클릭 때 이어서 재생
- 툴: 프리셋 칩(bytes/usage/time/jvm/ports/cidr/chmod/cron/cert), 결과 전체 복사, linux/aix 붙여넣기·지우기·예시 복원, xor 고급옵션 접기, keytool/openssl 단일 드롭다운(25작업/4그룹)

## 검증 (오프라인 Chromium, 라이브 페이지 스냅샷에 적용)
- UI 테스트 통과, 툴 테스트 28/28 통과, 패처 XML 정합성·JS 구문·재적용 거부 확인
- **미검증**: 실제 청취 품질, 실제 Blogger 업로드, 모바일 실기기, 저사양 CPU(6번 곡이 가장 무거움)

## 적용 이력
- 2026-12-10: 기준 `binary-garden-backup-2026-12-06-v5.xml`(녹색 팔레트 `--amber:#7ddc9f`, sha256 `becda0f1…c569`)에 적용 → `…-v5-addon.xml` (219,270 → 297,208자). 삽입 2곳만 제거하면 원본과 바이트 단위로 동일함을 확인. 같은 폴더의 `binary-garden-backup-2026-12-06.xml` / `theme-*.xml` 은 구 주황 팔레트(`#f5a524`)라 기준에서 제외.
- 검증: XML well-formed, 삽입 `<script>` `node --check`, `tests/test_ui.js`·`test_tools.js`(28/28)·`test_arm.js` 모두 통과 (라이브 스냅샷 기준).
