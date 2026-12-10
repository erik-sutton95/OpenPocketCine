---
title: Pocket 2 modes, settings and telemetry
description: Capture mode switching via 02/6A and 02/6C + 02/10, 0x1F 2.7K video, 16/64 MP photo, D-Cinelike (0x34), and 02/81 shot telemetry.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Shooting modes

Pocket 2 does **not** use `02/E1` to switch shooting modes and has no Super
Night / Low-Light capture mode. Instead, modes switch via a two-step sequence:
configure the photo or video sub-mode (`02/6A` or `02/6C`), then select the
camera work mode (`02/10`) (**Captured, Accepted, Status, Live-tested**):

| Target mode | Step 1 | Step 2 (`02/10`) | Notes |
| --- | --- | --- | --- |
| Photo | `02/6A`: `01 6F 01 00 00 00` | `00` (photo work mode) | Single photo; live view switches to `960×720` in 4:3 |
| Panorama | `02/6A`: `07 80 02 00 00 00` | `00` | Reflected in `02/81[57] = 0x07`; select type via `02/6E` (`05` = 180°, `07` = 3×3) (**Captured, Accepted, Status, Live-tested**) |
| Video | `02/6C`: `00` + 15 zero bytes | `01` (video work mode) | Standard video |
| HDR Video | `02/6C`: `0C` + 15 zero bytes | `01` | Sub-mode `0x0C` (echoed in `02/81[73] = 0x0C`); `1080p` and `2.7K` at 24/25/30 fps (**Captured, Accepted, Status**) |
| Slow Motion | `02/6C`: `02` + 15 zero bytes | `01` | 1080p 120 fps (4×) / 240 fps (8×) |
| Hyperlapse | `02/6C`: `0B 00 00 FF` + 12 zero bytes | `01` | Sub-mode `0x0B`; `02/18` accepts 4K/2.7K/1080p at 24/25/30 fps with byte 3 = `0x8A` (**Captured, Accepted, Status**) |
| Timelapse / Motionlapse | `02/6A`: `06 ...` + `02/6C`: `05 ...` | `00` | Uses photo work mode `00` (`02/81[57] = 0x06`, `02/81[73] = 0x05`); `02/6C` byte 15 is `0x01` (Timelapse) vs `0x00` (Motionlapse) |
| Media download | (none) | `07` | Pauses live view for TCP 6001 gallery transfers; leave with `02/10 [00]` or `[01]` |

### Avoiding transient Timelapse misdetection

In Photo mode (`work_mode == 0`), Pocket 2 can leave `02/81` byte 73 (`video_mode`)
at `0x05`. When switching Photo → Video, `02/80` can report `work_mode == 1`
slightly before `02/81` clears byte 73. On Pocket 2, Timelapse always runs under
`work_mode == 0` with `photo_type == 0x06`, so `video_mode == 0x05` under
`work_mode == 1` must **not** be mapped to Timelapse (**Captured, Live-tested**).

## Recording and shutter

- **Video / Slow Motion / Hyperlapse:** `02/02 [01]` starts recording and
  `02/02 [00]` stops recording (**Accepted, Status, Live-tested**).
- **Photo / Timelapse / Motionlapse:** `02/01 [01]` triggers a photo;
  Motionlapse/Timelapse starts with `02/01 [06]` and stops with `02/01 [00]`
  (**Captured, Accepted, Status, Live-tested**).
- **Motionlapse waypoints (`02/6C` sub-mode `0x05`):** Each waypoint writes a
  16-byte `02/6C` payload copying the camera's live `04/05` gimbal axes directly
  (**Captured, Accepted, Status**):

  ```text
  02/6C (16 B):
    05 <action:u8> 00 <interval_0.1s:u16-LE> <duration_s:u16-LE>
    00 00 <axis1:i16-LE> <00 00> <axis0:i16-LE> <mode:u8>
  ```

  Observed values: `action` = `0x03` (interval/duration update), `0x02`
  (custom Motionlapse clear/init), `0x05` (waypoint 1), `0x09` (waypoint 2);
  `axis1` matches `04/05[8..9]` (`i16-LE`) and `axis0` matches `04/05[0..1]`
  (`i16-LE`) bit-for-bit at both captured waypoints; `mode` = `0x01`
  (Timelapse) vs `0x00` (Motionlapse).
- **Panorama:** `02/6E [05]` selects **180°** (4 component photos, echoed in
  `02/81[61] = 0x05`) and `02/6E [07]` selects **3×3** (9 component photos,
  echoed in `02/81[61] = 0x07`). Trigger capture with **`02/01 [07]`** (sets
  `02/81[56] = 0x01` and `02/80[0] |= 0x20`). Both component counts were
  corroborated in the resulting TCP 6001 manifest entries (`type = 0x04`) and
  Mimo's subsequent sub-photo downloads (**Captured, Accepted, Status,
  Live-tested** for `02/6A` + `02/6E` `02/81` round-trip).

## Video and photo formats

Pocket 2 publishes no `00/99` capability tables (`camcap_*`). Settings read
back via the classic GET opcodes (`02/1F`, `02/2B`, `02/29`, `02/19`, `02/13`,
`02/2D`).

### Video format (`02/18` SET / `02/19` GET)

| Resolution | Code | Observed FPS codes | `02/18` payload notes |
| --- | --- | --- | --- |
| 4K 16:9 | `0x10` | `01` (24), `02` (25), `03` (30), `04` (48), `05` (50), `06` (60) | `[res] [fps] 01 00 00` (**Accepted, Status, Live-tested**) |
| 2.7K 16:9 | `0x1F` | `01`–`06` (24–60 fps) | Code is **`0x1F`** (not `0x2D`); byte 2 = `01` (**Captured, Accepted, Status, Live-tested**) |
| 1080p 16:9 | `0x0A` | `01`–`06` (24–60 fps) | `[0A] [fps] 01 00 00` (**Captured, Accepted**) |
| 1080p Slow Motion | `0x0A` | `07` (120 fps, 4×), `08` (240 fps, 8×) | Both `[0A] [fps] 00 [factor] 00` and `[0A] [fps] 01 [factor] 00` accepted; `02/19` reads back `00 0a 07 01 44 00` / `00 0a 08 01 44 00` (**Accepted, Status, Live-tested**) |

An inspected 2.5 s Slow Motion 4× recording (`1080p 120 fps`, downloaded over
TCP 6001) decoded as `1920×1080` 8-bit `yuv420p` H.264 conformed in-camera
to `30000/1001` fps (`212` frames, `7.07` s), with `data` and `subtitle`
tracks, no audio track, and `lrf_size = 0` (no `.LRF` proxy generated;
**File, Live-tested**).

### Photo format (`02/12` SET / `02/13` GET) and storage (`02/16` / `02/17`)

Photo format writes two bytes `[size, ratio]` (**Captured, Accepted, Live-tested**):

| Payload | Label |
| --- | --- |
| `04 00` | 4:3 · 16 MP |
| `04 01` | 16:9 · 16 MP |
| `05 00` | 4:3 · 64 MP |
| `05 01` | 16:9 · 64 MP |

Photo storage (`02/16` SET / `02/17` GET) accepted and independently read back
all three modes (**Captured, Accepted, Status, Live-tested**): `00` RAW (`02/17`
→ `00 00`), `01` JPEG (`00 01`), and `02` JPEG+RAW (`00 02`). In DJI Mimo UI,
Photo format offers **JPEG** (`02/16 [01]`) and **RAW** (`02/16 [00]`):

- Capturing with `02/16 [00]` (Mimo **RAW**) produces a manifest entry with
  `type = 0x01` and `e[15] = 0x01` (~95.8 MB for a 64 MP shot), and fetching
  `data_type = 0x00` over TCP 6001 streams the full `.DNG` TIFF file
  (`49 49 2A 00 08 00 00 00 …`) while `data_type = 0x02` / `0x01` return JPEG
  previews (**Captured, File**).
- Capturing with `02/16 [02]` (JPEG+RAW via raw DUML) produced a single 67-byte
  manifest entry with `type = 0x00` and `e[15] = 0x01`, where `data_type = 0x00`
  returned the Exif JPEG (`FF D8 FF E1 … Exif`; **File, Live-tested**).

## Exposure, white balance and color

All classic exposure and color commands were accepted and verified on hardware
(**Captured, Accepted, Status, Live-tested**):

| Setting | Command | Observed payloads | Notes |
| --- | --- | --- | --- |
| Exposure mode | `02/1E` | `01 00` Auto, `04 00` Manual | Read back via `02/1F` |
| ISO | `02/2A` | Standard DJI ISO index (`03`=100, `04`=200, …) | Read back via `02/2B` and `02/81` |
| Shutter | `02/28` | `01 <denom\|0x8000 u16-LE> <decimal> 00 00 00` | Read back via `02/29` and `02/81` |
| Exposure compensation | `02/2E` | `10` = 0 EV (third-stop offset from `0x10`) | Read back in `02/81` byte 6 |
| White balance | `02/2C` | `00 <K/100> 00 00 00` Auto; `06 <K/100> 00 00 00` Manual | Read back via `02/2D` |
| Color profile | `02/42` | `00` Normal, **`34` D-Cinelike** | Read back in `02/81` byte 31 (**Accepted, Status, Live-tested**) |
| Touch AF and spot metering | `02/22`, `02/30`, `02/68`, `02/32` | `02/22 [02]`, `02/30 [<x:f32> <y:f32> 00×13]`, `02/68 [08]`, `02/32 [<idx:u8> 00×19]` | 10/10 captured taps match `idx = round(y * 8) * 12 + round(x * 12)` on a 12×8 AE grid; `02/68 [02]` restores center metering (**Captured, Accepted, Live-tested**) |
| Glamour Effects | `02/8E` (`0x0025`) | 12-byte blob: `[master:00\|01] [slim] [smooth] [brighten] [eyes] [lipstick] [blush] 00×5` | Non-UI byte order (`byte 1` = Slim `50..90`, `byte 2` = Smooth `0..80`, `byte 3` = Brighten `0..100`, `byte 4` = Eyes `50..90`, `byte 5` = Lipstick `0..100`, `byte 6` = Blush `0..100`; defaults `00 46 14 19 32 14 00 00×5`); master toggle verified with independent GET round-trip and all 6 sliders swept min→max (`00 01`; differs from Pocket 3's 62-byte `0x0039`; **Captured, Accepted, Status, Live-tested**) |
| Audio channel | `02/8E` (`0x0020`) | `01 01 20 00 01 01` Mono; `… 02` Stereo | Replies `00 01` and verified via independent GET round-trip; matches Pocket 4 Pro channel encoding (**Captured, Accepted, Status, Live-tested**) |
| Audio DSP GET / SET | `02/A0`, `02/9F` | `02/A0` returns **10 bytes** (`00` + 9 bytes, last 2 live-varying); `02/9F` writes **27 bytes** (those 9 bytes + 18 zero bytes) | Wind off/on toggles byte 2 bit 0 (`14` ↔ `15`, verified live via `02/A0` round-trip); Direction + Audio Zoom matches Pocket 3 (`c3/15` All + Audio Zoom, `83/35` Front, `83/b5` Front & Back); Volume Amplification uses byte 2 bit 3 (`0x08`: `1d` Auto vs `15` Manual) and byte 3 (`01` Low, `05` Medium/Auto default, `09` High) (**Captured, Accepted, Status, Live-tested**) |
| Wide-Angle Lens detect | `02/8E` (`0x001E`) | Unsolicited `01 → 02` push `[01 01 1e 00 01 <00\|01>]` and GET `[00 01 1e 00]` → `00 00 01 1e 00 01 <00\|01>` | Hall-sensor detection for the magnetic 110° Wide-Angle Lens (`00` removed, `01` installed; **Status, Live-tested**) |
| Other `02/8E` parameters | `02/8E` | GETs succeed for `0x0002`, `0x0007`, `0x000F`, `0x0016`, `0x001D` (3 B), `0x0024`; `0x0014` and `0x0038` (Selfie Flip) return **`0xE3`** | Selfie Flip is not present on Pocket 2 (**Captured, Live-tested**) |

## Live telemetry (`02/80` and `02/81`)

Because Pocket 2 does not push `00/99` topics, live monitoring telemetry comes
from two unsolicited ~10 Hz pushes on command set `0x02`:

- **`02/80` (camera status):** Uses the shared layout (`record_state` in
  `b0 >> 6`, `photo_busy` in `b0 & 0x38`, `storing` in `b2 & 0x08`, `work_mode`
  in `b4`: `0` photo/timelapse, `1` video, `2` body playback, **`7` app media
  download**; storage MB in `b5..b12`, remaining shots/time in `b13..b20`,
  elapsed seconds in `b29..b30`). Byte 57 is zero on Pocket 2.
- **`02/81` (shot parameters):** Supplies live values that newer models move
  into `cam_expo_param`, `cam_image_effect`, `cam_lapse_param`, and
  `cam_lens_state` (**Captured, Status, Live-tested**):

| Offset | Type | Field | Notes |
| --- | --- | --- | --- |
| `0..1` | `u16-LE` | ISO | Live ISO value (works in Auto and Manual) |
| `2..4` | `u16-LE + u8` | Shutter | Same reciprocal/decimal encoding as `02/28` |
| `6` | `u8` | Configured EV | Third-stops from `0x10` (`(b6 - 16) / 3`) |
| `31` | `u8` | Color mode | `0x00` Normal, `0x34` D-Cinelike |
| `47` | `i8` | Light meter | Signed exposure meter indication |
| `56` | `u8` | Capture busy | `0x01` while Panorama shutter is executing |
| `57` | `u8` | Active photo sub-mode | `0x01` Single Photo, `0x07` Panorama |
| `61` | `u8` | Panorama type | `0x05` 180° (4 shots), `0x07` 3×3 (9 shots) |
| `72` | `u8` | Photo sub-mode | `0x01` Single Photo, `0x06` Timelapse |
| `73` | `u8` | Video sub-mode | `0x00` Video, `0x02` Slow Motion, `0x05` Timelapse/Motionlapse, `0x0B` Hyperlapse, `0x0C` HDR Video |
| `75..80` | `u8, u16, u16, u8` | Lapse parameters | Save mode, interval, duration, ratio |
| `89..90` | `u16-LE` | Live zoom factor | Zoom × 100 (`100` = 1.0×, `200` = 2.0×, up to `800` = 8.0× observed in Photo) |
