# 망포역 프로젝트 에셋 기록

청계산입구역과 강남역의 [신분당선 역 안내도 및 주변 지도](REFERENCES.md#stationlab-역-샘플의-기준)는 층별 구조, 출구 위치와 방향을 조사하는 데만 사용했다. 이미지, 로고, 노선도와 지도 타일은 배포물에 포함하지 않았다. 샘플의 도형과 환승 게이트, 정지 표시, 안내 문구는 프로젝트의 GDScript로 제작했다. 망포역과 열차 등 공용 모델은 아래 기존 기록을 따른다.

편집 맵용 출구판은 [Godot 생성 코드](tools/wayfinding_atlas.gd)로 직접 그린 화살표와 원, 시스템 글꼴로 렌더링한 숫자와 한·영 문구를 [한 장의 이미지](editor/exit_glyphs.png)에 배치했다. 한글에는 맑은 고딕, 영문과 숫자에는 Arial을 지정했다. 글꼴 파일과 역 사진은 포함하지 않았다. [설계 기준](REFERENCES.md)은 높이 설정에 참고했다.

StationLab의 로고, 도구 아이콘, 격자와 편집용 3D 모형은 이 프로젝트에서 직접 제작했다. [편집기 참고 자료](REFERENCES.md)는 조작과 화면 구성을 조사하는 데 사용했다. 해당 제품의 아이콘이나 화면 이미지는 배포물에 포함하지 않았다. 플레이 테스트에서 사용하는 기존 망포역 열차·개찰구·캐릭터·재질·소리는 아래의 프로젝트 에셋 기록을 따른다.

| 대상 | 출처 · 용도 |
|---|---|
| surfaces/terrazzo_tiles, asphalt_02, pavement_02 | 원 프로젝트 99bfba1의 art/surfaces에서 추출. [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles), [Asphalt 02](https://polyhaven.com/a/asphalt_02), [Pavement 02](https://polyhaven.com/a/pavement_02). 각각 지하 연마석, 차도, 보도. 화강암 외관은 석재 샘플과 자체 잡음, 줄눈 및 반사 셰이더로 조합했다. |
| city/leaves.jpg와 road/sky.hdr | 같은 원 프로젝트의 [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree), [Kloofendal partly cloudy](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky). 나뭇잎 텍스처와 하늘. 위 Poly Haven 자산은 [CC0](https://polyhaven.com/license). |
| road 폴더의 승용차·이륜차 | 99bfba1의 docs/ART.md에 CC0로 기재된 [Mint 차량](https://mint.gg/free-3d-models/collection/cars/realistic) 중 black-sedan-car, silver-sedan-car, white-crossover-suv, modern-commuter-scooter 및 부속 맵. 원본 경로와 기존 출처 기록을 보존했다. |
| PSD, 가구, 개찰구, 편의시설, 건물과 출구 | tools의 Blender Python 및 GDScript로 새로 설계. 상호와 상품, 홍보물, 전광판 내용은 설명용 자체 예시다. 현장 광고나 실제 상점 운영 정보와 구분한다. |
| 안내판과 인쇄물 | Pillow로 직접 조판한 래스터 이미지. 생성 시 설치된 Windows 맑은 고딕을 이용했으며 폰트 파일은 포함하지 않았다. 역명과 영문 운영사 표기는 장소 식별을 위한 것이며 공식 발행물이나 운영기관의 인증이 아니다. |
| 노선 순서 참고 | [시간표](https://trovia.kr/수인분당선-시간표/station/cheongnyangni/) 및 [역 목록](https://www.wheretrain.com/line/11)을 비교해 독자적인 안내도를 그렸다. |

사용자 촬영본은 프로젝트 상위 폴더 원래 위치에 두었다. 연구용 정지 프레임, 제3자 사진, 보고서와 사이트 사본은 research 아래의 로컬 검수 자료이며 버전 관리·게임 내보내기에 포함하지 않는다. DWG는 사용하지 않았다. 출처별 사용 범위는 REFERENCES.md를 참고한다. 이 기록은 상용 출시 시 필요한 표장·권리 검토를 대신하지 않는다.


비교용으로 복사한 surfaces/granite_tile_02 파일은 [Granite Tile 02](https://polyhaven.com/a/granite_tile_02) CC0이며 실행 빌드에서 제외한다. 개인 촬영본의 음성·영상과 역내 실제 이용객의 모습도 실행 파일에서 제외했다.

## 플레이어와 발소리

[평상복·맨손·신발 생성기](tools/runner.py)로 [3D 모델](runner/kit.glb)을 제작했다. [직물 셰이더](runner/cloth.gdshader)와 [동작 계산](station/runner_body.gd)은 프로젝트 자체 코드다. [발소리 재생기](station/footsteps.gd)는 [ElevenLabs 공식 MCP](https://elevenlabs.io/docs/eleven-api/resources/mcp-server)의 Sound Effects v3로 생성한 소리를 쓴다. 타일 걷기·달리기, 도약, 착지, 금속 발판, 실외 보도에 사용한 원본은 총 8개다. [편집 도구](tools/foley.py)에서 발걸음별로 나눠 음량을 맞추고 좌우 음량 차이와 짧은 반사를 더했다. [목록](sfx/manifest.json)에 각 WAV의 생성 ID와 편집 구간을 기록했다. 실제 망포역이나 다른 게임에서 추출한 소리는 없다. 이전 move2·move3 회차 소스에 있는 절차적 합성음은 임시 검수용이다. [최신 동작 영상](build/Mangpo-Motion.mp4)은 개발판의 화면과 게임 내 소리다.

## 망포역 사거리와 전동차

- 지도 데이터 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). 출구 위치 데이터는 [좌표 및 재현 코드](tools/station_map.py)와 [위치도](qa/exits.html)에 표시했다.
- 실차 외관·객실 사진은 [관찰 출처](REFERENCES.md)에 기록했다. 사진 파일이나 잘라낸 화상을 모델·텍스처·배포 파일로 쓰지 않았다. 차량, 안전문, 안내판과 차내 광고는 직접 제작했다. KORAIL 명칭과 차량 표기는 실차 식별을 위한 것이며 한국철도공사와의 제휴나 공식 자료를 뜻하지 않는다.
- 사용자 영상, 원본 지도 영역 데이터, 게임 외부 상용 모션 클립은 프로젝트 압축본에서 제외한다.
