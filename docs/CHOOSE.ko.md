# 내 조종기에는 어떤 파일? — 기기별 선택 안내

[English](CHOOSE.md)

## 1. 화면을 보고 고르세요

| 내 조종기 화면 | 받을 파일 | 복사할 폴더 | 설명서 |
|---|---|---|---|
| **컬러 화면** | [AeroRush_Stick_Log_COLOR.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_COLOR.zip) | `sdcard-color` 안의 `SCRIPTS`, `WIDGETS` | [컬러 설명서](MANUAL.ko.md) |
| **흑백 화면** | [AeroRush_Stick_Log_BW.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_BW.zip) | `sdcard-bw` 안의 `SCRIPTS` | [흑백 설명서](MANUAL-BW.ko.md) |

두 가지를 같이 넣지 마세요. 영상 만드는 도구 `AeroRush_Stick_Video.html` 은 두 파일에 똑같이 들어 있습니다.

## 2. 기종으로 찾기

| 제조사 | 컬러용 (COLOR) | 흑백용 (BW) |
|---|---|---|
| RadioMaster | TX16S, TX16S MK3, TX15 | Pocket, Boxer, Zorro, TX12, TX12 MK2, GX12 |
| Jumper | T22, T15, T15 Pro, T16, T18 | T-Lite, T-Pro, T-Pro V2, T-Pro S, T12, T12 Max, T14, T20, T20 V2, Bumblebee |
| FrSky | X10, X10 Express, X12S | X7, X7 ACCESS, X9 Lite, X-Lite, X9D, X9D+, X9E |
| FlySky | NV14, EL18, PL18 | — |
| BETAFPV, iFlight | — | LiteRadio 3 Pro, Commando 8 |

**표에 없는 기종**은 화면만 보고 고르면 됩니다.

모두 같은 EdgeTX를 쓰기 때문에 **화면 크기가 같으면 호환될 것으로 봅니다.** 지금까지 알려진 사용 문제는 없습니다. 직접 확인한 기종은 아래와 같고, 다른 기종은 처음 한 번 책상 위에서 녹화해 보고 쓰세요.

| 확인 정도 | 기종 |
|---|---|
| 실제 조종기에서 녹화 확인 | Jumper T22, RadioMaster Pocket |
| 시뮬레이터에서만 확인 | RadioMaster TX16S, TX16S MK3, Boxer |

## 3. EdgeTX 버전 확인

**EdgeTX 2.9 이상**이 필요합니다. 조종기의 **SYS** 메뉴에 있는 버전(VERSION) 화면에서 볼 수 있습니다. OpenTX와 EdgeTX 2.8 이하는 지원하지 않습니다.

## 4. 두 버전의 차이

| 기능 | 컬러 | 흑백 |
|---|:---:|:---:|
| 스틱 녹화, 하이라이트 버튼 | ✅ | ✅ |
| 기록 목록, 리플레이, 삭제, 라이브 | ✅ | ✅ |
| PC에서 영상에 스틱 올리기 | ✅ | ✅ |
| 흐려지는 잔상, 비행 리포트, 위젯, 새 | ✅ | — |
| 앱을 열어 둔 채 녹화 | ✅ 이어짐 | ❌ 멈춤 |
| 처음 스위치를 정한 뒤 | 껐다 켜기 | 앱에서 나가기 |

## 5. 녹화 스위치 고르기

> ⚠️ **프로펠러를 빼거나 기체 배터리를 분리하고** 정하세요.

- **녹화:** 그 자리에 고정되는 스위치를 고르세요. 시동(Arm) 스위치가 편합니다.
- **하이라이트:** 눌렀다 놓으면 돌아오는 버튼이 좋습니다.
- **돌아오는 버튼은 녹화용으로 쓰지 마세요.** 누르고 있는 동안만 녹화됩니다. Pocket은 보통 SE가 이런 버튼입니다.
- GPS Rescue처럼 이미 다른 기능이 있는 스위치는 피하세요. 녹화할 때 그 기능도 함께 작동합니다.

## 6. 안 될 때

| 증상 | 확인할 것 |
|---|---|
| TOOLS에 **AERORUSH Sticks** 가 없다 | `sdcard-...` 폴더째 넣지 않았나요? 그 **안의** `SCRIPTS` 가 저장소 맨 위에 있어야 합니다 |
| 앱을 열면 오류가 난다 | 컬러용과 흑백용을 바꿔 넣지 않았는지, EdgeTX가 2.9 이상인지 확인하세요 |
| 켜는 소리만 나고 기록이 없다 | v0.8.1 이상으로 덮어쓰고 앱을 한 번 여세요 |
| 끌 때 낮은 소리가 짧게 한 번 난다 | 2초보다 짧은 녹화라 저장하지 않은 것입니다 |
| 낮은 소리가 두 번 난다 | 저장에 실패했습니다. 저장 공간을 확인하세요 |
