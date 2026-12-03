---
title: Pocket 2 coverage and implementation limits
description: Summary of verified Pocket 2 protocol areas and remaining unverified gaps before OpenPocketCine app integration.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Verified versus unverified coverage

| Area | Verified evidence | Remaining qualification |
| --- | --- | --- |
| BLE discovery and pairing | Model `0x0087`, `DJIPocket-*`, `0x1B` pairing/SoftAP reads, ~0.8 s post-subscribe settle delay (**Live-tested**) | First-time on-body approval prompt timing, cold sleep/wake behavior, and iOS CoreBluetooth / Android BLE timing |
| Battery telemetry | `05/06` over BLE and UDP: percent, mV, mA, 0.1 °C (**Status, Live-tested**) | Charging flag / Do-It-All Handle external battery state |
| UDP 9004 live view | No TCP 7001 poke, `seq = 0` link packets, 0.5 s `HANDSHAKE`, 0.5 s `00/00 [01 00]` ACK ping, H.264 720p decode, 24-bit headers > 64 KB, `0x24` AAC skip (**Live-tested, File**) | Multi-hour thermal soak and warm reconnect after body sleep |
| Modes and formats | Photo/Video/Slow Motion/Timelapse/Hyperlapse via `02/6A` / `02/6C` + `02/10`; 4K/2.7K (`0x1F`)/1080p; 16/64 MP photo; D-Cinelike (`0x34`); `02/81` live readout (**Accepted, Status, Live-tested**) | Panorama, Story mode, Glamour, Audio DSP, Slow Motion live recording file inspection, and Motionlapse waypoints |
| Zoom and gimbal | `02/34` continuous zoom + `02/81[89:91]` readback; 45-byte `04/05` attitude; `04/4C` + `04/50` Follow/Tilt Locked/FPV/Direction Lock/speed/recenter/flip (**Accepted, Status, Live-tested**) | `04/05` quaternion offsets for LEVEL/Double-tap Level, `04/14` timed moves, and ActiveTrack (`02/A6`/`02/89`) |
| Media library (TCP 6001) | `02/10 [07]` media mode, TCP 6001 `07/45` auth + 1 Hz `0x00`, 67-byte manifests, `0x02` HD thumbnails, `0x12` `.LRF` range seeking, `0x00` sliced `.MP4`/`.JPG` download (**Live-tested, File**) | Multi-page manifests (> 45 files), favorite (`02/BF`), delete (`00/28`), and DNG RAW photos |
| Livestream (RTMP) | Observed SoftAP teardown (`07/42` to `0x1B`) when entering Livestream in Mimo (**Captured**) | BLE station-mode provisioning and RTMP configuration payloads were not captured (SoftAP capture only) |
| USB webcam / OTG | Not captured (**Unverified**) | Separate USB survey needed |
| Shared Wi-Fi (station mode) | Not exercised (**Unverified**) | Whether Pocket 2 accepts `07/48` / `07/47` station mode for Multiview remains untested |

## Implementation notes for OpenPocketCine

Before adding Osmo Pocket 2 support to `OpenCine` (`Sources/OpenCineDJI` and
`Android/dji`) and the OpenPocketCine shells:

1. **Require the Do-It-All Handle explicitly** in user-facing compatibility and
   troubleshooting copy — the base Pocket 2 body has no wireless radio.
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
   live-verified from a desktop Python client and iOS Mimo captures; physical
   CoreBluetooth and Android BLE/Wi-Fi validation in OpenPocketCine remains
   required before marking Pocket 2 supported in either app.
