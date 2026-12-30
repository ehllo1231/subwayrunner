# 에셋과 검수 자료의 재현

프로젝트 루트인 Mangpo에서 작업한다. 아래 명령은 생성물을 덮어쓰므로 과거 회차를 확인하려면 새 복사본을 쓴다. 현 프로젝트는 GLB와 조판 결과를 이미 포함한다. 생성 과정에서 개인 촬영본이나 현장 사진을 불러오지 않는다.

## 정차 열차와 보행 경로

새 차량은 [Blender 객실 모듈](train_body.py), [운전실과 하부](train_cab.py), [실내 조판](train_print.py), [전면 조판](train_cab_labels.py)과 [게임 내 조립](../station/train.gd)으로 구성된다. 아래 자산 루프가 끝난 뒤 안전문이 열린 모듈은 별도로 내보낸다. 배포된 게임과 위치도를 열 때는 생성 작업이 필요 없다.

```powershell
& $blender --background --factory-startup --python-exit-code 1 --python tools/psd_model.py -- --open
& $py tools/station_map.py
& $g --headless --path . --import
& $g --headless --path . --script res://tools/pace_test.gd
& $g --path . --disable-vsync --resolution 1280x720 -- "--inspect=$PWD/qa/release-repeat"
& $g --path . --disable-vsync --write-movie research/stationfinal.avi --fixed-fps 30 -- --station-film
& $py tools/encode_motion.py research/stationfinal.avi build/Mangpo-Station.mp4
```

[하차와 승차 검사](motion_test.gd)는 걷기 1.76, 3, 5 m/s로 각 문을 양방향으로 통과한다. [음원 선택 검사](pace_test.gd)는 실제 플레이어가 선택한 WAV를 확인한다. [위치도](station_map.py)는 출구 좌표를 지도 평면과 게임 좌표로 읽어 회전과 평행이동만 허용하고 잔차를 확인한다.

## 자산

테스트 환경은 Windows 맑은 고딕, Python과 Pillow·NumPy, Blender 4.5.9 LTS다. 출력 폴더를 유지한 채 표지부터 생성한다. hall과 city는 조판 단계에서 저장한 UV 표를 읽는다.

```powershell
$py = ".\tools\.venv\Scripts\python.exe"
$blender = "$env:LOCALAPPDATA\MetroDashTools\blender-4.5.9-windows-x64\blender.exe"
foreach ($job in 'print','navigation','directory','psd_print','fixtures_print','core_print','entrance_print','hall_print','city_print','train_print','train_cab_labels','road_signs','exit_print') {
    & $py "tools/$job.py"
    if ($LASTEXITCODE) { throw $job }
}
foreach ($job in 'psd_model','fixtures','core_rail','hall','city','runner','train_body','train_cab') {
    & $blender --background --factory-startup --python-exit-code 1 --python "tools/$job.py"
    if ($LASTEXITCODE) { throw $job }
}
./tools/build.ps1
```

새 환경에서 위 Python 경로를 쓰려면 `python -m venv tools/.venv` 후 해당 인터프리터에 Pillow와 NumPy를 설치한다. PyAV는 아래 영상 도구에만 필요하다. 이미지를 직접 바꾼 뒤 생성기를 실행하면 변경한 내용이 사라진다. 조판 원문도 같이 갱신한다.

## 이전 회차로 돌아가기

`qa/<회차>/source.zip`에는 당시 장면, GDScript, 셰이더, 생성기와 설정 파일이 있다. 실행 파일, 임포트 캐시, 개인 자료를 담은 백업은 아니다. all6부터는 도시 셰이더와 UV 표도 넣는다. 이전 회차에선 원본 자산을 최신 사본에서 가져오고 해당 회차의 생성기로 파생 자산을 다시 만든다. 당시 없는 생성 단계는 건너뛴다. 새 디렉터리에 압축을 푼 뒤 실행해 현대 버전의 수정이 사라지지 않게 한다. 렌더 원본은 각 회차의 PNG다. 구버전 바이너리의 비트 단위 재현은 보장하지 않는다.

## 카메라와 성능

```powershell
$g = "$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64_console.exe"
& $g --path . --disable-vsync --resolution 1600x900 -- "--bench=$PWD/qa/repeat.csv"
& $g --path . --disable-vsync --resolution 1600x900 -- "--tour-shots=$PWD/qa/walk-repeat"
& $g --path . --script res://tools/film.gd --write-movie research/walk.avi --fixed-fps 24 --disable-vsync
& $py tools/encode.py research/walk.avi build/Mangpo-Walk.mp4
```

첫 번째 벤치마크는 이동 시점 네 곳에서 각 28프레임 대기 후 100프레임을 잰다. 자동 시점 촬영과 달리 PNG 저장은 포함하지 않는다. 영화 녹화에는 Godot의 고정 시계를 사용해 실제 F6 보행 카메라를 따라간다. 인코더는 첫 반사 프로브가 안정되는 18프레임을 빼고 음향 없이 H.264 MP4로 묶는다. 원본 영상의 시점별 관찰이 필요할 때만 `tools/observations.py`에 해당 파일의 로컬 경로를 전달한다.

## 이동 동작 재현

```powershell
./tools/build.ps1
& $g --path . --disable-vsync --resolution 1600x900 -- "--movement-shots=$PWD/qa/run-repeat"
& $g --path . --disable-vsync --resolution 1600x900 --write-movie research/tuning.avi --fixed-fps 30 -- --movement
& $py tools/encode_motion.py research/tuning.avi build/Mangpo-Motion.mp4
& $g --path . --resolution 1120x630 --script res://tools/pose_capture.gd -- "$PWD/qa/repeat-gait"
& $g --path . --resolution 1600x900 --script res://tools/panel_test.gd -- "$PWD/qa/repeat-panel"
```

[관절 촬영](pose_capture.gd)은 초당 60번 관절 좌표를 기록하며 선택한 164프레임을 저장한다. [입력 검사](panel_test.gd)는 실제 키·마우스 이벤트를 보내고 임시 설정 파일로 저장·복원을 확인한다. 녹화와 검사에는 기존 사용자 설정을 적용하지 않는다.

[입력 순서](../station/motion_preview.gd)는 승강장 전진, 아래를 보며 달리기, 개찰구, 계단 상승, 5번 출구 하강으로 구성된다. 매 프레임 실제 조작과 같은 drive 함수를 호출한다. 스틸 촬영 모드에서만 계단 발밑을 더 살펴본다. 영상 변환에는 PyAV와 NumPy를 사용한다. 발소리는 sfx 폴더에 44.1 kHz 스테레오 PCM WAV로 포함했다. 원본을 다시 편집할 때만 ElevenLabs 생성 ID를 파일 이름으로 한 모노 44.1 kHz 16비트 WAV를 준비한 후 `tools/foley.py <원본 폴더>`를 실행한다. WAV의 `.import` 설정은 무압축 PCM을 유지한다. 첫 18프레임과 대응하는 오디오 구간을 함께 제거한 뒤 전체 영상과 오디오 길이, 최대 음량, 타임스탬프를 검사한다.
