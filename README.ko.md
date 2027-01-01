# AERORUSH 스틱 로그 — EdgeTX 스틱 녹화와 영상 합성

[English](README.md) · **AERORUSH FPV** (천안 · 아산 FPV 드론 팀)

EdgeTX 조종기에서 스틱 움직임을 녹화하고, 조종기에서 다시 보고, 비행 영상 위에 올립니다.
컬러 조종기와 RadioMaster Pocket, Boxer 같은 흑백 조종기를 모두 지원합니다.
Lua 스크립트와 오프라인 HTML 한 장이 전부입니다. **펌웨어를 바꾸지 않고, 영상을 어디에도 올리지 않습니다.**

| 기록 목록 | 리플레이 | 라이브 |
|---|---|---|
| <img src="docs/radio-flights.png" width="270" alt="날짜, 시간, 하이라이트 깃발, 삭제 버튼이 있는 기록 목록"> | <img src="docs/radio-replay.png" width="270" alt="잔상과 하이라이트 표시가 있는 스틱 리플레이"> | <img src="docs/radio-live.png" width="270" alt="잔상이 있는 라이브 화면"> |

<img src="docs/video-tool.png" width="840" alt="영상 위에 스틱을 올리는 도구">

<img src="docs/radio-bw.png" width="640" alt="흑백 버전: 목록, 리플레이, 설정">

*조종기 화면은 EdgeTX 시뮬레이터에서 가상 기록으로 찍었고, 영상 배경도 만든 것입니다.*

## 기능

**조종기**
- 스위치를 켠 동안 두 스틱을 녹화합니다. 시동 스위치에 걸면 편합니다. 텔레메트리가 있으면 링크, 배터리, 고도, 속도도 남깁니다.
- 잔상이 따라오는 리플레이, 비행 리포트, 하이라이트 버튼, 기록 삭제
- 흑백 조종기는 녹화, 하이라이트, 목록, 삭제, 리플레이, 라이브를 지원합니다. 리포트, 위젯, 새, 흐려지는 잔상은 컬러 전용입니다.
- 상단 줄부터 전체 화면까지 쓰는 위젯, 비행시간에 따라 자라는 새

**컴퓨터** (`AeroRush_Stick_Video.html`, 크롬이나 엣지)
- 영상 위에 스틱을 올려 MP4로 저장하거나, 스틱만 투명 WebM으로 저장합니다.
- **자동으로 맞추기:** 영상의 움직임과 스틱을 비교해 싱크를 맞춥니다. 확실하지 않으면 바꾸지 않고 알려줍니다.
- 하이라이트마다 앞뒤를 잘라 영상으로 만듭니다.

## 설치와 사용법

**[내 조종기에 맞는 파일 고르기](docs/CHOOSE.ko.md)** — 화면에 맞는 것 하나만 받으세요. 이름을 누르면 바로 내려받습니다. EdgeTX 2.9 이상이 필요합니다.

| 내 조종기 화면 | 받을 파일 |
|---|---|
| 컬러 (Jumper T22, RadioMaster TX16S 등) | **[AeroRush_Stick_Log_COLOR.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_COLOR.zip)** |
| 흑백 (RadioMaster Pocket, Boxer, Zorro 등) | **[AeroRush_Stick_Log_BW.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_BW.zip)** |

받은 뒤에는 설명서를 따라 하세요: **[컬러 조종기](docs/MANUAL.ko.md)** · **[흑백 조종기](docs/MANUAL-BW.ko.md)**

> ⚠️ **스위치는 프로펠러를 빼고 정하세요.** GPS Rescue처럼 이미 다른 기능이 있는 스위치를 고르면 녹화할 때 그 기능도 함께 작동합니다. 시동 스위치를 추천합니다.

## 확인한 범위

| | |
|---|---|
| Jumper T22, EdgeTX 2.12.6 | 실제 조종기에서 녹화, 리플레이, 설정을 써봤습니다. 아직 짧은 책상 위 기록뿐이고 **긴 비행은 확인 전입니다** |
| RadioMaster TX16S, TX16S MK3 | 시뮬레이터에서만 확인 |
| EdgeTX 3.x 개발판 | 시뮬레이터에서만 확인 (v0.5) |
| RadioMaster Pocket, EdgeTX 2.10 초기 빌드 | 실제 조종기로 책상 위에서 녹화해 봤습니다. **비행은 확인 전입니다** |
| RadioMaster Pocket, Boxer, EdgeTX 2.12.6 | 시뮬레이터에서만 확인 |
| 화면 크기가 같은 다른 EdgeTX 조종기 | 호환될 것으로 보며, 알려진 문제는 없습니다 (직접 시험하지는 않았습니다) |

자동 싱크는 실내 FPV 비행 하나로 맞춘 것입니다. 비행기나 야외 기체에서 써보신 결과를 Issues에 남겨 주세요.

## 라이선스

[GPL-3.0](LICENSE). 영상 처리는 [Mediabunny](https://github.com/Vanilagy/mediabunny)(MPL-2.0)를 씁니다. 취미로 만든 것이라 보증은 없습니다. 비행 전에 지상에서 먼저 확인하세요.
