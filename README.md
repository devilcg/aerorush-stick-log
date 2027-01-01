# AERORUSH Stick Log — stick recorder and video overlay for EdgeTX

[한국어](README.ko.md) · by **AERORUSH FPV** (Cheonan · Asan FPV drone team)

Record your stick movement on an EdgeTX radio, replay it on the radio, and put it on your flight video.
For color radios and for black and white ones such as the RadioMaster Pocket and Boxer.
Plain Lua scripts and one offline HTML page. **No firmware change, no app to install, nothing is uploaded.**

| Flights | Replay | Live |
|---|---|---|
| <img src="docs/radio-flights.png" width="270" alt="Flight list with dates, duration, highlight flags and delete buttons"> | <img src="docs/radio-replay.png" width="270" alt="Stick replay with fading trails and a timeline with highlight marks"> | <img src="docs/radio-live.png" width="270" alt="Live stick view with fading trails"> |

<img src="docs/video-tool.png" width="840" alt="Video tool: sticks over a video, highlight list and sync graph">

<img src="docs/radio-bw.png" width="640" alt="Black and white version: flight list, replay and setup">

*Radio screenshots come from the EdgeTX simulator with made-up flights; the video background is generated.*

## What it does

**On the radio**
- Records both sticks while a switch is on, for example your arm switch. Link quality, receiver battery, altitude and speed are added when telemetry has them.
- Replays any flight with fading stick trails, a timeline and ×1/×2/×4 speed.
- Flight report: average and maximum stick use, full-throttle time, lowest link quality and battery.
- **Highlight button:** press it at a great moment and find it again in the replay and in the video tool.
- Widget with record state and time, from the top bar to full screen.
- A mascot bird that grows with your flight time.

**On the computer** (`AeroRush_Stick_Video.html`, Chrome or Edge)
- Draws the sticks over your video and saves an MP4, or only the sticks as a transparent WebM for your editor.
- **Auto sync:** compares the motion of the picture with the sticks and finds the right place by itself. If it is not sure, it says so and changes nothing.
- Cuts a clip around every highlight.
- Also opens CSV files of EdgeTX's own *SD Logs*.

## Install

Which file is for your radio? **[Look it up here](docs/CHOOSE.md).** In short, download one:

| Your screen | Download |
|---|---|
| Color (Jumper T22, RadioMaster TX16S ...) | **[AeroRush_Stick_Log_COLOR.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_COLOR.zip)** |
| Black and white (RadioMaster Pocket, Boxer, Zorro ...) | **[AeroRush_Stick_Log_BW.zip](https://github.com/devilcg/aerorush-stick-log/raw/main/download/AeroRush_Stick_Log_BW.zip)** |

EdgeTX 2.9 or newer.

1. Download and unpack the ZIP for your screen.
2. Connect the radio as **USB Storage** and copy `SCRIPTS` and `WIDGETS` to the top of its storage: from **`sdcard-color`** for color screens, from **`sdcard-bw`** for 128×64 black and white screens (`SCRIPTS` only). Merge the folders.
3. Eject, then open **SYS → Tools → AERORUSH Sticks → SETUP** and choose the switch you want to record with.
4. Color radios: turn the radio off and on once. Black and white radios: just leave the tool.

> ⚠️ **Choose the switch with the propellers off.** A switch that already does something, such as GPS Rescue, keeps doing it while it also records. The arm switch is a good choice.

Setup adds one Special Function to the current model. Nothing else in the model is changed. To remove everything, see the manual for [color](docs/MANUAL.ko.md) or [black and white](docs/MANUAL-BW.ko.md) radios (Korean).

## Status

| | |
|---|---|
| Jumper T22, EdgeTX 2.12.6 | Recording, replay and setup used on the real radio. Short bench recordings so far, **no long flight yet** |
| RadioMaster TX16S and TX16S MK3, EdgeTX 2.12.6 | Simulator only |
| EdgeTX 3.x development version | Simulator only (v0.5) |
| RadioMaster Pocket, early EdgeTX 2.10 build | Recording used on the real radio, on the bench. **No flight yet** |
| RadioMaster Pocket and Boxer, EdgeTX 2.12.6 | Simulator only |
| Other EdgeTX radios with the same screen size | Expected to be compatible, no known issues; not tested by us |

Good to know:
- The time between samples is usually 60–80 ms on a real T22, now and then 0.3 s. Every row has its own time, so the overlay does not drift.
- If the radio loses power while recording, the last 4 seconds or so are lost.
- The black and white version has the recorder, highlights, list, delete, replay and live view. Report, widget, mascot and fading trails are for color radios. Opening its tool pauses the recording.
- On color radios, other tools, such as ExpressLRS, pause the recording while they are open.
- Auto sync needs a camera on the aircraft and at least 10 seconds of flight. It was tuned on one indoor FPV flight, so **reports from planes and outdoor quads are welcome**.
- The video tool opens what the browser can play. Convert AVI files from analog DVRs to H.264 MP4 first.
- The radio app is in English, the video tool is in Korean for now.

## Log format

`/LOGS/AR_<model>_<date>-<time>.csv`, with the column names of EdgeTX's own logs:

```
Date,Time,Rud,Ele,Thr,Ail,Mode,RQly,RxBt,Alt,GSpd
2027-01-02,14:30:12.000,  416, -128,   91,  232,2,  90, 16.60,       ,      
```

Sticks run from -1024 to 1024. `Mode` is the stick mode 1–4; 5–8 means the same mode plus a highlight pressed at that moment.

## Build and test

```sh
cd video-tool && npm install && npm run build     # makes AeroRush_Stick_Video.html
for t in tests/*.lua; do lua5.3 "$t"; done        # from the repository root
```

## Thanks

- [EdgeTX](https://github.com/EdgeTX/edgetx), whose simulator made most of the testing possible.
- [Mediabunny](https://github.com/Vanilagy/mediabunny) (MPL-2.0) reads and writes the videos. It is included in the HTML file; license in [`third_party`](third_party/mediabunny-MPL-2.0.txt).
- Sticklink and StickCam, whose published ideas on lost telemetry and on syncing by picture motion helped. No code was taken from them.

## License

[GPL-3.0](LICENSE). This is a hobby project without any warranty: check your radio on the bench before you fly.
