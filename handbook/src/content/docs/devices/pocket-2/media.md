---
title: Pocket 2 media library over TCP 6001
description: Media download mode 02/10 [07], TCP 6001 DUML stream, 67-byte manifests, 00/26 range transfers, and 00/27 0x21 chunk framing.
---

Part of the [Osmo Pocket 2 reference](../).
Read the overview for hardware scope and evidence levels.

## Transport overview

Unlike the Osmo Nano, Pocket 3, and Pocket 4 Pro, the Osmo Pocket 2 has **no
HTTP server on port 80** (`http://192.168.2.1/v2` refuses connections).
Instead, media commands (`00/26`) travel over **UDP 9004** while all media
responses (`00/27`) stream back as raw DUML frames over **TCP 6001**
(**Captured, Live-tested, File**).

Pocket 2 has a single microSD slot and no internal memory (`storage = 0`).

### Media download mode (`02/10 [07]`)

Pocket 2 does not use `02/0C` (`01 01 00 01`) to enter playback/media mode.
Enter media download mode with `02/10 [07]` (the camera pauses its H.264
encoder and reports `work_mode = 7` in `02/80`), and leave with `02/10 [00]`
or `02/10 [01]` to restore Photo or Video live view (**Captured, Accepted,
Status, Live-tested**).

In Mimo captures, listing and thumbnail fetches also succeeded briefly while
still in Video mode (`work_mode = 1`), but entering `02/10 [07]` frees CPU and
Wi-Fi bandwidth for full-speed transfers (~3.4–4.5 MB/s measured over SoftAP;
**Live-tested**).

### TCP 6001 connection and keepalive

1. Open a TCP connection to `192.168.2.1:6001`.
2. Send one 17-byte DUML authentication frame (**Captured, Live-tested**):

   ```text
   Sender:   0x02 (app)
   Receiver: 0x1B (Do-It-All Handle)
   Flags:    0x40
   Command:  0x07/0x45
   Payload:  00 00 00 00
   ```

3. Send a single `0x00` byte every 1 s as a TCP keepalive.
4. Feed incoming TCP bytes into a standard DUML frame parser. All `00/27` media
   chunks arrive on this TCP stream.

Serialize active `00/26` transfers on TCP 6001 (one transfer in flight at a
time) so concurrent thumbnail, preview, and download requests do not interleave.

## Listing files (67-byte fixed manifest)

Request a listing page over UDP 9004 with the same 42-byte `00/26`
`list_payload` used on newer models (`4a 00 2a 10 <counter u32-LE> 00 00
<cursor u32-LE> <page u16-LE> 0d 01 00 ff×8 00 01 00×6 00 00 00`, cursor
`0x00000001`, page size `0x2D`) (**Captured, Accepted, Live-tested**).

The manifest arrives on TCP 6001 as `00/27` sub-type **`0x01`** chunks (same
10-byte `4a <type> <wlen u16-LE> <counter u16-LE> <seq u16-LE> 00 00`
sub-header, with `wlen & 0x1000` marking the last chunk). Concatenate chunk
payloads in `seq` order to obtain:

- Bytes `0..3`: `count` (`u32-LE`)
- Bytes `4..7`: `total_len` (`u32-LE`, equal to `8 + count * 67`)
- Followed by `count` fixed **67-byte** entries (**Captured, File, Live-tested**):

| Offset | Type | Field | Notes |
| --- | --- | --- | --- |
| `0..3` | `u32-LE` | FAT timestamp | `(FAT date << 16) \| FAT time` |
| `4..7` | `u32-LE` | File size | Exact byte size of original `.MP4` or `.JPG` |
| `8..11` | `u32-LE` | File handle | `folder = handle >> 16` (e.g., `100`), `index = handle & 0xFFFF` (e.g., `17` → `DCIM/100MEDIA/DJI_0017.MP4`) |
| `12..13` | `u16-LE` | Duration | Seconds (video) |
| `14` | `u8` | FPS code | Standard DJI FPS code (`01` = 24, `03` = 30, …) |
| `15` | `u8` | Resolution code | Standard DJI resolution code (`0x10` = 4K, `0x1F` = 2.7K, `0x0A` = 1080p) |
| `16` | `u8` | File type | `0x00` photo, `0x03` video |
| `23` / `24` | `u8` | Favorite flag | `0x01` starred, `0x00` unstarred: byte **`23`** on photos (after `e[22] = 0x03`), byte **`24`** on videos (after `e[23] = 0x03`) |
| `41..44` | `u32-LE` | `.LRF` proxy size | Exact byte size of the low-resolution MP4 proxy (videos only; `0` on Slow Motion clips; verified `1,432,984` B against reassembled `.LRF`) |

After receiving the final manifest chunk, send a 14-byte completion ACK over
UDP 9004 (**Captured, Live-tested**):

```text
00/26: 4a 04 0e 10 <counter u32-LE> 00 00 01 00 00 00
```

## Fetching files, thumbnails and `.LRF` proxies

Request a file, thumbnail, or byte slice over UDP 9004 using a 48-byte `00/26`
sub-command **`0x20`** payload (**Captured, Accepted, Live-tested, File**):

```text
00/26 (48 B):
  4a 20 30 10 <counter u32-LE> 00 00
  <handle u32-LE> <01 00> <data_type u8> <00>
  <offset u32-LE> <length u32-LE>
  <22 zero bytes>
```

| `data_type` | Resource | Notes |
| --- | --- | --- |
| `0x00` | Full original file (`.MP4` / `.JPG`) | Supports arbitrary byte `offset` and `length` |
| `0x02` | Thumbnail / screennail JPEG | Request `offset = 0`, `length = 0xFFFFFFFF`; observed `1280×720` (~28 KB) for videos and `960×720` (~220–254 KB) for photos |
| `0x12` | `.LRF` low-resolution video proxy MP4 | Supports arbitrary byte `offset` and `length` (enables HTTP `206` seeking to `ftyp` head and `moov` tail) |

### Chunk framing (`00/27` type `0x21`) and 16-bit sequence slicing

File data streams over TCP 6001 as `00/27` chunks with sub-type **`0x21`** (up
to ~993 bytes per chunk, `wlen & 0x1000` on the final chunk):

- **`seq == 0`** begins with a **13-byte transfer header**
  (`<u32-LE reserved><u32-LE total_bytes_including_13><u32-LE handle><u8 0x00>`),
  followed immediately by the first payload bytes.
- **`seq >= 1`** contains pure payload bytes.

Because the chunk `seq` field in the 10-byte `00/27` sub-header is **16-bit**
(`65,535 × 993 B ≈ 65 MB`), slice large downloads and previews into **512 KB–1 MB**
range requests (matching Mimo's 1 MB slicing on video transfers). This prevents
16-bit `seq` wrap on large MP4s, enables smooth progress/resumption, and keeps
HTTP `Range` seeking responsive (**Captured, Live-tested, File**).

### Completion ACK and abort

- **Transfer complete** (send over UDP 9004 right after receiving `last = true`):

```text
00/26: 4a 24 0e 10 <counter u32-LE> 00 00 01 00 00 00
```

- **Abort in-flight transfer** (send over UDP 9004 on cancel or timeout):

```text
00/26: 4a 02 0f 10 <counter u32-LE> 00 00 <last_seq u32-LE> 00
```

## Favorites (`02/BF`) and delete (`00/28`)

- **Favorite (`02/BF`):** Pocket 2 uses the same **byte-1 On/Off** 15-byte
  payload observed on [Osmo Action 6](../../action-6/coverage/#favorite-onoff-and-independent-readback),
  not the Nano/Pocket 3 byte-11 layout (**Accepted, Status, Live-tested**):

  ```text
  02/BF (15 B):
    01 <01 on | 00 off> <handle u32-LE> <counter u32-LE> 00 01 00 00 00
  ```

  Replies `00 00`. Varying byte 11 while leaving byte 1 at `01` also replies
  `00 00` but leaves the file starred. Independent manifest re-lists confirmed
  a single-byte `00 → 01 → 00` round trip on **byte 23** for a photo and
  **byte 24** for a video.
- **Delete (`00/28`):** Sending the Nano/Pocket 3 18-byte `00/28` payload
  (`01 <handle> <counter> 00 01 00 00 00 01 01 00 00`) returns **`0xE1`**
  without deleting the file (**Live-tested**). The Pocket 2 delete layout
  remains uncaptured.
