# F2 편집 맵 플레이 피드백

## 2027년 1월 1일 · A 점프와 조작 재개

F2에서 [망포역 편집본](maps/Mangpo-Edit-20261230-205734.station)을 열어 `tools/playtest.ps1 -Source -Script tools/gamepad_playtest.gd -Tag pad-a-source`로 [32개 검사](qa/gameplay/pad-a-source/session.log)를 모두 통과했다. 별도 게임 창에 Godot 패드 이벤트를 보냈으며 물리 패드의 버튼 배열과 입력 지연은 확인하지 않았다.

- RT로 6.05m/s까지 달리면서 A를 길게 눌러도 [한 번만 점프](qa/gameplay/pad-a-source/jump-02.png)했다. 정점은 48.94cm였다. B를 눌러도 걷는 중에 점프하지 않았고, 커서를 풀어 둔 상태에서도 조작이 재개되지 않았다.
- F2와 Tab 메뉴에서 A를 눌러도 플레이로 돌아와 점프하지 않았다. 창 전환 후 A로, Esc로 커서를 푼 뒤 Start로 조작을 재개할 때도 점프하지 않았다. 추가 86틱에서 A로 재개한 뒤 버튼을 놓기 전에 들어온 중복 누름은 무시됐고, [놓았다가 다시 누르자 한 번 점프](qa/gameplay/pad-a-source/jump-after-resume.png)했다.
- [이전 빌드](qa/gameplay/pad-rt-build/pad.csv)와 [소스 실행](qa/gameplay/pad-a-source/pad.csv)의 공통 456틱은 모든 열이 일치했다. 13쌍의 캡처 중 [H 도움말](qa/gameplay/pad-a-source/hud.png)과 [알림이 함께 뜬 화면](qa/gameplay/pad-a-source/hud-notice.png)만 달라졌으며 ‘A 점프’, ‘RT 달리기’, ‘A / Start 조작 재개’가 표시됐다.

배포본 `Mangpo-Station.exe`(SHA-256 앞 12자리 `F32C39F7CEEF`)에서는 [도움말](qa/gameplay/pad-a-build/hud.png)의 재개 조건을 ‘커서가 보이면 A / Start 재개’로 명시했다. [32개 검사](qa/gameplay/pad-a-build/session.log)를 통과했고 542틱의 이동 기록이 소스 실행과 일치했다.

## 2027년 1월 1일 · RT 달리기

같은 [망포역 편집본](maps/Mangpo-Edit-20261230-205734.station)을 F2에서 열고 `tools/playtest.ps1 -Source -Script tools/gamepad_playtest.gd -Tag pad-rt-source`로 [26개 검사](qa/gameplay/pad-rt-source/session.log)를 모두 통과했다. 포커스가 있는 게임 창에 Godot의 패드 입력 이벤트를 보냈다. 물리 패드의 기종별 트리거 감도는 측정하지 않았다.

- 왼쪽 스틱을 끝까지 민 상태에서 RB를 눌러도 걷기 속도 1.76m/s를 유지했다. RT를 49%까지 누르면 걷고 50%에서 달리기 시작했다. 36%까지 놓아도 6.05m/s로 달렸고 35%에서 달리기가 해제됐다. RT를 누른 채 B를 길게 눌러도 [한 번만 점프](qa/gameplay/pad-rt-source/jump-02.png)했고 정점은 48.94cm였다.
- [이전 빌드](qa/gameplay/pad-release-final/pad.csv)와 [변경 후](qa/gameplay/pad-rt-source/pad.csv)의 위치·시점·속도·점프 높이·달리기 상태는 456틱 모두 같았다. 마지막 열 이름은 `rb`에서 `running`으로 변경했다. 화면 13쌍 가운데 [H 도움말](qa/gameplay/pad-rt-source/hud.png)과 [알림이 함께 뜬 도움말](qa/gameplay/pad-rt-source/hud-notice.png)에서만 차이가 있었으며 두 화면 모두 ‘B 점프’와 ‘RT 달리기’가 보였다.

게임 배포본 `Mangpo-Station-update.exe`(SHA-256 앞 12자리 `B442ADE347CC`)도 [26개 검사](qa/gameplay/pad-rt-build/session.log)를 통과했다. 456틱의 패드 이동 기록은 소스 실행과 동일했다.

## 2027년 1월 1일 · 게임패드 지원 전후 비교

### 기준 플레이

게임패드를 추가하기 전 `build/Mangpo-Station.exe`(SHA-256 앞 12자리 `CDE8B5141135`)를 Godot 4.8로 실행했다. F2의 최근 맵에서 [편집한 망포역](maps/Mangpo-Edit-20261230-205734.station)(`3768C38C4BA2`)을 열었다. 별도 데스크톱에서 1280×720 Vulkan과 기본 이동 설정으로 측정했고 사용자 설정과 맵은 변경하지 않았다.

- [기준 경로](qa/gameplay/pad-route-base/session.log)에서 승강장부터 7번 출구 앞 보도까지 180.68m를 이동했다. 14개 목표 지점에서 모두 정지했고 가장 큰 오차는 20.4cm였다. 걷기 최고 1.76m/s, 달리기 최고 6.05m/s, 지하보도 점프 정점은 48.94cm였다. 60Hz로 이동을 계산하며 [2,993개 표본](qa/gameplay/pad-route-base/motion.csv)과 화면 53장을 기록했다. 첫 실행(`pad-route-pre`)의 측정이 끝나고 테스트 프로세스가 종료되지 않아 해당 인스턴스만 종료했다. 같은 빌드를 다시 실행해 정상 종료를 확인했고 두 기록의 이동 및 카메라 값이 모두 같았다.
- [첫 분기](qa/gameplay/pad-route-base/tunnel-303.png)의 6·7번 우회전과 [두 번째 분기](qa/gameplay/pad-route-base/fork-seq01.png)의 7번 직진 안내가 보였다. 에스컬레이터 [왼쪽 통로](qa/gameplay/pad-floor-pre/up-0-left-101.png)에서는 난간에 문구 일부가 가려져도 화살표를 확인할 수 있었다. [바닥 검사](qa/gameplay/pad-floor-pre/floor.csv)에서 대합실, 바닥 이음부, 지상 보도, 승강장 각 18프레임의 테두리 노출은 모두 0건이었다. 원본 파일의 계단 100 하단 연결 경고는 이 경로 밖에 있다.

### 패드 입력 첫 검수

같은 맵을 F2로 연 후 [패드 검사](tools/gamepad_playtest.gd)를 `tools/playtest.ps1 -Source -Tag pad-input-before -Script tools/gamepad_playtest.gd`로 실행했다. 실제 게임 창이 포커스를 받은 상태에서 Godot 스틱·버튼 이벤트를 보내고 60Hz로 게임의 입력 처리와 이동, 충돌을 계산했다. 물리 패드의 기종별 버튼 배열이나 실제 지연은 측정하지 않았다. 렌더링은 지정한 시점에서만 진행하므로 알림의 실제 표시 시간을 이 기록으로 추정할 수 없다.

- **조작** [입력 기록](qa/gameplay/pad-input-before/session.log)에서 왼쪽 스틱을 60%에서 끝까지 밀면 0.901m/s에서 1.76m/s로 빨라졌다. RB를 누른 상태에서 6.05m/s로 뛰었고 B를 누른 채 착지해도 한 번만 [점프](qa/gameplay/pad-input-before/jump-02.png)했다. 정점은 48.94cm였다. 처음에는 가속이 끝나기 전인 18틱에 최고 속도를 검사해 실패했다. 기본 가속도에 맞춰 26틱에 측정하도록 검사 시점을 바꾸고 11개 항목의 통과를 확인했다.
- **창 전환 후 재개** F2와 Tab 메뉴, 패드 분리 및 비활성 창에서 이전 입력은 남지 않았다. 다만 창 비활성화와 재활성화를 알림으로 재현한 뒤, 포커스가 있는 상태에서 스틱을 중립에 놓았다가 끝까지 밀어도 [마지막 15틱](qa/gameplay/pad-input-before/pad.csv)에 속도가 계속 0이었다. 마우스 없이도 활성 창에서 패드 버튼을 눌러 플레이를 재개할 수 있도록 권했다.
- **조작 설명** 맵을 연 직후 H를 누르면 [맵 열기 알림이 도움말 상단을 덮었다](qa/gameplay/pad-input-before/hud.png). 알림과 도움말의 위치를 분리하고 양쪽 스틱, B, RB와 재개 버튼을 안내하도록 요청했다. 마우스 감도가 오른쪽 스틱에도 적용되므로 설정 이름에 함께 표시할 것을 제안했다.

### 개선 후 Windows 빌드 재검수

`build/Mangpo-Station-update.exe`(SHA-256 앞 12자리 `B92E20E8D1DC`)에 같은 F2 맵을 불러왔다. 세 검사는 모두 별도 Windows 데스크톱에서 실행했고 맵의 해시가 그대로 유지됐다.

- **조작 재개** 창 전환 알림을 보낸 직후 스틱만 밀어도 게임이 자동으로 입력을 가져가지 않았다. 창이 활성화된 뒤 [A로 재개](qa/gameplay/pad-input-post/resume-A.png)하고, Esc로 다시 커서를 풀어 [Start로 재개](qa/gameplay/pad-input-post/resume-Start.png)했다. 두 경우 모두 15틱 안에 1.76m/s로 걸었고 추가 점프나 달리기는 없었다. 비활성 상태에서는 A와 Start도 반응하지 않았다.
- **안내와 감도** [H 도움말](qa/gameplay/pad-input-post/hud.png)에 양쪽 스틱과 B, RB, A, Start가 보인다. 맵 불러오기 알림이 사라졌고, [새로 띄운 안내](qa/gameplay/pad-input-post/hud-notice.png)는 도움말 아래에 표시됐다. [Tab의 시점·동작 화면](qa/gameplay/pad-input-post/sensitivity.png)에서 마우스·패드 감도 항목도 확인했다.
- **패드 재검수 결과** [21개 검사](qa/gameplay/pad-input-post/session.log)가 모두 통과했다. 게임 창에서 포커스와 조작 활성화를 확인한 뒤 Godot의 가상 입력 이벤트를 사용했다. [총 456틱](qa/gameplay/pad-input-post/pad.csv) 가운데 기존 396틱은 [수정 전 기록](qa/gameplay/pad-input-before/pad.csv)과 모든 열이 같았다. 이후 60틱에서 A와 Start로 재개를 확인했다. 물리 패드의 실제 연결과 개별 기종의 입력 지연은 검증 범위 밖이다.
- **기존 이동과 화면** [기준 경로](qa/gameplay/pad-route-base/motion.csv)와 [수정 후](qa/gameplay/pad-route-post/motion.csv)의 2,993틱 모두 이동·카메라가 일치했다. 14개 지점에서 경로 이탈이 없었다. [수정 후 바닥](qa/gameplay/pad-floor-post/floor.csv)도 72개 표본의 이동과 화면이 같고 노출 테두리는 0건이었다. [경로](qa/gameplay/pad-route-post/) 53장과 [바닥·에스컬레이터](qa/gameplay/pad-floor-post/) 32장의 PNG를 같은 이름끼리 대조한 결과 85쌍 모두 해시가 일치했다.

- **최종 빌드 확인** `8DCD3DA109BC`에서 같은 망포역 편집본으로 [패드 검사 21개](qa/gameplay/pad-release-final/session.log)를 모두 통과했고, [456틱 입력·이동 기록](qa/gameplay/pad-release-final/pad.csv)의 해시가 직전 빌드와 일치했다.

## 2026년 12월 30일 · 망포역 K241

[수정 전후 화면 비교 열기](qa/gameplay/compare.html) · 다섯 구간에서 좌우 방향키로 한 프레임씩 넘기거나 느리게 재생한다.

이 모드는 맵을 만드는 동안 동선을 검증하는 용도다. 평가 기준은 걷거나 뛸 때 발 디딜 곳이 보이는지, 어느 길로 갈지 결정할 수 있는지, 플레이어가 예상한 대로 움직이는지다. 원본 역, 에디터, F5와 실사 수준의 미술은 평가에서 제외했다.

**재검 결과** 수정판으로 같은 코스를 달렸을 때 평지에 갑자기 나타나던 경계선이 사라졌다. 에스컬레이터를 뛰어 올라가면서도 개찰구 쪽 화살표가 보였다. 달리기 속도, 시점 흔들림, 점프 궤적과 착지 지점은 그대로였다.

| 확인한 곳 | 수정 전 | 수정 후 |
|---|---|---|
| 대합실 가로선 | [달리기 중](qa/gameplay/agent-route-before/hall-seq02.png) 청색 선이 531열까지 나타남 | [같은 시점](qa/gameplay/agent-route-after/hall-seq02.png) 연속 5프레임 모두 0열 |
| 승강장 타일 | [보행 중](qa/gameplay/agent-before/platform-seq04.png) 줄눈 대비의 프레임 간 평균 변화 3.48단계 | [같은 16프레임](qa/gameplay/agent-route-after/platform-seq04.png) 0.27단계로 감소 |
| 표지판 아래 노란 띠 | [가로로 검은 틈이 생김](qa/gameplay/agent-before/platform-seq02.png) | [띠가 연결됨](qa/gameplay/agent-route-after/platform-seq02.png) |
| 서쪽 에스컬레이터 | [난간 뒤에 방향이 가려짐](qa/gameplay/agent-route-before/escalator-seq01.png) | [왼쪽 화살표와 단 끝이 보임](qa/gameplay/agent-route-after/escalator-seq01.png) |
| 지상 보도 | [갈색 세로선이 길게 보임](qa/gameplay/agent-route-before/street-seq01.png) | [그 선이 사라지고 가까운 보도블록은 구분됨](qa/gameplay/agent-route-after/street-seq01.png) |

[4·5번과 6·7번 분기](qa/gameplay/agent-route-after/tunnel-303.png)와 [7번 직진 안내](qa/gameplay/agent-route-after/fork-seq01.png)는 뛰면서도 읽을 수 있었다. 두 승강장의 에스컬레이터 네 통로를 따로 찍은 화면도 확인했다. [일부 통로](qa/gameplay/floor-after/up-0-left-101.png)에서는 중앙 난간이 문구를 가려도 화살표는 보였다. 이번 결과는 이 맵에서 정해진 경로를 플레이한 범위에 한정된다.

게임 배포판의 F2 메뉴에서 최근 맵 버튼을 눌러 사용자 저장본과 같은 내용의 복사본을 열었다. [테스트 입력](tools/gameplay_tour.gd)은 회전과 전진, 달리기를 게임의 `drive`에 전달하고 점프는 스페이스 키로 입력한다. 기본 시점 흔들림과 신체 표시를 유지했다. 이동은 60Hz로 전부 계산하고, 주요 지점과 연속 프레임을 1280×720 Vulkan으로 기록했다. 환경에 따른 실시간 FPS와 음향은 평가하지 않았다.

### 통과한 경로

[F2 선택](qa/gameplay/agent-route-before/f2.png) → 승강장 → 서쪽 에스컬레이터 오른쪽 → [개찰구](qa/gameplay/agent-route-before/gate-000.png) → [지하보도 단차](qa/gameplay/agent-route-before/stairs-000.png) → [달리며 점프](qa/gameplay/agent-route-before/tunnel-100.png) → [7번 출구](qa/gameplay/agent-route-before/exit-000.png) → [보도](qa/gameplay/agent-route-before/street-seq01.png). [수정 전 이동 기록](qa/gameplay/agent-route-before/motion.csv)은 2,993틱, 약 49.88초다. 지면을 따라 180.68m를 이동했고 점프 정점은 바닥에서 48.94cm였다. 14개 목표점 모두 0.4m 이내에 도달했다. 가장 큰 차이는 지하보도 계단을 지난 직후 제동 거리 0.204m였다. 이 경로에 포함되지 않은 계단 100에는 시작할 때 아래 바닥 연결 경고가 있었다. 저장본은 건드리지 않았다.

### 수정 전 관찰

- **우선 수정 · 바닥 연결선** 개찰구에서 4~7번 쪽으로 초속 6.05m로 뛰면 [1,326틱](qa/gameplay/agent-route-before/hall-seq00.png)에서 안 보이던 가로줄이 [다음 틱](qa/gameplay/agent-route-before/hall-seq01.png)에 나타나고 [그 다음 틱](qa/gameplay/agent-route-before/hall-seq02.png)에 통로를 가로지른다. 1/30초 안에 경계가 생겨 턱이 있는 듯 보였지만 플레이어 높이는 7.02m로 같았다. 7번 출구 앞 [지상 보도](qa/gameplay/agent-route-before/street-000.png)에도 갈색 선이 길게 이어진다. 같은 높이의 바닥 연결부에서 구조물 테두리가 보이지 않게 하는 것이 우선이다.
- **길 찾기 · 상행 도중 가려지는 화살표** [시작](qa/gameplay/agent-route-before/escalator-000.png)에서 보이던 왼쪽 화살표가 [오른쪽 통로로 올라가는 중](qa/gameplay/agent-route-before/escalator-seq01.png) 중앙 난간에 가려지고 [도착](qa/gameplay/agent-route-before/escalator-end.png) 때 다시 보인다. 534틱 위치는 (-0.797, 3.391, 17.140)이고 진행 방향은 +Z다. 같은 표지를 옆으로 조정해 난간 너머로 화살표가 일찍 보이도록 권했다.

- **우선 수정 · 바닥 선** [승강장 보행](qa/gameplay/agent-before/platform-seq00.png) 중 같은 줄눈이 [흐려졌다가](qa/gameplay/agent-before/platform-seq04.png) [다시 진해졌다](qa/gameplay/agent-before/platform-seq06.png). 16프레임에서 같은 가로줄을 추적했을 때 배경과 가장 어두운 한 행의 녹색 채널 차가 11.6~20.9단계로 바뀌었다. 세 행의 차를 합하면 21.4~22.9단계로 비교적 일정했다. 멀리 있는 얇은 선의 대비를 낮추고 화면 픽셀 폭에 맞춰 부드럽게 처리할 것을 권한다.
- **보조 수정 · 안내판과 단 끝** [보행 1](qa/gameplay/agent-before/platform-seq01.png)에서는 ‘나가는 곳’ 노란 띠 안에 검은 가로줄이 생기고 [보행 7](qa/gameplay/agent-before/platform-seq07.png)에서는 거의 사라진다. 에스컬레이터 중상단의 단 끝도 부분적으로 끊겨 보인다. 노란 띠와 판 아래가 겹치는지 확인하고 멀리 있는 단 끝의 대비를 안정화하는 편이 좋다.
- **유지 · 첫 방향 선택** [열린 열차 문](qa/gameplay/agent-before/start.png)을 보고 오른쪽으로 돌면 [첫 나가는 곳 안내](qa/gameplay/agent-before/platform-000.png)와 올라갈 곳이 한 화면에 들어온다. 흔들림을 전부 줄이거나 승강장에 안내판을 더 세울 필요는 느끼지 못했다.

- **유지 · 출구 선택과 속도** 7번을 목표로 달릴 때 [4·5번과 6·7번을 가르는 첫 분기](qa/gameplay/agent-route-before/tunnel-303.png)는 중앙에서 약 8.6m 전, [6번과 7번의 두 번째 분기](qa/gameplay/agent-route-before/fork-seq01.png)는 약 6.9m 전에도 좌우와 직진을 읽을 수 있었다. 직선 구간 끝에 다음 목표가 보여 속도를 유지하면서 선택할 수 있었다. 장식과 안내판을 추가할 필요성은 낮았다.

### 측정 방법

- 별도 [바닥 추적 검사](tools/floor_motion_test.gd)는 네 구간에서 바닥 위 동일 지점 64곳을 18프레임씩 추적했다. [대합실의 경계](qa/gameplay/floor-before/hall-26.png)는 [수정 후](qa/gameplay/floor-after/hall-26.png) 밝기 변화가 평균 16.53에서 0.33으로 줄었다. [수정 전](qa/gameplay/floor-before/floor.csv)과 [수정 후](qa/gameplay/floor-after/floor.csv)에 카메라와 이동 위치가 72프레임 모두 일치했다. 이 측정과 아래의 연속 주행 측정은 표본 위치와 계산 방식이 다르다.

- 대합실은 연속 5프레임의 화면 x=210~740, y=484~527에서 파랑이 빨강보다 15단계 이상 큰 픽셀이 있는 열을 셌다. 수정 전 531열 중 0 → 473 → 531 → 531 → 464열이었다. 동일 위치에서 다른 표지나 팔이 영역에 들어오지 않는 것을 직접 확인했다.
- 승강장은 x=641~679의 20개 열을 두 픽셀 간격으로 샘플링했다. y=361~369로 이동하는 선을 따라가며 가장 어두운 행과 위아래 2·3픽셀 떨어진 행의 평균 차이를 비교했다. 전체 경로 검수와 별개로 먼저 촬영한 같은 입력의 연속 16프레임을 사용했다. 화면 전체에 대한 점수로 확대하지 않았다.
- 줄눈 대비의 프레임 간 변화는 위 녹색 채널 차를 연속 프레임끼리 빼고 절댓값 15개를 평균한 값이다. 수정 전 두 실행에서 겹치는 승강장 PNG 7장은 파일 해시가 모두 같았다.
- [수정 전 44장](qa/gameplay/agent-route-before/)과 [수정 후 53장](qa/gameplay/agent-route-after/)의 촬영 수는 승강장 연속 기록을 7장에서 16장으로 늘려 달라졌다. [전](qa/gameplay/agent-route-before/motion.csv)·[후](qa/gameplay/agent-route-after/motion.csv) 이동 기록에서 캡처 이름 열만 빼고 2,993개 틱을 비교했다. 앵커와 카메라 위치, 회전, 시야각, 점프 높이, 속도가 모두 같았다. 같은 입력 조건에서 변경 전후 14개 구간을 모두 통과했다.
