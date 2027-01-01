# Which file for my radio?

[한국어](CHOOSE.ko.md)

## 1. Look at the screen

| Your screen | Download | Copy to the radio |
|---|---|---|
| **Color** | [AeroRush_Stick_Log_COLOR.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_COLOR.zip) | `SCRIPTS` and `WIDGETS` from inside `sdcard-color` |
| **Black and white** | [AeroRush_Stick_Log_BW.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_BW.zip) | `SCRIPTS` from inside `sdcard-bw` |

Do not install both. The video tool `AeroRush_Stick_Video.html` is the same in both.

## 2. Or find your model

| Maker | COLOR | BW |
|---|---|---|
| RadioMaster | TX16S, TX16S MK3, TX15 | Pocket, Boxer, Zorro, TX12, TX12 MK2, GX12 |
| Jumper | T22, T15, T15 Pro, T16, T18 | T-Lite, T-Pro, T-Pro V2, T-Pro S, T12, T12 Max, T14, T20, T20 V2, Bumblebee |
| FrSky | X10, X10 Express, X12S | X7, X7 ACCESS, X9 Lite, X-Lite, X9D, X9D+, X9E |
| FlySky | NV14, EL18, PL18 | — |
| BETAFPV, iFlight | — | LiteRadio 3 Pro, Commando 8 |

Not in the table? Go by the screen.

They all run EdgeTX, so **radios with the same screen size are expected to be compatible.** There are no known issues at this time. These were checked by us; with any other radio, make one test recording on the bench first.

| Tested | Radios |
|---|---|
| Recording works on the real radio | Jumper T22, RadioMaster Pocket |
| Simulator only | RadioMaster TX16S, TX16S MK3, Boxer |

## 3. EdgeTX version

**EdgeTX 2.9 or newer** is needed. OpenTX and EdgeTX 2.8 or older are not supported.

## 4. What is different

| | Color | Black and white |
|---|:---:|:---:|
| Recording, highlight button | ✅ | ✅ |
| Flight list, replay, delete, live view | ✅ | ✅ |
| Sticks on your video (computer) | ✅ | ✅ |
| Fading trails, flight report, widget, mascot | ✅ | — |
| Recording while the tool is open | ✅ goes on | ❌ pauses |
| After choosing the switch | turn the radio off and on | leave the tool |

## 5. Choose the switch

> ⚠️ Do this **with the propellers off** or the aircraft unpowered.

- **Record:** a switch that stays where you put it. The arm switch is a good choice.
- **Highlight:** a button that springs back.
- Do not record with a button that springs back: it only records while you hold it. On the Pocket this is usually SE.
- Avoid switches that already do something, such as GPS Rescue. They keep doing it.

## 6. Problems

| What happens | Check |
|---|---|
| **AERORUSH Sticks** is missing in TOOLS | `SCRIPTS` must be at the top of the storage, not inside `sdcard-...` |
| The tool shows an error | The right version for your screen? EdgeTX 2.9 or newer? |
| Start tone, but no recording | Copy v0.8.1 or newer over it and open the tool once |
| One short low beep at the end | Under 2 seconds, so it was not kept |
| Two low beeps | Writing failed. Check the free space |
