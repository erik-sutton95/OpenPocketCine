---
title: Pocket 2 connection and live view
description: BLE pairing, Do-It-All Handle 0x1B addressing, UDP 9004 datalink differences, 00/00 live-view trigger, 24-bit AVC headers, and AAC audio skip.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Bluetooth LE and Do-It-All Handle pairing

The Do-It-All Handle advertises DJI manufacturer data under company ID `0x08AA`
with model ID **`0x0087`** (little-endian `87 00`) and a BLE local name of the
form `DJIPocket-XXXXXX` (**Live-tested**). When the Pocket 2 body is powered
off, the Do-It-All Handle powers its BLE radio down completely (zero BLE
advertisements over a 12 s passive scan): unlike Pocket 3 and Osmo Nano, Pocket
2 does not advertise a `state = 03` sleep beacon and cannot be woken remotely
from power-off over BLE (**Live-tested**).

GATT uses the same `FFF4` / `FFF5` characteristics, `00/2B` session wake,
`53/10` camera wake, and receiver **`0x07`** for pairing (`07/45`) and SoftAP
credential reads (`07/07`, `07/0E`) as the
[shared BLE pairing flow](../../../protocol/ble/), with short post-subscribe
settle delays (~0.3 s after writing `01 00` to `FFF4`, ~0.25 s before pairing,
and ~0.8 s before credential reads; **Live-tested**).

The Do-It-All Handle Wi-Fi module also responds on receiver **`0x1B`** for
specific commands (**Captured, Live-tested**):

- **BLE `07/39 [00]`, `07/48 [00|01]`, and `07/47` (station mode / shared
  Wi-Fi):** Receiver `0x07` does not reply to `07/39`, `07/48`, or `07/47`.
  Receiver `0x1B` implements full station mode (**Accepted, Live-tested**):
  - `07/48 [01]` switches to station mode (`00`, `flags = 0xC0`, ~0.5 s);
    `07/39 [00]` continues replying 1-byte `00` in both AP and station modes
    (unlike Pocket 3's 2-byte `00 00` / `00 01` role value).
  - `07/47 <len><ssid><len><password>` joins an external WPA2 network (`00`,
    `flags = 0xC0`, ~3.7 s on a reachable hotspot; `FF` after ~16 s when the
    SSID is not found).
  - Once joined via DHCP, Pocket 2 exposes **TCP 6001** (not TCP 7001), answers
    UDP 9004 `07/07` to `0x1B` with its `DJIPocket-XXXXXX` SoftAP identity, and
    streams 1280×720 H.264 live view over UDP 9004 without switching the host
    onto the camera SoftAP.
  - `07/48 [00]` (`00`, ~1.1–1.6 s) restores SoftAP mode cleanly.
- **UDP 9004 `00/01` (version GET):** Receiver `0x1B` returns
  `ion,wms211,-0.00.29.94,202`. Receiver `0x08` does not reply.
- **UDP 9004 `07/07` and TCP 6001 `07/45`:** Both address `0x1B`.

Once credentials arrive, join the camera's WPA2-PSK SoftAP (`192.168.2.1`).

## Battery telemetry (`05/06`)

Pocket 2 pushes 40-byte battery state via **`05/06`** (from sender `0x04`)
rather than `0D/02`, both over BLE notifications and over UDP 9004
(**Captured, Status, Live-tested**):

| Offset | Type | Field | Notes |
| --- | --- | --- | --- |
| `0` | `u8` | Charge percent | `0`–`100` (mirrored at offset `3`) |
| `1..2` | `u16-LE` | Voltage | Millivolts (`7672`–`8591` mV observed) |
| `5..6` | `i16-LE` | Charging current | Milliamps (`0` on battery; `+740` to `+1171` mA while powered over USB-C, including at 100% full) |
| `32` | `u8` | Temperature | Whole °C (`37`–`55` °C observed) |
| `39` | `u8` | Active-charging flag | `0x01` while actively charging below 100% (`90`–`95`% observed); `0x00` on battery or at 100% / 99% cutoff |

## UDP 9004 datalink and live-view trigger

Pocket 2 listens directly on **UDP 9004** with **no TCP 7001 poke** (TCP 7001
is closed; **Live-tested**). The 8-byte UDP link header and 40-byte `HANDSHAKE`
body match [DUML transport](../../../protocol/duml-transport/), with the
following Pocket 2 transport requirements (**Captured, Live-tested**):

1. **Zero sequence on link packets:** Both `Packet.HANDSHAKE` (type `0`) and
   `Packet.ACK` (type `4`) carry header `seq = 0`.
2. **Periodic `HANDSHAKE` keepalive:** Repeat the 40-byte `HANDSHAKE` packet
   every ~0.5 s (every 20 ACK ticks at 25 ms).
3. **ACK-piggybacked live-view trigger (`00/00 [01 00]`):** Replace the
   trailing `00 00` of the 26-byte `ACK` body with `<u16-LE length><frame>`
   carrying a 15-byte DUML frame every ~0.5 s:

   ```text
   Sender:   0x02 (app)
   Receiver: 0x01 (camera)
   Flags:    0x00 (no reply)
   Command:  0x00/0x00
   Payload:  01 00
   ```

   In isolated bisection tests on the physical Pocket 2, omitting this single
   ACK-piggybacked `00/00 [01 00]` frame produced zero video packets; enabling it
   started H.264 video in under 1 s (**Live-tested**). `09/A8` is not used.

4. **`DATA` routing and counter:** Number `Packet.DATA` (type `5`) routing from
   the camera's last acknowledged cursor (from type `1` offset 26), with the
   1-byte `data_count` field starting at **`1`** (not `0`).
5. **Startup and presence commands:** Send the following on UDP 9004 right
   after handshake, and repeat periodically in presence keepalive
   (**Captured, Live-tested**):

| Command | Receiver | Payload | Purpose |
| --- | --- | --- | --- |
| `00/2B` | `0xF0` | `04 00` | Session keepalive |
| `03/DA` | `0x03` | `05 FF FF FF FF` | Gimbal app presence |
| `02/54` | `0x01` | Local date/time (`u16 year`, `u8 month, day, hour, min, sec`, `u16 tz_min`) | Camera clock sync |
| `07/07` | `0x1B` | (empty) | Wi-Fi module presence poll |

## Live-view video (H.264) and interleaved audio

Live view arrives as UDP `Packet.VIDEO` (type `2`) carrying Annex-B **H.264**
only (no HEVC/H.265):

- **Resolution:** `1280×720` in 16:9 modes (Video, Slow Motion, Timelapse,
  Hyperlapse) and `960×720` in 4:3 Photo mode (**Live-tested**).
- **Frame rate:** Matches the camera's configured capture rate (e.g., 24 fps
  at 4K 24 fps, ~4–8 Mbit/s observed; **Live-tested**).

Each access unit begins with a 16-byte picture header (`00 00 01 FF`, byte 8
`0x90`), with two Pocket 2 rules that differ from the simple `u32` parser used
on newer models (**Captured, Live-tested**):

| Check | Meaning | Handling |
| --- | --- | --- |
| `header[9] == 0x24` | Interleaved AAC audio packet (`0x11` is H.264 video) | Skip the entire packet when assembling H.264 access units; otherwise audio bytes corrupt or inflate frame truncation counts. |
| `header[6] == 0xFF` | 24-bit picture size encoding (observed on keyframes > 64 KB, up to ~223 KB) | Compute `size = header[4] \| (header[5] << 8) \| (header[7] << 16)` instead of reading `header[4..7]` as a standard `u32-LE`. |

Across a 62,984-packet Mimo capture (2,704 video frames, including 58 frames
larger than 64 KB and interleaved AAC packets), applying both rules decoded
all keyframes cleanly with zero decode errors (**File, Live-tested**).
