# 망포역 조사 기록

## StationLab 역 샘플의 기준

[샘플 생성 코드](editor/samples.gd)에서 규모는 역을 편집할 때 다루게 되는 층과 동선의 복잡도에 따라 나눴다. 출구 방향과 분기 형태는 공개 안내도와 주변 지도를 참고했다. 수치가 확인된 승강장 폭과 길이를 제외한 통로 길이, 층간 높이, 계단 경사, 개찰구·기둥·점포의 개수와 위치는 플레이와 편집을 위한 추정값이다.

| 샘플 | 참고 자료 | 게임에 반영한 구조 |
|---|---|---|
| 소형 · 청계산입구역 | [신분당선 역 정보](https://www.shinbundang.co.kr/dxline/dxline6_1.jsp?st_cd=SB007) · [공식 안내도](https://www.shinbundang.co.kr/images/sub/guide/map_img04.jpg) | B3 상대식 승강장 일반부 폭 7.25m, B1 대합실과 청계산로 양쪽 1·2번 출구를 반영했다. 계단 중간에서 방향이 꺾인다. 승강장 길이는 게임에서 168m로 잡았다. |
| 중형 · 망포역 | [기존 현장 조사](#직접-확인한-사항) · [출구 좌표](station/access.gd) · [철도도감 망포역](https://k-raildex.com/stations/stn-mangpo/) | 기존 StationLab 망포역의 B2 승강장, B1 대합실, 단차가 있는 4~7번 지하보도와 총 8개 출구를 유지한다. 실제 4개 선로 전체를 그리지 않고 원래 게임에서 걷던 승강장과 열차 범위를 쓴다. |
| 대형 · 강남역 | [신분당선 역 정보](https://www.shinbundang.co.kr/dxline/dxline6_1.jsp?st_cd=SB004) · [공식 안내도](https://www.shinbundang.co.kr/images/sub/guide/map_img.jpg) | 신분당선을 기준으로 B4 상대식 승강장(폭 8.95m, 길이 172.5m), B3 대합실, B1 지하상가를 연결한다. 강남역사거리 쪽의 1·2·7~12번과 남쪽의 3~6번 출구를 유지한다. |

강남역에서는 게임 규칙에 따라 B3의 2호선 환승 게이트를 통행 종료 지점으로 썼다. 그 뒤의 환승 통로와 2호선 승강장·열차는 생략했다. 실제 역의 통행 제한을 나타내지 않는다. 두 신분당선 샘플에서 열차 외형과 길이는 기존 게임의 정차 차량을 재사용한다. [세 역 예시 도시](maps/StationLab-City.station)의 지상 도로는 세 샘플의 배치와 회전을 시연하도록 만든 가상의 연결로다. 실제 역 사이의 거리와 방위는 재현하지 않았다.

## StationLab 편집 화면

- 공간 탐색과 속성 편집을 분리하기 위해 왼쪽에 도구와 층 목록, 오른쪽에 속성과 검색 가능한 배치 목록을 배치했다. [Pathfinder Navigation View](https://www.thunderheadeng.com/docs/2026-1/pathfinder/user-interface/navigation-view/) · [TrenchBroom 사용자 설명서](https://trenchbroom.github.io/manual/latest/index.html)
- 마우스로 대략적인 길이를 그린 뒤 수치로 조정할 수 있게 했다. [SketchUp Measurements Box](https://help.sketchup.com/en/using-measurements-box)
- 인도와 차도는 구간의 시작점과 끝점을 정해 이어 그리도록 설계했다. [CityEngine 거리 그리기](https://doc.arcgis.com/en/cityengine/latest/help/street-creation-polygonal-street.htm)

망포역 기본 맵은 기존 게임의 좌표와 치수를 편집 단위로 나눠 구성했다. 아래의 현장 조사와 설계상 가정이 적용된다.

## 편집 맵 플레이의 높이와 방향 안내

[서울시 지하철 주요설계기준](https://news.seoul.go.kr/citybuild/archives/200621)은 승강장·대합실 바닥에서 천장 마감까지 3.0m 이상을 제시한다. [철도 구조물 설계 자료의 정거장 내공치수 항목](https://www.codil.or.kr/filebank/construction/DC/CIGCDC710008/CIGCDC710008.pdf#page=181)에 나온 4.5m는 설비 공간을 포함한 구조물 안쪽 높이 기준이다. 위 두 자료는 높이의 기준점을 구분하는 데 사용했다.

망포역의 마감 천장 실측치는 확인하지 못했다. 편집 맵에서는 기존 3.28m보다 시야가 트이도록 승강장 4.20m, 대합실·연결 통로 3.90m로 설정했다. 승강장부터 대합실까지 바닥 높이 차 5.4m, 지하보도 단차 1.2m와 계단 기울기는 유지했다. 지하보도에서 지상까지의 4.20m 안에 3.90m 천장과 0.21m 바닥판이 들어간다. 기존 게임의 원본 망포역에는 이 변경이 적용되지 않는다.

[출구 안내](editor/wayfinding.gd)는 맵을 불러올 때 걷는 바닥을 기본 0.5m 간격으로 표본화하고 벽·기둥·개찰구 기기와 계단 개구부를 제외한 뒤 연결된 단차를 잇는다. 표지판은 이 경로의 다음 진행 방향을 표시한다. 특수한 배치나 아주 좁은 틈에서는 실제 이동 가능 영역과 차이가 있을 수 있다. 안내는 게임용이며 실제 역의 표지판 위치나 길찾기 자료로 쓸 수 없다.

## 직접 확인한 사항

| 근거 | 확인한 범위 |
|---|---|
| [국가철도공단 준공도면 15115437](https://www.data.go.kr/data/15115437/fileData.do) | 포털에서 2023년 실내공간정보 구축용 DWG의 존재와 제3자 권리 포함, 공공누리 제4유형 표시를 확인했다. 도면 내용이나 실측 치수를 검증하지 않았다. 원본과 변환본은 프로젝트에 넣지 않는다. |
| [역 구조 15041151](https://www.data.go.kr/data/15041151/fileData.do) · [승강장 15041188](https://www.data.go.kr/data/15041188/fileData.do) | 면적과 층, 상하행, 스크린도어 등에 관한 데이터셋 정의 확인. 개별 원본 행을 직접 읽은 것으로 간주하지 않는다. |
| [철도도감 망포역](https://k-raildex.com/stations/stn-mangpo/) · [리브레 위키](https://librewiki.net/wiki/망포역) | 공단 자료를 인용한 2차 자료. K241, 영통–망포–매탄권선, 지하 2층 2면 4선, 하행 1·2번과 상행 3·4번, 안전문과 유료구역 분리. 4~7번은 기존 지하보도 활용으로 서술된다. |
| [수원시 도서관](https://www.suwonlib.go.kr/mpgb/html/01_guide/guide08.asp) · [수원시 보도자료](https://www.suwon.go.kr/web/board/BD_board.view.do?bbsCd=1043&seq=20261113121017440) | 책나루는 지하 1층 타는 곳 3·4번 입구다. 지상 출구 번호와 구분했다. |
| [시설 안내](https://train.moneydog.co.kr/stations/mangpo) · [편의시설 정리](https://subway.mustarddata.com/station/mangpo/facilities/) | 2차 자료에서 1·8번 방면 개찰구 밖 부스 옆 화장실과 2·3번 방면 남쪽 발매기실 언급을 확인했다. |
| [Commons C03](https://commons.wikimedia.org/wiki/File:K241_Mangpo_Platform_for_Wangsimni.JPG) · [C06](https://commons.wikimedia.org/wiki/File:K241_Mangpo02.JPG) | 원본 EXIF 날짜 2012-12-01. 문마다 짧은 황색 점형 포장, 삼각형, 연속 등기구, 사각 매입등, 둥근 공조구, 흰 패널 기둥, 검은 하부, 두 종류의 바닥 반사. |
| [Commons C04](https://commons.wikimedia.org/wiki/File:K241_Mangpo.jpg) · [C00](https://commons.wikimedia.org/wiki/File:K241_Mangpo_01.jpg) | 두 인접역이 모두 표시된 노란 곡면 역명판과 작은 고정점, 청색 상판 개찰기, 녹색 유리와 바닥 유도선. |
| [팥알의 개통일 기록 P00~05](https://pat.im/984) | 파란 3번 방향판, 유리 비상문 띠, 푸른 계단실, 목재 벤치 단면, 개찰구. 종점 시절의 빈 역명은 사용하지 않는다. |
| [2022년 촬영으로 소개된 영상](https://www.youtube.com/watch?v=3a005n8PFKI) · [사용자 제공 영상](https://www.youtube.com/watch?v=KaB-7uhGpIw) | 공개 썸네일에서 각각 검은 문 번호와 반사, 터널 측 배관만 확인했다. 본편은 분석하지 못했다. 사용자와 협의해 확보한 사진으로 진행한다. |

## 사진 간 비교로 추정한 사항

C03·C06·P02에서 문틀과 사람의 상대 높이, 조명/패널 반복, 기둥 폭과 바닥 이음을 비교했다. 금속은 헤어라인 마감, 바닥은 밝은 연마 석재, 기둥은 유광 도장 패널로 해석했다. 색과 광택은 사진 노출에 따라 달라진다. 계단실과 출구 시설의 현재 마감은 별도 확인 대상이다.

## 제작을 위해 정한 사항

좌표 원점과 부호, 4.95 m 모듈, 천장 3.18 m, 1.62 m 눈높이, 역명판 크기, 승차 번호 배치, 시설 간격과 광량은 게임용 설계값이다. 공사도면 좌표가 아니다. 노선도·출구의 세부 배치, 광고와 전광판 표시 내용도 실시간 운영 정보 또는 현장 실측으로 해석하지 않는다.


## 사용자 촬영본과 추가 자료를 반영한 보완 조사

사용자가 직접 제공한 상위 폴더의 `망포역5번출구부터승강장.mp4`를 동선과 현재 마감의 우선 자료로 사용했다. 약 89초, 1080×2336, 30 fps다. 앞에 적은 유튜브 링크 두 개와 별개다. 촬영 일시는 추정하지 않았다. 아래 V 번호는 관찰 시점의 초 단위 번호다. 같은 파일에서 `tools/observations.py`로 로컬 관찰 프레임을 다시 만들 수 있다.

| 구간 | 영상에서 관찰한 것 | 모델에 옮긴 방법과 불확실한 부분 |
|---|---|---|
| V00–09 | 5번 내리막의 흰 벽, 검은 걸레받이, 이중 난간, 계단 코 금속, 매트와 맞은편 경사면, 발광 광고 | 4·5번 사이 공간과 4번 옆 경사면에 반영했다. 계단 수, 구배, 부착물과 광고 내용은 설계했다. |
| V10–17 | 타는 곳 표지, 중앙 문설주와 청색 띠가 있는 유리문, 다시 내려가는 계단과 가운데 난간 | 양쪽 통과부와 단차를 구현했다. 5번에서 유리문으로 꺾이는 각도와 길이는 영상과 다르다. 실제보다 길어 보이는 직선 지하보도가 있다. |
| V18–31 | 주황색 광고 기둥과 유도 블록, 책나루 옆 벤치, 파란 개찰기와 단말기, 타는 곳·화장실 표지, 붉은 소화전 | 책나루와 3·4번 탑승구의 관계를 우선했다. 개찰기 간격, 일련번호, 대합실 양 끝의 배치는 설계했다. |
| V32–48 | 연청색 패널과 검은 기단, 녹색 유리, 쌍 에스컬레이터, 경사등, 상단 안전표시와 아래쪽 4번 표지 | 두 섬에 같은 구조를 적용했다. 반대편 구조와 운행 방향은 미확인이다. |
| V49–67 | 안전문의 가로 부재, 패킹과 비상문, 띠·문 번호·발광 표시, 짧은 황색 포장, 설비함 | 창틀 폭, 유리 반사와 점자블록 비교에 사용했다. 개별 스티커와 광고는 새로 제작했다. |
| V68–88 | 원형 기둥의 흰색·연청색 마감과 검은 하부, 천장 카메라·모니터·전광판과 피난구 표시 | 천장 설비와 푸른 기둥을 보완했다. 정확한 장비의 개수와 모든 배치는 미확인이다. |

[수원시정연구원 보고서 부록 117~119쪽, PDF 137~139쪽](https://www.suwon.re.kr/data/file/research_reports/3535263116_3g4rIhkW_419390ac30e3aeb9fa3773b5cc2d52a31ead0bd7.pdf#page=137)의 1~8번 현장 사진에서 캐노피, 수직 역명 기둥, 보도 포장, 자전거 및 도로변 소품의 외관을 대조했다. [경기일보의 개통 전 보도](https://www.kyeonggi.com/article/201211280484068)는 기존 지하보도 연결의 보조 근거다. 주변 필지와 실제 영업 상호를 복원한 자료로 쓰지 않았다.

## 치수와 동선의 신뢰 범위

두 섬 중심 간격 16.92 m, 모델의 승강장 길이 118.8 m, 각 층 높이 0 / 5.4 / 6.6 / 10.8 m, 출구 폭과 길이, 에스컬레이터가 달린 1·8번과 7번의 바퀴 홈, 모든 보도 좌표와 도로 단면은 제작 가정이다. 영상 범위 밖에 있는 대합실 양쪽의 유료 경계, 타는 곳 1·2쪽의 좌우 관계와 연결 통로, 엘리베이터 위치는 추가 현장 확인이 필요하다. 길찾기나 접근성 판단에 이 배치를 사용하지 않는다.

## 1인칭 이동 설계에 참고한 게임

- [EA, Mirror’s Edge Catalyst의 기본 이동](https://www.ea.com/amp/news/movement-in-mirrors-edge-catalyst-the-basics)과 [1인칭에서의 동작 연결](https://www.ea.com/amp/news/fluidity-of-movement-and-combat-in-first-person-gameplay)에서 전진과 점프를 이어 가는 방식을 참고했다. 망포역에서는 달리며 뛰어올라도 수평 속도가 이어진다.
- [Techland, Dying Light 2의 1.11 업데이트](https://outpost.dyinglightgame.com/news/update-1-11)에서 점프와 착지의 표현, 달릴 때 시점 흔들림 조절을 참고했다. 망포역에서는 착지 속도로 무릎이 굽혀지는 깊이를 정하고 M으로 시점 효과를 줄인다.
- [Activision, Black Ops 6의 이동 시스템](https://www.callofduty.com/blog/2024/08/call-of-duty-next-black-ops-6-reveal-global-systems-key-innovations-announcement)에서 옆과 뒤를 포함하는 질주 조작을 참고했다. 망포역에서는 시선을 유지한 채 옆으로 달릴 수 있고 뒤로 달릴 때 최고 속도가 낮아진다.

공개 설명에서 동작의 연결과 조작 원칙을 검토했다. 게임별 프레임이나 관절 각도를 실측한 자료는 없다. 모델 치수, 가속도, 보폭, 도약 높이, 카메라 곡선은 이 프로젝트에서 정한 값이다.

## 팔과 다리의 움직임을 다듬을 때 참고한 개발 자료

- [Ubisoft La Forge의 Far Cry 6 캐릭터 애니메이션 설명](https://news.ubisoft.com/en-gb/article/27176jslYNMPt7vBfCaRQ1/far-cry-6-how-ai-helped-animate-yaras-hero)에서 전환 전후의 자세와 의도한 방향을 함께 고려하는 원칙을 참고했다. 망포역에서는 발 구름 주기를 유지하면서 어깨와 아래팔의 회전 시점을 다르게 잡고, 착지 때 손목 속도가 갑자기 뒤집히던 현상을 없앴다.
- [Naughty Dog의 The Last of Us Part II GDC 발표 자료](https://media.gdcvault.com/GDC%2B2021/Motion_Matching_In_TLOU2.pdf#page=49) 중 발 디딤과 보폭 전환을 다룬 부분을 참고했다. 망포역에서는 발을 딛는 동안 발이 몸에 대해 뒤로 움직이는 속도를 실제 이동 속도에 맞추고, 회수 곡선이 접지 구간으로 이어지도록 보정했다.
- [Battlefield 6의 동작 전환과 착지 업데이트](https://www.ea.com/games/battlefield/battlefield-6/news/battlefield-6-update-notes-1-0-1-0)에서 착지 후 시점 안정과 자세 회복을 검수 항목으로 골랐다.

위 설명은 동작을 설계하고 검수하는 기준으로 썼다. 이 프로젝트는 직접 만든 관절 궤적과 역운동학을 쓴다. 외부 모션 데이터베이스나 상용 게임의 모델·애니메이션 클립을 포함하지 않는다.

## 정차 차량과 객실

기준은 분당선 351×34 편성이다. 2013년과 2015년에 촬영한 같은 편성의 자료를 함께 보았다. 노선명과 안내에는 현재 수인분당선 명칭을 적용했다. 현재 운행 중인 특정 차량의 모든 내장과 도장이 이 상태라고 단정하지 않는다.

- [죽전역을 떠나는 351×34, Mtattrain, 2013](https://commons.wikimedia.org/wiki/File:Korail_Bundang_Line_train_leaving_Jukjeon.JPG)에서 세로로 긴 검은 유리, 노란 띠와 청색 곡선, 등화와 연결기, 측창 간격을 관찰했다.
- [351×34 객실, Minseong Kim, 2015](https://commons.wikimedia.org/wiki/File:Korail_351X34_Interior.jpg)에서 파란색 장의자와 끝단 배려석, 선반, 노란색과 흰색 고리 손잡이, 두 줄 조명, 중앙 환기구와 안내장치의 관계를 확인했다.
- [35132 운전실 측면](https://commons.wikimedia.org/wiki/File:Korail_35132.jpg)과 [351000호대 3세대 전면](https://commons.wikimedia.org/wiki/File:Korail_Class_351000_EMU_3rd_batch.jpg)에서 비상문, 전면부 패킹·램프와 하부 기기를 보완했다.
- 게임에서는 기존 PSD 간격 4.95 m에 맞춰 편성 길이 118.8 m, 차체 폭 3.12 m를 설정했다. 노선도는 주요 역만 골라 그렸다. 왕십리 방면과 열차번호 K6028, 광고·연결부와 운전실 내부는 게임용 표현이다. 망포역에서 사용자가 촬영한 안전문은 닫혀 있어 실제 열차와 승강장 간격은 확인되지 않았다.
- 달리기는 위에 정리한 [Far Cry 6 개발 인터뷰](https://news.ubisoft.com/en-gb/article/27176jslYNMPt7vBfCaRQ1/far-cry-6-how-ai-helped-animate-yaras-hero)의 입력 의도와 전후 자세 연속성, [GDC의 절차적 자세 제어 발표](https://gdcvault.com/play/1022984/IK-Rig-Procedural-Pose)를 참고했다. 팔의 각도와 운동 범위는 이 캐릭터에서 조정한 값이다.

## 덕영대로와 영통로의 교차로

[OpenStreetMap 망포역 일대](https://www.openstreetmap.org/#map=17/37.24585/127.05755)의 [망포역 노드](https://www.openstreetmap.org/node/452388446)와 지하철 출구 노드 8개를 확인했다. © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) · ODbL. 도로의 분리된 방향별 중심선과 교차 방향을 참조하고 지상 차도는 축에 맞춰 단순화했다. [위치 확인 코드](tools/station_map.py)와 [게임 위치도](qa/exits.html)에 재현 가능한 좌표를 담았다.

| 출구 | 지도 위도, 경도 | 지상 중심 X, Z (m) |
|---|---|---|
| [1](https://www.openstreetmap.org/node/2642116414) | 37.2455000, 127.0587152 | 30.9, −109.0 |
| [2](https://www.openstreetmap.org/node/2642115410) | 37.2454461, 127.0569850 | 29.9, 43.4 |
| [3](https://www.openstreetmap.org/node/2642115027) | 37.2454123, 127.0563297 | 30.9, 103.3 |
| [4](https://www.openstreetmap.org/node/2642114045) | 37.2459819, 127.0562611 | −32.6, 106.5 |
| [5](https://www.openstreetmap.org/node/2642109647) | 37.2462068, 127.0568189 | −55.3, 55.9 |
| [6](https://www.openstreetmap.org/node/2642112372) | 37.2462132, 127.0571193 | −54.7, 29.2 |
| [7](https://www.openstreetmap.org/node/2642112897) | 37.2460108, 127.0576262 | −30.2, −14.7 |
| [8](https://www.openstreetmap.org/node/2642118895) | 37.2460520, 127.0591916 | −28.4, −153.8 |

출구의 지상 끝점을 기준으로 평면 회전과 평행이동을 맞춘 잔차의 RMS는 0.525 m이고 최대는 2번에서 1.306 m다. 이 수치는 두 좌표 목록의 상대 배치를 비교한다. 도로 경사와 폭, 차로 수, 상점, 가로수, 정류장, 출구 방향과 지하 연결 통로의 정확도까지 나타내지는 않는다. 5번 계단의 난간, 회색 매트, 황색 안전구역 표지와 통로 마감은 사용자 영상 V03·V08·V09·V11을 참고했다.
