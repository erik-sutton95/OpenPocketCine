---
title: Osmo Pocket 2
description: Physical Osmo Pocket 2 (Do-It-All Handle) protocol survey covering BLE, UDP live view, camera modes, controls, and TCP 6001 media.
---

This reference records a physical **DJI Osmo Pocket 2** (with the **Do-It-All Handle**
attached) protocol survey conducted on **2–3 December 2026**, combining iOS
**DJI Mimo 2.13.4 (1000325)** SoftAP packet captures with direct live hardware
verification from an independent client. Camera `00/4F` firmware replies across
all captures reported package version **v01.03.00.10** (`01.03.00.10`). Camera
`00/01` version replies reported hardware strings `CA01 HG210.G HY` (camera
module `0x01`), `HG200` (gimbal module `0x04`), and
`ion,wms211,-0.00.29.94,202` (Do-It-All Handle `0x1B`); receiver `0x08` did
not reply.

Firmware updates can change menu and protocol behavior, so retain both the
camera firmware (**v01.03.00.10**) and DJI Mimo (**2.13.4 (1000325)**) versions
when comparing these results with another Pocket 2.

OpenPocketCine does **not** currently implement Osmo Pocket 2 support in either
app shell. This survey is an implementation reference for future core and shell
work.

The Osmo Pocket 2 has no built-in Wi-Fi or Bluetooth radio; the **Do-It-All
Handle** is required for all BLE pairing, SoftAP Wi-Fi, UDP live view, and
TCP 6001 media transfer workflows documented here.

## Find a command or capability

| Reference | Contents |
| --- | --- |
| [Command comparison](./commands/) | Model-specific command families and boundaries vs Pocket 3 and Pocket 4 Pro |
| [Connection and live view](./connection/) | BLE pairing (`0x07`) and `0x1B` handle commands, UDP 9004 datalink quirks, `00/00` live-view ping, 24-bit AVC headers, and AAC audio skip |
| [Modes, settings and telemetry](./modes/) | `02/6A`/`02/6C` + `02/10` mode switching, `02/18` video formats (`0x1F` 2.7K), `02/12` 16/64 MP photo, D-Cinelike (`0x34`), and `02/81` shot telemetry |
| [Zoom and gimbal controls](./controls/) | `02/34` continuous zoom and reset, 45-byte `04/05` attitude, `04/4C`/`04/50` gimbal modes, and the `0x06` already-in-mode reply |
| [Media library over TCP 6001](./media/) | `02/10 [07]` media download mode, TCP 6001 auth/keepalive, 67-byte manifests, `00/26` range fetches, and `00/27` chunk framing |
| [Coverage and implementation limits](./coverage/) | Verified vs unverified areas and gaps to address before shipping app support |

Shared DUML framing and reusable commands remain in the
[command catalog](../../protocol/commands/) and
[connection spine](../../protocol/connection/). The pages here record the
Pocket 2 addresses, framing differences, payloads, and evidence needed to
implement them safely.

## How to read the evidence

| Evidence | What it establishes |
| --- | --- |
| **Captured** | Observed in an iOS DJI Mimo SoftAP packet capture against the physical Pocket 2. |
| **Accepted** | A CRC-valid DUML request received a `00` reply from the physical camera. |
| **Status** | A separate unsolicited push (`02/80`, `02/81`, `04/05`, `05/06`) or GET reply corroborated the resulting state. |
| **Live-tested** | Sent independently from a non-Mimo client to the physical camera and verified end to end. The live tests used the contributor's own desktop client, which is not published. |
| **File** | Reassembled media bytes were validated independently (JPEG markers/dimensions, MP4 `ftyp`/`moov` atoms, and exact byte counts against the manifest). |
| **Unverified** | Observed only partially or not exercised on hardware; not a replay contract. |

Raw captures, device addresses, SoftAP SSIDs, passphrases, and personal media
are excluded from this reference.
