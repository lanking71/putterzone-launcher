# 지시서 6: 상호 "퍼트존", 이름 "퍼트존 퍼팅 천국", 진짜 로고 넣기

launcher 폴더에서 CLI에 아래 글을 그대로 붙여 넣으세요.

```
상호를 바로잡고 진짜 로고를 넣어 줘. 설명은 초등학생도 알 수 있게 아주 쉬운 한국어로.

[1. 이름]
- 상호는 "퍼트존" 이다 (퍼터존 아님). 런처 이름은 "퍼트존 퍼팅 천국" 으로 정해졌다.
- 이름은 scripts/screen_views.gd 의 TITLE 한 곳에만 둔다: const TITLE := "퍼트존 퍼팅 천국"
  main.gd 창 제목 3개("… - 1번 매트" 등)도 TITLE 을 써서 만들어. 다른 .gd 에 이름을 직접 쓰지 마.
- project.godot config/name, export_presets.cfg (product_name, file_description, export_path),
  CLAUDE.md, docs/설치방법.txt, docs/instructions/*.md, tools/make_bundle.py 의 "퍼터존" 을 모두 고쳐.
- exe 이름: 퍼트존퍼팅천국.exe  (make_bundle.py EXE_NAME, export_path 둘 다)
- docs/설치방법.txt 의 [업데이트할 때] 에 한 줄 추가:
  "예전 이름 '퍼터존게임천국.exe' 가 있으면 지우고, 새 '퍼트존퍼팅천국.exe' 를 켜요.
   바탕화면 바로가기·시작프로그램도 새 exe 로 다시 만들어요. settings 폴더는 그대로 둬요."
- 저장소 이름(putterzone-launcher)과 user:// 폴더 이름은 바꾸지 마 (설정이 사라질 수 있어).
- 끝나고 저장소 전체에서 "퍼터존" 을 검색해서 0개인지 확인해 줘 (docs/PLAN.md 는 내가 따로 넣어 둠).

[2. 로고]  assets/logo/ 에 이미 파일이 있다
- putzone_logo_round_white.png : 동그란 REAL PUTT·PUTT ZONE·9 로고, 흰색, 바탕 투명 → 매트(프로젝터)용
- putzone_wordmark_white.png   : "(주)퍼트존" 글자, 흰색, 바탕 투명 → 매트용
- putzone_logo_round_color.png : 동그란 로고 컬러 (안쪽 흰 원 그대로, 바깥 투명) → 모니터·터치용
- putzone_wordmark_color.png   : "(주)퍼트존" 컬러, 바탕 투명. "(주)" 가 검은색이라 밝은 바탕 위에만.
- src/ 는 사용자가 준 원본. 쓰지 말고 보관만.

- 1번 매트(mat_view.gd): 검은 바탕
  · 가운데: putzone_logo_round_white.png, 매트 세로의 약 45% 크기
  · 아래쪽 가운데: putzone_wordmark_white.png, 매트 가로의 약 40% 폭, 아래에서 5% 띄우기
  · 로고 가운데 숫자 9 가 똑바로 서 보이게 (매트 180도 돌리기를 켜면 로고·글자가 같이 돌아. 지금 방식 유지)
- 2번 모니터(monitor_view.gd), 3번 터치(touch_screen.gd): 지금 start_logo_color.png 자리에 putzone_logo_round_color.png.
  큰 제목 옆이나 아래에 putzone_wordmark_color.png 를 밝은 둥근 판(ScreenViews.panel_style) 위에 작게.
- ScreenViews 에 상수 정리: LOGO_ROUND_WHITE, LOGO_ROUND_COLOR, WORDMARK_WHITE, WORDMARK_COLOR.
  예전 assets/ui/start_logo*.png 는 더 안 쓰면 지워.
- 테스트: TITLE 이 창 제목 3개에 들어가는지, 로고 4개 파일이 다 불러지는지.
- docs/screenshots/1_mat.png, 2_monitor.png, 3_touch_cards.png 를 새로 찍어 줘.

끝나면 F11 시험 모드에서 매트 창·모니터 창에 무엇이 보여야 하는지 쉽게 알려 주고, 커밋·push 해 줘.
```
