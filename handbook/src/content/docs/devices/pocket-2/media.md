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
<cursor u32-LE> <page u16-LE> 0d 01 00 ff×8 00 01 00×6 00 00 00`, initial
cursor `0x00000001`, page size `0x2D`) (**Captured, Accepted, Live-tested**).

### Multi-page pagination (handle-based cursor)

Unlike Nano and Pocket 3 (which advance a 1-based ordinal cursor by page count
with a 1-entry overlap), Pocket 2 paginates by **file handle**
(**Accepted, Live-tested**):

- Request page 1 with `cursor = 0x00000001` (newest files first).
- Request each subsequent page with `cursor = last_returned_handle` (for
  example, `0x0064000D` after page 1 returns `0x00640039`..`0x0064000D`). The
  camera returns the next `page` older entries **strictly after** that handle
  with **zero overlap**.
- Passing a 1-based ordinal cursor (`0x00000004`, `0x00000003`, `0x00000037`)
  returns no manifest chunks on Pocket 2.
- Passing the oldest handle on the card (`0x00640001`) returns a single 8-byte
  final `0x01` chunk with `count = 0` and `total_len = 8` (`00 00 00 00 08 00
  00 00`, `last = true`). Live-verified across a 57-file microSD library in 3
  pages (`45` + `12` + `0` entries, 57 unique handles, 0 duplicates).

The manifest arrives on TCP 6001 as `00/27` sub-type **`0x01`** chunks (same
10-byte `4a <type> <wlen u16-LE> <counter u16-LE> <seq u16-LE> 00 00`
sub-header, with `wlen & 0x1000` marking the last chunk). Concatenate chunk
payloads in `seq` order to obtain:

- Bytes `0..3`: `count` (`u32-LE`)
- Bytes `4..7`: `total_len` (`u32-LE`, equal to `8 + count * entry_size`)
- Followed by `count` fixed-size entries: **67 bytes** for standard `0x0d`
  queries (`e[17] = 0x31`), or **63 bytes** for quick-refresh `0x00` queries
  (`e[17] = 0x2d`, which omit a 4-byte metadata tag) (**Captured, File,
  Live-tested**):

| Offset | Type | Field | Notes |
| --- | --- | --- | --- |
| `0..3` | `u32-LE` | FAT timestamp | `(FAT date << 16) \| FAT time` |
| `4..7` | `u32-LE` | File size | Exact byte size of original `.MP4` or `.JPG` (`246` B placeholder on panorama group entries) |
| `8..11` | `u32-LE` | File handle | `folder = handle >> 16` (e.g., `100`), `index = handle & 0xFFFF` (e.g., `17` → `DCIM/100MEDIA/DJI_0017.MP4`) |
| `12..13` | `u16-LE` | Duration | Seconds (video) |
| `14` | `u8` | FPS code | Standard DJI FPS code (`01` = 24, `03` = 30, …) |
| `15` | `u8` | Resolution / RAW flag | Standard DJI resolution code on videos (`0x10` = 4K, `0x1F` = 2.7K, `0x0A` = 1080p); `0x01` on JPEG+RAW photos vs `0x00` on JPEG-only |
| `16` | `u8` | File type | `0x00` `.JPG` photo, **`0x01` `.DNG` RAW photo**, `0x03` `.MP4` video, **`0x04` panorama group** |
| `17` | `u8` | Extension length | `0x31` (49 B → 67-byte entry) for `0x0d` queries; `0x2D` (45 B → 63-byte entry) for `0x00` queries |
| `21..22` (pano) | `u8, u8` | Panorama metadata | On `type = 0x04`: `e[21]` = pano type (`05` 180°, `07` 3×3), `e[22]` = component count (`04` or `09`) |
| `23` / `24` | `u8` | Favorite flag | `0x01` starred, `0x00` unstarred: byte **`23`** on photos (after `e[22] = 0x03`), byte **`24`** on videos (after `e[23] = 0x03`) |
| `entry_size - 26` (`41..44` in 67 B) | `u32-LE` | `.LRF` proxy size | Exact byte size of the low-resolution MP4 proxy (videos only; `0` on Slow Motion clips; verified `1,432,984` B against reassembled `.LRF`) |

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
| `0x00` | Full original file (`.MP4` / `.JPG` / `.DNG`) | Supports arbitrary byte `offset` and `length`; on `type = 0x01` RAW handles, streams the full TIFF/DNG (`49 49 2A 00`, observed `95,850,898` B at 64 MP); panorama component photos replace bytes `14..17` (`01 00 00 00`) with `00 00 00 <sub_index 1..N>` (**Captured, File**) |
| `0x01` | Compact grid thumbnail JPEG | Valid JPEG (`FF D8 FF E0`/`DB`); observed `10,448` B on a photo and `2,163` B on a video (**Captured, Live-tested, File**) |
| `0x02` | HD thumbnail / screennail JPEG | Request `offset = 0`, `length = 0xFFFFFFFF`; observed `1280×720` (~28 KB) for videos and `960×720` (~220–254 KB) for photos |
| `0x0C` | Internal camera log / cache entry | Observed automatically fetched and deleted by Mimo on connect (`handle = 0x00000364`; **Captured**) |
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
- **Delete (`00/28`):** Pocket 2 omits the trailing 4-byte `01 01 00 00` suffix
  used by Nano and Pocket 3, giving a length of **`1 + 4×count + 9` bytes**
  (**Captured, Accepted, Status, Live-tested**):

  ```text
  00/28 (1 + 4*N + 9 B):
    <count:u8> <handle[0..N-1]:u32-LE> <counter:u32-LE> 00 <tail_count:u32-LE>
  ```

  Media download mode (`02/10 [07]`, `work_mode = 7`) is required: sending a
  valid 14-byte single-file `00/28` while still in live view returns
  **`0xE4`** (wrong state). Observed accepted payloads (all replied `00 00`):

  - Single SD RAW photo in Mimo (`0x0064001E`, 14 B):
    `01 1e006400 03000000 00 01000000` (Mimo capture, byte-identical to the
    live-tested single-file layout).
  - Single SD photo (`0x00640017`, JPEG+RAW, 14 B):
    `01 17006400 01000000 00 01000000` (live-tested inside `02/10 [07]` and
    confirmed removed on post-delete manifest re-list).
  - Single SD video (`0x00640018`, Slow Motion, 14 B):
    `01 18006400 02000000 00 01000000` (live-tested inside `02/10 [07]` and
    confirmed removed on post-delete manifest re-list).
  - Two SD photos in one batch (`0x00640012` and `0x00640013`, 18 B):
    `02 12006400 13006400 01000000 00 02000000` (Mimo capture, confirmed absent
    in subsequent manifests).
  - Single internal entry (`0xC0000364`, 14 B):
    `01 640300c0 00000000 00 00000000` (Mimo auto-cleanup on connect).

  Sending the Nano/Pocket 3 18-byte single-file payload
  (`01 <handle> <counter> 00 01 00 00 00 01 01 00 00`) returns **`0xE1`**
  without deleting the file because the extra 4 trailing bytes exceed Pocket 2's
  14-byte single-file layout (**Live-tested**).
