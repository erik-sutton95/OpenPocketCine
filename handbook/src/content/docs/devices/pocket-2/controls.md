---
title: Pocket 2 zoom and gimbal controls
description: 02/34 continuous zoom, 45-byte 04/05 gimbal attitude, 04/4C and 04/50 mode/speed commands, and the 0x06 already-in-mode reply.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Zoom (`02/34`)

Pocket 2 does **not** respond to Pocket 3's `02/B8` zoom command (the camera
replies `00`, but zoom remains unchanged; **Live-tested**). Digital zoom on
Pocket 2 uses **`02/34`** (receiver `0x01`), a 5-byte payload
(**Captured, Accepted, Status, Live-tested**):

```text
Continuous zoom: 08 00 00 [speed:u8 1..9] [direction:u8]
  direction: 01 = zoom in, 00 = zoom out
  Mimo sends at ~20 Hz (50 ms interval) while held
Stop:            08 00 00 00 00
Query zoom:      09 00 00 00 00  (replies 00 00 00 <zoom×100 u16-LE>)
```

Accepted `02/34` replies carry the current zoom factor (`factor × 100`, `u16-LE`)
at reply payload bytes `3..4` (for example `00 00 00 64 00` = 1.00×,
`00 00 00 C8 00` = 2.00×, `00 00 00 90 01` = 4.00×). Live zoom also pushes
continuously in `02/81` bytes `89..90` (`u16-LE / 100`).

Observed resolution/mode ceilings (**Captured, Live-tested**):

| Mode / resolution | Observed zoom ceiling |
| --- | --- |
| 4K 16:9 Video | 2.0× |
| 2.7K 16:9 Video | 3.0× |
| 1080p 16:9 Video | 4.0× |
| Photo (16 MP / 64 MP) | Up to 8.0× observed in Mimo capture |

Because `02/34` provides smooth continuous movement with 10 Hz `02/81` zoom
readback, discrete stop buttons (`1×`, `2×`, `3×`, `4×`) can be implemented as
a short closed-loop ramp at 20 Hz that sends `08 00 00 00 00` once `02/81`
reaches the target or stops advancing (**Live-tested**). No direct absolute
zoom-factor `02/34` payload was observed in the Mimo captures.

## Gimbal controls

Pocket 2 gimbal commands address receiver `0x04` on command set `0x04`, closely
following the [Pocket 3 gimbal model](../../pocket-3/controls/#gimbal-controls)
with five model-specific differences (**Captured, Accepted, Status,
Live-tested**):

1. **45-byte `04/05` attitude push, quaternion, and roll sign:** Pocket 2's unsolicited
   `04/05` gimbal attitude push is **45 bytes** (not 50 bytes as on Pocket 3 /
   4 Pro). Pan (`i16-LE` at offset `4`, 0.1°), tilt (`-i16-LE` at offset `20`,
   0.1°), roll (`i16-LE` at offset `2`, 0.1°), mode family (`byte 6 >> 6`: `0`
   Direction Lock, `1` FPV, `2` Follow / Tilt Locked), and the four
   `float32-LE` unit-quaternion components at **`@24..@39`** occupy the same
   offsets. Across 4,703 captured 45-byte frames, `@24..@39` maintained unit
   norm (`1.000000`) in the same `(x, w, y, z)` order used by Pocket 3 / 4 Pro
   (0.77° median tilt delta against `@20` across 474 handheld tilted Follow
   frames; **Captured, Status**). In a live rolled-handle FPV (`mode = 1`) test
   spanning `-37.3°` to `+28.5°`, OpenPocketCine's `WorldLevel` roll formula
   `atan2(g.z, -g.y)` on `@24..@39` matched `-i16@2 / 10` within ~0.1°:
   clockwise roll (top tilts right, viewed from behind the camera along the
   lens) produces positive `atan2(g.z, -g.y)` (`+28.5°`, `@2 = -28.4°`), while
   counter-clockwise roll produces negative `atan2(g.z, -g.y)` (`-37.3°`,
   `@2 = +37.2°`; **Live-tested**).
   Pocket 2 also pushes the same 5-byte `04/27` gimbal facing message (`@2` bit
   `0x40` = facing user, toggled only by `04/4C FE 09` and unchanged by manual
   pan), **but `04/05` yaw is offset 180° from Pocket 3**: `0°` corresponds to
   facing user (`04/27` bit `0x40 = 1`) and `±180°` corresponds to facing away
   (`04/27` bit `0x40 = 0`; **Captured, Status, Live-tested**).
2. **`04/4C` second byte is `0x00`:** Gimbal mode writes use `02 00` (Follow /
   Tilt Locked), `01 00` (FPV), and `00 00` (Direction Lock) rather than Pocket
   3's `0x08`. Recenter (`FE 08`) and 180° flip (`FE 09`) are unchanged.
3. **`0x06` reply when already in base mode:** Sending `04/4C [02 00]` when the
   gimbal is already in Follow or Tilt Locked returns status byte **`0x06`**
   instead of `0x00`. Do **not** abort the two-command sequence on `0x06`:
   proceed with `04/50` to toggle Tilt Lock on or off (**Captured, Live-tested**).
4. **Inverted `04/01` tilt polarity, unflipped pan, and native `04/0C`
   joystick:** Pocket 2 accepts Pocket 3's 10-byte `04/01` stick command, but
   its **tilt** axis runs opposite to Pocket 3 (`< 1024` tilts up, `> 1024`
   tilts down). Its **pan** axis matches Pocket 3's unflipped direction
   (`> 1024` turns clockwise / increases yaw, `< 1024` turns counter-clockwise
   / decreases yaw) in **both** facing states. Firmware does not swap `04/01`
   pan after `04/4C FE 09` (nor does Pocket 2 mirror its live H.264 stream in
   selfie mode), so clients must not invert pan on `04/27` or `|yaw| > 165°`
   (**Live-tested**). DJI Mimo on Pocket 2 instead sends 8-byte `04/0C`
   velocity packets (`<yaw_vel:i16-LE> <roll_vel:i16-LE> <pitch_vel:i16-LE>
   81 00`, clamped to `±300`), where positive `pitch_vel` tilts up (increasing
   `-@20`) and positive `yaw_vel` increases `@4` pan (**Captured, Status**).
5. **`04/14` timed moves with 180° yaw and pitch offset:** Pocket 2 executes
   the 8-byte `04/14` timed-angle command (`<yaw:i16-LE> <roll:i16-LE>
   <pitch:i16-LE> <mode:u8> <duration_0.1s:u8>`, replies `00` with
   `flags = 0x40`, also executes with `flags = 0x00`), but its `mode = 0x05`
   targets differ by 180° on both axes from Pocket 4 Pro:
   `yaw_0414 = wrap180(yaw_0405 + 180°)` (`180.0°` settles at `04/05`
   `yaw = 0.0°`; `165.0°` settles at `yaw = -15.0°`) and
   `pitch_0414 = -world_tilt` (`0.0°` settles at horizon `wtilt = 0.0°`,
   `+15.0°` tilts down to `wtilt = -15.1°`, `-15.0°` tilts up to
   `wtilt = +15.1°`, rather than Pocket 4 Pro's `180° - tilt`). Mode `0x04`
   (`00 00 00 00 00 00 04 01`) stops an active timed move mid-travel
   (**Accepted, Status, Live-tested**).

| Action | Commands | Payload | Notes |
| --- | --- | --- | --- |
| Recenter | `04/4C` | `FE 08` | Accepted `00` (**Live-tested**) |
| Turn 180° | `04/4C` | `FE 09` | Accepted `00` (**Live-tested**) |
| Follow | `04/4C` + `04/50` | `02 00`, then `00 04 01 00` | Tolerate `0x06` on `04/4C`; `04/50` replies `00 00` (**Live-tested**) |
| Tilt Locked | `04/4C` + `04/50` | `02 00`, then `00 04 01 01` | Tolerate `0x06` on `04/4C`; `04/50` replies `00 00` (**Live-tested**) |
| FPV | `04/4C` | `01 00` | `04/05` `b6 >> 6` changes to `1` (**Live-tested**) |
| Direction Lock | `04/4C` | `00 00` | Accepted `00` (**Live-tested**) |
| Gimbal speed | `04/50` | `00 05 01 <00 Fast \| 01 Normal \| 02 Slow>` | GET `04/50 [01 04 05 06]` echoes params `04`, `05`, `06` (**Captured, Live-tested**) |
| Stick (Pocket 3 compat) | `04/01` (flags `0x00`) | `<tilt u16-LE> 00 00 <pan u16-LE> 00 80 22 00` | 1024 ±550 encoding with **inverted tilt** (`< 1024` up, `> 1024` down) and **always-unflipped pan** (`> 1024` CW / right in both facing states; do not swap on `04/27` or `±165°`); send one centered packet on release (**Live-tested**) |
| Virtual joystick (Mimo native) | `04/0C` (flags `0x00`) | `<yaw_vel:i16-LE> <roll_vel:i16-LE> <pitch_vel:i16-LE> 81 00` | ~17 Hz while dragged, clamped to `±300` (`0xFED4`..`0x012C`); `+pitch_vel` tilts up (`-@20` increases), `+yaw_vel` increases `@4` pan; release sends `00 00 00 00 00 00 81 00` (**Captured, Status**) |
| Timed angle move | `04/14` (flags `0x00` or `0x40`) | `<yaw:i16-LE> <roll:i16-LE> <pitch:i16-LE> 05 <dur_0.1s:u8>` | Replies `00` with `flags = 0x40`; `yaw = wrap180(yaw_0405 + 180°)` and `pitch = -world_tilt` (`0°` horizon, `+15°` down, `-15°` up); stop mid-move with `00 00 00 00 00 00 04 01` (**Accepted, Status, Live-tested**) |

## ActiveTrack (`02/A6`, `02/A5`, `02/89`)

ActiveTrack on Pocket 2 uses command set `0x02` on receiver `0x01`
(**Captured, Accepted, Status, Live-tested**):

- **Start tracking (`02/A6`, 21 bytes):**
  `01 01 00 02 <id:u8> <cx:f32-LE> <cy:f32-LE> <w:f32-LE> <h:f32-LE>` (normalized
  `[0, 1]` bounding box), reply `00`.
- **Stop tracking (`02/A6`, 21 bytes):** 21 zero bytes (`00×21`), reply `00`.
- **State poll (`02/A5 [00]`):** Observed 4-byte replies `03 00 00 00`
  (standby before start), `00 01 00 00` (tracking active), and `02 00 00 00`
  (stopped after `02/A6 [00×21]`).
- **Live tracked box push (`02/89`, 23 bytes, ~14 Hz, `01 → 02`):**
  7-byte header (`01 00 00 00 00 a0 41` across 284 captured frames) followed by
  `<cx:f32-LE> <cy:f32-LE> <w:f32-LE> <h:f32-LE>`. Coordinates tracked the
  moving box continuously and reset to `(0, 0, 0, 0)` immediately upon stop.
