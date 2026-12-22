---
title: Pocket 2 coverage and implementation limits
description: Summary of verified Pocket 2 protocol areas and remaining unverified gaps before OpenPocketCine app integration.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Verified versus unverified coverage

| Area | Verified evidence | Remaining qualification |
| --- | --- | --- |
| BLE discovery and pairing | Model `0x0087`, `DJIPocket-*`, standard `0x07` BLE pairing/SoftAP reads with settle delays; `0x1B` answers UDP `00/01` with `ion,wms211,-0.00.29.94,202`; passive 12 s scan confirmed zero BLE advertisements while powered off (no `state = 03` cold wake-over-BLE) (**Live-tested**) | First-time on-body approval prompt timing and iOS CoreBluetooth / Android BLE timing |
| Battery telemetry | 40-byte `05/06` over BLE and UDP: `@0`/`@3` percent, `@1..2` mV, `@5..6` charging mA (`0` on battery, `+740` to `+1171` mA on USB-C power), `@32` whole °C, and `@39` active-charging flag (`0x01` while charging below 100%, `0x00` on battery or at 100% / 99% cutoff) (**Captured, Status, Live-tested**) | Separate external power-bank / Do-It-All Handle battery telemetry (none observed in `05/06`) |
| UDP 9004 live view | No TCP 7001 poke, `seq = 0` link packets, 0.5 s `HANDSHAKE`, 0.5 s `00/00 [01 00]` ACK ping, H.264 720p decode (including OBS Virtual Camera streaming at 24 fps), 24-bit headers > 64 KB, `0x24` AAC skip (**Live-tested, File**) | Multi-hour thermal soak and warm reconnect after body sleep |
| Modes, formats, focus and audio | Photo/Panorama/Video/HDR Video (`02/6C [0C]`)/Slow Motion/Timelapse/Motionlapse (with `02/6C [05]` waypoints)/Hyperlapse (`02/18` `0x8A`) via `02/6A` / `02/6C` + `02/10`; Panorama `02/6E` (`05` 180° 4-shot, `07` 3×3 9-shot) + `02/01 [07]`; 4K/2.7K (`0x1F`)/1080p; Slow Motion 120/240 fps + inspected 29.97 fps conformed `.MP4`; 16/64 MP photo + `02/16` RAW `.DNG` / JPEG / JPEG+RAW; D-Cinelike (`0x34`); touch AF (`02/22`/`02/30`) + 12×8 spot AE (`02/68`/`02/32`); 12-byte Glamour (`02/8E 0x0025`, all 6 sliders & wire ranges mapped); `02/8E 0x0020` Mono/Stereo + 10-byte `02/A0` / 27-byte `02/9F` audio DSP (Wind, Audio Zoom, Direction, Volume Amplification Auto/Low/Medium/High); `02/81` live readout; `02/8E 0x0038` returns `0xE3` (**Captured, Accepted, Status, Live-tested, File**) | Story template workflow (Mimo app-only) |
| Zoom, gimbal and ActiveTrack | `02/34` continuous zoom + zoom query (`09 00 00 00 00`) + `02/81[89:91]` readback; 45-byte `04/05` attitude + `@24..@39` `(x, w, y, z)` unit quaternion (4,703 frames) + rolled-handle FPV roll sign (`atan2(g.z, -g.y)` matches `-@2 / 10` within ~0.1°, CW positive); `04/27` facing push; `04/4C` + `04/50` Follow/Tilt Locked/FPV/Direction Lock/speed/recenter/flip; `04/01` inverted tilt + unflipped pan; `04/0C` 8-byte Mimo virtual joystick (±300 velocity); `04/14` mode `0x05` timed moves (180° yaw/pitch offset vs Pocket 4 Pro) + mode `0x04` mid-move stop; ActiveTrack `02/A6` start/stop + `02/A5` poll + 23-byte `02/89` live box push (**Captured, Accepted, Status, Live-tested**) | Mechanical yaw-wrap limits on multi-leg `04/14` A→B→C programs |
| Media library (TCP 6001) | `02/10 [07]` media mode, TCP 6001 `07/45` auth + 1 Hz `0x00`, 67-byte (`0x0d`) & 63-byte (`0x00`) manifests (`0x00` `.JPG`, `0x01` `.DNG` RAW, `0x03` `.MP4`, `0x04` panorama group + sub-photo downloads), handle-based multi-page pagination (57 files walked across 3 pages `45` + `12` + `0` with `cursor = last_handle` and 8-byte empty terminator; ordinal cursors return no chunks), `0x01` grid + `0x02` HD thumbnails, `0x12` `.LRF` range seeking, `0x00` sliced `.MP4`/`.JPG`/`.DNG` download (95.8 MB TIFF/DNG verified), `02/BF` byte-1 favorite + byte 23/24 manifest readback, `00/28` `1 + 4*N + 9` byte delete (`00 00` inside `02/10 [07]` in both Mimo captures and live tests on photo & video; `0xE4` outside media mode; 18-byte Nano/Pocket 3 payload rejected `0xE1`) (**Captured, Accepted, Status, Live-tested, File**) | Multi-folder DCIM rollover (`101MEDIA`) |
| Livestream (RTMP) | Observed SoftAP teardown (`07/42` to `0x1B`) when entering Livestream in Mimo (**Captured**) | BLE station-mode provisioning and RTMP configuration payloads were not captured (SoftAP capture only) |
| USB-C connection | Enumerates identically on Windows both through the Do-It-All Handle and directly on the bare Pocket 2 body: single-function `VID 0x070A` / `PID 0x4026` (`REV_0001`), USB Mass Storage `Class 0x08` / `SubClass 0x06` / `Prot 0x50` (`USBSTOR\DiskDJI_____Pocket__________1000`); no UVC webcam, UAC audio, or CDC/bulk control interface enumerated (**Live-tested**) | Phone OTG USB-C / Lightning adapter behavior |
| Shared Wi-Fi (station mode) | Full end-to-end station mode on receiver `0x1B`: `07/48 [01]` (`00`), `07/47` join (`00` on reachable WPA2 hotspot in ~3.7 s, `FF` on missing SSID after ~16 s), LAN discovery on TCP `6001` + UDP `9004` `07/07` identity (`DJIPocket-*`), `1280×720` H.264 live view over DHCP station IP, and `07/48 [00]` SoftAP restore (`00`); `0x07` ignores `07/39`/`07/48`/`07/47` (**Accepted, Live-tested**) | WPA3-only and 5 GHz DFS router interoperability |

## Implementation notes for OpenPocketCine

Before adding Osmo Pocket 2 support to `OpenCine` (`Sources/OpenCineDJI` and
`Android/dji`) and the OpenPocketCine shells:

1. **Require the Do-It-All Handle explicitly** in user-facing compatibility and
   troubleshooting copy: the base Pocket 2 body has no wireless radio.
2. **Isolate the Pocket 2 transport branch** in the datalink driver: skip TCP
   7001 poke, hold `seq = 0` on `HANDSHAKE`/`ACK`, repeat `HANDSHAKE` and the
   ACK-piggybacked `00/00 [01 00]` frame every 0.5 s, skip `0x24` AAC audio
   packets, and support 24-bit picture lengths when `header[6] == 0xFF`.
3. **Keep `02/81` and `05/06` decoupled from `00/99` topic assumptions:**
   Pocket 2 pushes no capability or exposure topics, so format tables, color
   profile (`0x34` D-Cinelike), exposure, and zoom readback must fall back to
   `02/81` and classic GET commands.
4. **Add a TCP 6001 media backend** alongside HTTP `/v2` if Pocket 2 playback
   and download are exposed in the media library, slicing transfers to ≤ 1 MB
   to stay below the 16-bit chunk `seq` ceiling.
5. **Validate on physical iOS and Android devices:** the findings here were
   live-verified from the contributor's own desktop Python client (not
   published) and iOS Mimo captures; physical
   CoreBluetooth and Android BLE/Wi-Fi validation in OpenPocketCine remains
   required before marking Pocket 2 supported in either app.
