# Subway Runner · 망포역과 StationLab

Godot 4.8로 만든 망포역 게임과 층별 맵 편집기가 [Mangpo](Mangpo)에 함께 있다. 2D에서 시설을 배치하고 3D로 확인한 뒤 같은 맵을 직접 걸어 볼 수 있다.

**여러 역을 한 지상에 배치하려면** StationLab에서 **Ctrl+O**로 [세 역 예시 도시](Mangpo/maps/StationLab-City.station)를 연다. 역을 더블클릭하면 선택한 역의 층을 편집한다. **전체 지상**을 누르면 거리로 돌아온다. [역 샘플과 도시 편집 안내](Mangpo/StationLab.md) · [편집기 검수 기록](Mangpo/EDITOR_TEST_REPORT.md)

![StationLab의 B1 대합실과 8개 출구](Mangpo/qa/editor/stationlab/toolbar.png)

## 다른 PC에서 이어서 작업하기

1. 이 브랜치를 받고 Godot 4.8 표준판에서 [Mangpo/project.godot](Mangpo/project.godot)을 열어 최초 에셋 가져오기가 끝날 때까지 기다린다.
2. [editor/editor.tscn](Mangpo/editor/editor.tscn)을 열고 **F6**으로 현재 씬을 실행한다. 별도 내보내기 없이 StationLab을 사용할 수 있다.
3. StationLab에서 **Ctrl+O**로 [편집한 망포역](Mangpo/maps/Mangpo-Edit-20261230-205734.station)을 연다. **Ctrl+Shift+S**로 작업본을 `Mangpo/maps/` 안에 저장하면 다음 커밋에도 담을 수 있다.
4. 편집기 안에서 **F5**를 누르면 선택한 곳에서 걷고 **Esc**로 돌아온다. 게임 전체를 실행하려면 Godot에서 메인 씬을 실행하고 게임 안에서 **F2**로 같은 파일을 고른다.

편집본에는 시설이 101개 있다. **계단 100**의 아래쪽에 연결된 바닥이 없다는 경고가 한 건 있다. B1 대합실의 X −5.0 m, Z 65.5 m에 있는 계단으로, 오른쪽 배치 목록에서 이름을 검색해 더블클릭하거나 하단 **연결 확인**에서 찾아갈 수 있다. 이 파일은 저장 당시 배치를 유지한다.

```powershell
git clone --branch codex/stationlab-2d --single-branch https://github.com/ehllo1231/subwayrunner.git
```

| 작업 | 조작 |
|---|---|
| 2D 평면도와 3D 입체 보기 | T / I |
| 작업 층 변경 | 도면 위 층 이름 또는 Page Up / Page Down |
| 아래층 참조 | 2D에서 X |
| 빈 곳을 끌어 화면 이동 / 다중 선택 | M / V |
| 선택한 시설 이동 / 회전 / 크기 | 1 / 2 / 3 |
| 방향을 유지하며 길이 변경 | Shift를 누른 채 끝점 드래그 |
| 선택 메뉴 / 시점 회전 | 우클릭 / 오른쪽 드래그 |
| 복사 / 포인터 위치에 붙여넣기 / 옆으로 복제 | Ctrl+C / Ctrl+V / Ctrl+D |
| 그룹화 / 그룹 해제 | Ctrl+G / Ctrl+Shift+G |

## Windows 실행 파일 만들기

같은 버전의 Godot 내보내기 템플릿을 설치한 뒤 저장소 루트에서 실행한다. 콘솔 실행 파일 경로는 설치 위치에 맞춘다.

```powershell
$godot = "$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64_console.exe"
.\Mangpo\tools\build_editor.ps1 -Godot $godot
.\Mangpo\tools\build.ps1 -Godot $godot
```

완성된 실행 파일은 `Mangpo/build/`에 생긴다. 생성된 모델과 텍스처, 효과음은 저장소에 포함했다. 로컬 빌드, 개인 촬영본, 연구용 자료, 대용량 검수 영상과 과거 보고서의 일부 캡처는 제외했다.

[편집 안내](Mangpo/StationLab.md) · [게임 조작](Mangpo/README.md) · [제작 도구](Mangpo/tools/README.md) · [에셋 기록](Mangpo/ASSET_LICENSES.md)
