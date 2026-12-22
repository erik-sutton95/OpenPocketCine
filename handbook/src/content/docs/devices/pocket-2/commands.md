---
title: Pocket 2 command comparison
description: Index of verified Osmo Pocket 2 command families and boundaries versus Pocket 3 and Pocket 4 Pro.
---

Use this index with the [survey scope and evidence levels](../) and the
[shared command catalog](../../../protocol/commands/). Follow each evidence
link for exact payloads, observed replies, status readbacks, and limits.
A matching opcode does not imply matching payloads or receivers on Pocket 2.

## Captured and verified command families

| Family | Commands | Pocket 2 evidence |
| --- | --- | --- |
| BLE pairing, SoftAP and station mode | `07/45`, `07/46`, `07/07`, `07/0E`, `07/39`, `07/48`, `07/47` | [BLE pairing (`0x07`) and `0x1B` station-mode join/discovery](../connection/#bluetooth-le-and-do-it-all-handle-pairing); post-subscribe settle delays; no sleep advert while powered off |
| Battery telemetry | `05/06` | [Battery push over BLE and UDP](../connection/#battery-telemetry-0506); replaces `0D/02` |
| UDP 9004 session and live view | `00/00`, `00/2B`, `03/DA`, `02/54`, `07/07` | [UDP 9004 datalink and live-view trigger](../connection/#udp-9004-datalink-and-live-view-trigger); no TCP 7001 poke, no `09/A8` |
| Shooting mode | `02/6A`, `02/6C`, `02/10`, `02/6E` | [Two-step mode switching and Panorama (`02/6E`)](../modes/#shooting-modes); `02/E1` is not used |
| Recording and shutter | `02/02`, `02/01` | [Recording, photo (`02/01 [01]`), and panorama (`02/01 [07]`)](../modes/#recording-and-shutter) |
| Video and photo formats | `02/18`, `02/19`, `02/12`, `02/13`, `02/16`, `02/17` | [Video formats (`0x1F` 2.7K), Slow Motion, 16/64 MP photo, and RAW storage](../modes/#video-and-photo-formats) |
| Exposure, focus, color, glamour and audio | `02/1E`, `02/2A`, `02/28`, `02/2C`, `02/2E`, `02/22`, `02/30`, `02/68`, `02/32`, `02/42`, `02/A0`, `02/9F`, `02/8E` | [Exposure, touch AF/AE, D-Cinelike (`0x34`), Glamour (`0x0025`), and audio (`02/9F`/`02/A0`/`0x0020`)](../modes/#exposure-white-balance-and-color) |
| Live shot telemetry | `02/80`, `02/81` | [Unsolicited status and shot parameters](../modes/#live-telemetry-0280-and-0281); no `00/99` topics |
| Zoom | `02/34` | [Continuous zoom and zoom read (`09 00 00 00 00`)](../controls/#zoom-0234); `02/B8` does not move zoom |
| Gimbal and ActiveTrack | `04/05`, `04/27`, `04/4C`, `04/50`, `04/0C`, `04/01`, `04/14`, `02/A6`, `02/A5`, `02/89` | [45-byte attitude + quaternion, roll sign, facing push, modes, `04/0C` virtual joystick, `04/14` timed moves, and ActiveTrack](../controls/#gimbal-controls) |
| Media library | `02/10`, `07/45` (TCP 6001), `00/26`, `00/27`, `02/BF`, `00/28` | [TCP 6001 gallery, panorama components, byte-1 favorites, and `00/28` delete](../media/); no HTTP port 80 server |

## Differences to preserve

| Area | Pocket 2 boundary |
| --- | --- |
| Wi-Fi module addressing | BLE pairing (`07/45`) and SoftAP reads (`07/07`, `07/0E`) use standard receiver `0x07` (with short settle delays). Receiver `0x1B` (Do-It-All Handle) is addressed for UDP `07/07` identity/presence, TCP 6001 `07/45` auth, and BLE station mode (`07/39 [00]`, `07/48 [01\|00]`, `07/47` join: 1-byte `00` success / `FF` fail; `0x07` does not reply to `07/39`, `07/48`, or `07/47`). On a shared LAN, discover Pocket 2 on TCP `6001` (not `7001`). |
| Connection startup | No TCP 7001 poke and no `09/A8` live enable. Link packets (`HANDSHAKE`, `ACK`) use `seq = 0`, `HANDSHAKE` repeats every 0.5 s, and live view is triggered by piggybacking `02→01 00/00 [01 00]` (flags `0x00`) onto `ACK` every 0.5 s. |
| Video header and audio | Access units above 64 KB use a 24-bit size (`b4 \| b5<<8 \| b7<<16`) with `b6 = 0xFF`. Interleaved AAC audio packets carry the same `00 00 01 FF` marker with `b9 = 0x24` (`0x11` is H.264 video) and must be skipped. |
| Status topics, modes and audio | Pocket 2 does not publish `00/99` capability/exposure topics or accept `02/E1`. Live exposure, D-Cinelike (`0x34`), panorama state, timelapse/hyperlapse settings, and zoom factor push in `02/81`, and modes switch via `02/6A` / `02/6C` + `02/10`. Glamour uses 12-byte `02/8E` pid `0x0025` (not Pocket 3's 62-byte `0x0039`). `02/A0` returns 10 bytes (`00` + 9 bytes) while `02/9F` writes 27 zero-padded bytes; `02/8E` pid `0x0038` (Selfie Flip) answers `0xE3`. |
| 2.7K resolution and `02/18` | 2.7K 16:9 uses resolution code `0x1F` (not `0x2D`), and normal Video `02/18` sets byte 2 to `0x01`. Slow Motion 1080p 120/240 fps clips conform in-camera to 29.97 fps H.264 with no `.LRF` proxy. |
| Zoom and ActiveTrack | Digital zoom uses `02/34` (`08 00 00 <speed> <dir>`) at ~20 Hz with `08 00 00 00 00` stop and `09 00 00 00 00` zoom query. Pocket 3's `02/B8` replies `00` without changing zoom. ActiveTrack uses 21-byte `02/A6` start/stop, `02/A5 [00]` state poll, and 23-byte `02/89` live box pushes. |
| Gimbal modes, stick and `04/14` | `04/4C` uses second byte `0x00` (`02 00`, `01 00`, `00 00`) rather than Pocket 3's `0x08`, and returns `0x06` when already in that base mode (e.g., switching Follow ↔ Tilt Locked); still send `04/50` afterward. `04/05` attitude is 45 bytes (not 50 bytes) with yaw offset 180° (`0°` = facing user / `04/27` bit `0x40 = 1`, `±180°` = facing away) while keeping the same `@24..@39` `(x, w, y, z)` unit quaternion (CW roll makes `atan2(g.z, -g.y)` positive and `@2` negative). `04/01` has inverted tilt (`< 1024` up) and always-unflipped pan (`> 1024` CW in both facing states; do not swap on `04/27` or `±165°`), while Mimo natively sends 8-byte `04/0C` (`<yaw_vel, roll_vel, pitch_vel>`). `04/14` mode `0x05` targets are offset 180° from Pocket 4 Pro (`yaw = yaw_0405 + 180°`, `pitch = -world_tilt`), and mode `0x04` stops a move mid-travel. |
| Media transport, pagination, favorites and delete | Port 80 HTTP is closed. Media mode enters with `02/10 [07]` (leaving with `02/10 [00]` or `[01]`). `00/26` requests go over UDP 9004 while `00/27` manifests (67-byte records for `0x0d` queries, 63-byte for `0x00`; file types `0x00` `.JPG`, `0x01` `.DNG`, `0x03` `.MP4`, `0x04` panorama) and `0x21` file chunks stream over TCP 6001. Multi-page listing advances by `last_returned_handle` (strictly exclusive, zero overlap; ordinal cursors return no chunks). Favorites (`02/BF`) put On/Off in **byte 1** (like Action 6) and toggle manifest byte 23 (photo) or 24 (video). Delete (`00/28`) requires `02/10 [07]` (`0xE4` outside media mode) and omits Nano/Pocket 3's trailing `01 01 00 00` (`1 + 4*N + 9` bytes; 18-byte single-file Nano/Pocket 3 payload returns `0xE1`). |

See [coverage and implementation limits](../coverage/) for what remains
unqualified before adding Pocket 2 to OpenPocketCine.
