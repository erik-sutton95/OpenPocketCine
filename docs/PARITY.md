# Operator parity

iOS is the operator-proven baseline. Android matches operator-visible behavior
unless a row lists an exception. GPU backends, Bluetooth stacks, and OS APIs may
diverge. Shipping a one-platform operator-visible change without a row here is
incomplete.

## Simplified Chinese (review only)

The iOS app translations in `ios/Translations` are review files, not a
shipped language. They depend on the shared Swift catalogs and an updated
OpenCine pin. Android resources are reviewed separately in OpenCine #585.
Shared controls use the same terminology where the behavior matches;
permission prompts and system settings follow each platform.

## Teleprompter

Both shells use OpenCine's retained script owner for the in-app Paste, TXT,
Markdown and direct HTTPS text-link import flow. Preview precedes replacement;
the accepted script stays available offline. Settings supplies the shared script
manager, and the existing live View Assist palette supplies PROMPT with the same
script, text size, speed, opacity, preview and mirror controls. Showing or hiding
the reader leaves the existing picture source and camera controls in place.
Speech recognition and spoken-word highlighting remain deferred.

See [the workflow and acceptance checks](teleprompter.md). Physical verification of the revised reader
and link-loading flow is pending on iPhone and Android.

## Shared cameras and pairing (SHELL-02)

Both shells use OpenCine's cameras model and camera/pair pages. Nearby selection
requires Continue; connection cards and the pair rail show the integration's
reported progress, approval prompt, failure and recovery actions. Add setup uses
the shared typed capability chooser; the station-network scan, password and
hotspot steps remain app destinations, and Multiview keeps its existing entry. Android
retains its current appearance; the optional iOS-style switch is unchanged.
Forgetting a camera now removes its Android Wi-Fi credentials too, matching iOS.
Saved IDs and media favorites stay unchanged; the new document mirrors legacy
records and merges edits made by an older build after a downgrade.
The same chooser also renders the station wizard's choice page. Existing failed Wi-Fi setups
reopen their password step and failed hotspot setups reopen their hotspot step. Unsupported or
removed routes cannot preselect a destination; secure credential storage remains app-owned.

Android credential reads, migration, writes and explicit Forget run away from
Main. One cooperative transaction gate on the session's existing credential cache
prevents a retired entered migration from overwriting a successor save. Forget
awaits that same cache before removing camera metadata. Credential keys, encryption
and pairing policy remain unchanged. This is Android Keystore infrastructure;
iOS retains its existing async integration. Controlled scheduling and transaction
regressions pass; physical Keystore behavior remains untested for this increment.

As on main, a saved setup's menu offers Forget only (no Rename setup), and the
cameras and empty pairing pages carry no Privacy or Terms links; Settings opens
both documents.

The iOS Personal Hotspot confirmation is still platform-specific. Cancelling or
replacing an attempt retires that prompt before a later response can reconnect.
Simulator and emulator checks cover presentation and installed-build migration;
physical pairing, station networking and live recovery remain pending under
items 18-20 in [the integration checklist](OPENCINE-INTEGRATION.md).

## Shared Multiview stage

Both shells draw OpenCine's shared Multiview stage over their existing
sessions. Operator-visible behavior is unchanged on each platform: iOS keeps
its centered camera options panel and status pill, Android keeps its per-tile
menu and status card with Reconnect and Remove. Android's disabled Record all
description now also says "A camera is not in a video mode.", which iOS
already said. The iOS camera picker's Cancel tint is the shared accent
(0x00A3E6) instead of Pocket's chrome accent (0x00A3E0). Pocket iOS unit tests
pass; of the five Multiview UI flows, the same two fail before and after the
change on the lane simulator (the palette rail is not a scroll view there).
The Android instrumentation tests drive the shared stage; on the lane emulator
the same 9 of 19 pass before and after. Physical Multiview remains untested
for this change on both platforms.

### Borrowed Live View

On both platforms the tile owns the station link, decoder and recovery budget.
Rediscovery detaches the monitor and settings editor before the identity query.
A new endpoint takes controls only after identity and registration. Pending
commands and editor pins belong to the previous endpoint. A retained frame
does not restore the repair budget.

On Android, Settings and Back use the borrowed monitor's shell. Stick input
and programmed moves require a recent presentation on the current decoder
generation. On iOS, the stage forwards scene changes to borrowed monitors.
Leaving the foreground cancels a countdown or move. Returning does not restart
the move or create a second recovery loop.

Media stays hidden in borrowed Live View. The iOS integration routes file
requests and catalog replies through the verified station. The tile pauses
picture repair during a browse and owns the return from playback.

### Shared Multiview coordinator (Plan 3)

The iOS single-camera connection also checks the Multiview journal when explicitly joining
Camera Wi-Fi. Pending cleanup and interrupted stage membership apply only to the selected
camera. Android connection handling is unchanged and has not been qualified for this case.

Both `MultiviewSession`s are adapters over OpenCine's `MultiviewCoordinator`
and its `MultiviewHost`; the stage's rules are the iOS session's. iOS changes
only where the plan settled a rule: a camera already in Multiview ends the
search at once with "This camera is already in Multiview." (before, the search
went on and ended "Could not find this camera"), and an invalid network name or
password now reads "Check the network name and password." instead of a system
error. Not visible on iOS: probe answers are tried in address order (before,
in answer order), still at most eight. Android moves to iOS:

- Tile copy and options: a failed tile reads **Connection failed · Options**,
  a connecting one its link status (Connecting normal preview, Waiting for
  video); **Live View** (not while the picture is restored), record enabled
  while the camera's record state is fresh, Auto LUT only on cameras with a
  preview, Reconnect on preview cameras and failures, and the network-only
  footnote "Remove this camera to enable group recording for your other
  cameras." The failure card's buttons follow iOS's options order (Reconnect,
  Try experimental shared Wi-Fi, Remove camera; before, Try experimental came
  first), and Remove stays available during a repair, as on iOS.
- A camera already in Multiview ends the search at once with "This camera is
  already in Multiview.", also when a rejoin finds it in another tile.
- Bluetooth discovery stops while the stage is full, or in the background with
  nothing connecting.
- The settings editor follows iOS's rule: it needs the camera's record state
  under 3 s old and no record command or Record all in flight (it closes and
  retires queued changes around a record press), no longer refuses on a failure
  message, closes when its camera connects, recovers or changes control path,
  and stays open in the background (no change reaches the camera until the
  return).
- The network check is iOS's (name 1 to 32 bytes, password at most 63).

Record all still writes "Waiting for camera confirmation" on each targeted
tile, now at each camera's send as iOS does. Android keeps on purpose, as the
handbook's Android differences name them: 24 probes a batch, the early identity
read (kept through a lost join reply so Reconnect only searches again), the
decoder rebuild after Live View and repair only while a tile surface is
mounted. The instrumentation tests drive the adapter (a test-only tile reset,
the background test on iOS's rule); they compile but were not run on a device.
Physical Multiview remains untested for this change on both platforms.

### Multiview connect and recovery (December 30 hardware pass)

Both shells behave the same; the rules are in OpenCine's coordinator, watchdog and DJI
integration. Tested in unit and loopback tests, not yet with cameras.

- **Playback.** A tile whose camera reports playback sends the exit, holds enables and repairs
  until the bit clears, then enables once. Disconnecting from Media (and so opening Multiview from
  it) leaves playback before the link closes.
- **Way out.** Reconnect replaces a running repair and Remove cancels a connect or a repair at
  once. Neither is offered while a record command waits for its confirmation.
- **Finding a camera.** After an accepted join the search repeats for 60 s with the seconds left
  in the tile. An address another tile is checking is waited for, not skipped. A deferred pairing
  and a dropped Bluetooth link are tried three times, three seconds apart, by the rule the iOS
  single-camera connection uses (`CameraLinkRetry`); Android's single-camera connection still
  tries once. iOS now sends the one `53/10` wake for a missing `07/07` reply as Android does. A
  failed rejoin uses the rest of the repair budget. A duplicate camera and a refused join stay final.
- **Network limits.** Nano and Action 6 have their bands in the DJI profile, with evidence; every
  other body has none. A refused join names them, and the setup checklist shows them while such a
  camera is nearby. Android only: a warning when the phone is on 6 GHz (iOS does not report it).
- **Picture.** Reordered video packets are put back and doubles ignored, in the single-camera view
  too. A tile asks for a keyframe on a lost picture before it rebuilds a decoder, and shows
  "Restoring picture" only after 1.5 s. See [feed-watchdog.md](feed-watchdog.md).

### Shared Multiview screen (Plan 4)

On iOS and iPadOS, a tile's full-screen Live View hosts its own Settings and Media pages,
hides the system status bar and returns to the grid when the tile releases the monitor.
This fixes SwiftUI presentation only. Android navigation and camera ownership are unchanged.

Both shells now render OpenCine's shared `MultiviewScreen`: the stage, the Add camera list, the
network wizard, the camera settings popup, borrowed Live View and the close and cleanup prompts.
`MultiviewSession` is its `MultiviewScreenHost` on each platform and keeps only what Pocket has:
the tile pictures and backdrop, the readings, the settings editor and its controls, Live View and
the wizard's Wi-Fi values. iOS is the reference and does not change visibly (layout, copy, order
and accessibility identifiers are its own, now in OpenCine). Android moves to iOS:

- The settings popup's rail follows iOS's order and titles: ISO, SHUTTER, EXPOSURE, WB, FOCUS,
  APERTURE, MODE, FORMAT, COLOR, AUDIO (before, mode came after color and the titles were mixed
  case); camera tabs show upper-cased ("A · CAMERA 0"). TalkBack still reads them mixed case, as
  VoiceOver does: "A · Camera 0", "Shutter", "Exposure"; the ISO tab now reads "Iso", iOS's label
  (before, "ISO").
- The popup keeps the editor across a record start or stop (mode, format and color lock, as on
  iOS; before, the editor closed and reopened). While a camera's controls are not ready it reads
  "Waiting for camera controls…" (before, "Camera settings are available when its connection is
  ready."), and with the editor open but no control path "Controls unavailable". The rail and the
  lock follow the editor's own status, as before; the editor's command note sits under the
  popup's status line ("Locked while recording", "Controls unavailable"), as on iOS.
- The popup's close button no longer plays the selection haptic, as iOS's has none.
- The locked Shared Wi-Fi page carries the network's saved password, as iOS's does.
- With no camera on the focused slot the program readouts are empty instead of dashes.

Android keeps on purpose its per-tile menu and failure status card (Compose's look), the wizard's
Wi-Fi name permission and its network path binding by source.

On a private iOS simulator the 59 Multiview unit tests and the six Multiview UI flows (with the
network wizard flow) pass before and after; the UI review screens match apart from animation
phase (the recording tally, the record button's glow and the glass over them) and one keyboard
transition in the wizard. Android's Multiview unit tests and lint pass; the instrumentation tests
compile but were not run on a device. Physical Multiview remains untested for this change on both
platforms.

### Multiview AUDIO admission continuation

Android's Multiview settings categories now require the tile's typed AUDIO control to be
supported and writable, as well as the existing video-mode rule. Losing the borrowed session's
known camera removes AUDIO even while the tile retains its last identity. Unknown, unsupported
and read-only controls never admit this editor. Actual Android borrowed-session regressions and
the paired iOS typed sheet projection pass on the task candidate. The existing iOS category
policy stays unchanged in this Android-only continuation. Physical behavior remains untested.

## Shared operator settings ownership (P2)

Both shells now compose the shared operator settings page and typed section
owners. View Assist cards follow the available width, using one column on a
narrow page and two when both columns can retain their touch targets. Existing
Pocket preferences, DJI actions, source calibration and clean-view pins remain
unchanged. iOS keeps its implemented feed sharing and account actions; Android
Sharing and Frame.io remain unavailable as recorded in the Operator Setup row.
Automated consumer checks pass on both platforms, including 40 affected
native iOS tests and three original UI flows. Physical settings checks remain
untested for this increment on both platforms.

Pocket requests joined settings tab edges on both platforms. The shared page
adds an optional spacing value with its existing six-point portrait default;
Pocket explicitly supplies zero. Swift applies this value in both orientations;
Compose keeps its already joined landscape column. Existing Insta and Nikon
callers retain their defaults. The original Pocket Swift owner also used a
six-point gap, so the original joined-edge UI test failure is recorded as a
separate contract correction, rather than attributed to the shared adoption.
The unchanged UI test still requires adjacent edges within 0.5 points and
44-point minimum targets. The unchanged test passes in portrait and landscape
on the private simulator. Android consumer checks pass; physical settings
layout remains untested on both platforms.

Pocket's Bluetooth Remote Shutter is opt-in on both shells. An absent preference reads off;
explicit saved on and off choices are preserved. On iOS, delayed volume reports are ignored
unless their captured value still matches the live system volume, preventing a stale report
from becoming another record toggle after debounce. The portable stale-event regression and
Pocket iOS preference tests pass; Android instrumented and physical checks remain pending.

## Reference frame

Both shells use OpenCine's Reference: the REF tray button (`layers` glyph), its inspector, the
playback "Use as reference" chip and the split divider come from shared code with one copy table.
Saving from Media shows the reference on the next compatible live picture on both shells, and an
unknown live aspect counts as not compatible. There is no exception. Physical checks remain
pending.

## Apple transaction ownership (P2)

The iOS control exchange now lives in OpenCineDJIApple. This Apple OS workflow keeps the
existing reply routing, pairing/Wi-Fi order, 300ms retransmit, 2s settlement and ordinary/zoom
coalescing cadence. Kotlin retains its existing integration owner and portable DJI contract.
New iOS receipt regressions reject presentation-pin confirmation and unknown recording idle;
legacy busy-state settlement and recovery policy stay unchanged. Manual timing and a
SIMULATED actual UDP peer exercise cancellation and transport lifetime. Physical Bluetooth,
camera Wi-Fi, recording/control and recovery checks remain untested for this increment.

## Apple picture-recovery ownership (P2)

The iOS serialized repair and negotiated-picture deadline now live in OpenCineDJIApple.
Media changes picture intent without canceling admitted endpoint negotiation; a genuine
current-transport failure still hands off to existing bounded session recovery. The same
owner queues media return through a nil-driver gap and fences retired attempts from a
successor. Polling remains 100ms, default picture deadline 16s, and existing held-cycle
history survives local reset. Native picture/watchdog/gimbal actions and full connect,
credential, journal and gallery policy remain app adapters. Kotlin retains its existing
integration scheduler; no portable contract or camera command changes in this Apple-only
increment. SIMULATED/manual timing and native consumer checks do not qualify physical
BLE/Wi-Fi/recording/recovery behavior, which remains untested for this increment.

## Connection regression follow-up

The shared DJI capture port now publishes actual shutter, EV, focus and zoom reports
separately from pending HUD pins on both platforms. Common duration edits require
reported Manual exposure and the camera's shutter choices; explicit legacy
Speed/Angle mode selection keeps its existing policy. Common zoom uses the same
colour-hop and latest-value command pipeline. Measured iris is read-only, while
Auto/Starburst remains an integration panel. New native regressions prove report
versus pin, mode admission and unsent colour-hop target replacement. Physical
Pocket 3/4/4 Pro format/zoom and Action 6 iris checks remain untested.

The [connection stress matrix](connection-stress-testing.md) is shared maintainer
tooling for both platforms, with the same evidence and teardown contract. It
ships a script interface and local agent mailbox. Separate native feed runners
now target both platforms: iOS overlaps existing loss/burst/output suppression
with its UI scenarios; Android combines local video loss with Settings/ISO SET
pressure, joystick input and lifecycle changes. Android does not yet match iOS
assist/rotation/changing-settings or opt-in recording coverage. Its fault hook
is Debug-gated, and cumulative cadence snapshots preserve existing windows.
The [September 22 campaign](audits/2026-09-22-connection-stress-campaign.md)
reproduced delayed Android picture recovery under local loss; no complete
all-action overlap run passed. The later USB-connected
[iPhone follow-up](audits/2026-09-22-iphone-connection-stress.md) passed a
five-minute steady baseline and five impaired-feed/Media-return cycles, and
reproduced delayed foreground and overlapping-fault recovery. Stronger gimbal
throws, ISO/WB sweeps, matched automatic/Media recovery probes and the verified
attachment launcher are iOS-only test tooling; Android does not yet have
equivalent workloads. Separate
Android host experiments exercised actual Wi-Fi interruptions with Settings
taps; these are not native matrix adapters or congestion qualification.
Complete overlap qualifications and the matrix's native adapters remain
pending. Unsupported paths remain explicit coverage gaps.
The portable chaos suite does not cover Android's still-local SET mailbox;
consolidation is tracked in the guide. No operator-visible shell behavior changes.

Android's GATT initialization checks native request admission and advances the
existing tolerated descriptor fallback through both characteristics before
arming pairing. Failed local registration of required FFF4 notifications or a
rejected arm write fails promptly; optional FFF5 notification registration may
fall back. Readiness still requires the successful arm callback. The ten-second
setup deadline is unchanged. This is an Android adapter correction:
CoreBluetooth exposes different asynchronous setup
APIs. Stage diagnostics contain no camera name/address. JVM regression proof is
separate from physical qualification, which remains pending for this correction.

Android's frame-transit diagnostics retire pending output stamps on each LIVE
keepalive even during Media browsing. Report publication and live recovery stay
suppressed while browsing. This bounds Android-specific diagnostic bookkeeping;
iOS has no equivalent stamp set. Current combined-device qualification remains
pending.

The [September 20 audit](audits/2026-09-20-connection-regressions.md) covers both
shells' compressed admission and bounded first-picture/control-grace recovery.
Android's Kotlin fallback matches the portable policies. Android additionally
fences admission and scheduled drains by endpoint epoch so retired work cannot
consume a replacement keyframe. Decoder input also checks source owner/epoch
inside its existing lock to reject an already-admitted retired callback. Both queues preserve repair demand when an old
retained IRAP precedes an unresolved loss.

The iOS startup-cover correction needs no Android equivalent: Android already
shows waiting only while `hasPicture` is false. iOS now keeps warmup completed
through an established-feed stall and resets it on disconnect; FPS aging and
RECOV remain independent. Automated regressions are available. Physical
qualification is partial on both platforms; the
[physical follow-up](audits/2026-09-20-physical-connection-followup.md) records
the exact tested source, successful cadence segments and failures.

Both shells require a real initial command window after the handshake before
registration. Both also carry explicit compressed reference loss to the existing
watchdog so an established feed can repair on the next eligible tick. Ordinary
startup/IDR holds do not acquire early repair authority. Readiness, motion,
command/GOP grace, cooldown and the fresh-picture deadline remain shared.

Both media-return loops use one accepted live start and the existing bounded
picture deadline. Media generation changes retire old live-picture waits while
preserving active endpoint negotiation; the return owner uses the serialized
feed-recovery slot. A genuine negotiation failure still escalates. A retained
image or a handshake alone cannot complete recovery.

## Media manifest pagination

Both shells now apply the Osmosis media-list corrections together: ACK group 1
advances from command replies and media-download telemetry without rewinding;
`0x27` completion is tracked per request counter; SD and internal stores keep
independent cursors and store-qualified identities; plausible header count,
decoded count and the `0c 01 0d` marker decide whether to keep paging. The
initial playback-held empty-SD answer is retried once for Nano's mount race.
Playback storage pushes cannot erase a known SD capacity or infer a one-store
topology, and the live-only Selfie Flip GET pauses while playback is held.

Portable Swift and Android JVM regressions cover the shared decisions. Physical
qualification is still pending on iOS and Android: exercise empty SD, internal
only, both stores (including duplicate paths), more than 45 items, a final full
page, delete/reload, and return to live view while checking 40 Hz ACK continuity.

## Photo LUT View Assist

Photo and Live Photo use Normal / Rec.709 for live LUT selection and image
measurement, even when camera status retains a video log profile. Both shells
hide manual DJI log conversions and bypass technical conversions, including
legacy custom log slots. Creative looks, generic imported Custom files and
the Rec.709 custom slot remain usable. Entering Photo preserves the saved LUT
selection and enable preference; returning to Video resolves that selection
against the video profile. Clip playback keeps its own color profile.

The iOS engine regression uses a synthetic scene whose pixel range previously
triggered D-Log2 inference in Photo; it now retains Rec.709, while the Video
fallback still infers log. Shell tests also cover saved selections and clip
playback isolation. The physical iPhone retry passed the Photo catalog checks
(Creative/Custom available, log conversions absent) and observed picture progress.
The later return-to-Video check remains pending: the feed stalled and the
intermediate TimeLapse command received no ACK, so its bounded pin expired back
to the reported Photo value. Android has no attached physical device. This does
not qualify sustained live-picture performance.

Before changing an operator-visible surface, read this file. Ship both shells or
write the exception in the table in the same PR.

| Surface | Must match | May diverge | Verify |
| --- | --- | --- | --- |
| Voice control | Arm from the monitor's last View Assist tool. Start, Stop and preset recall have independent switches. Listening is on-device, pauses in Settings, and resumes only for the same live camera. Start and Stop act right after the phrase, before the recognizer's final result, and once per utterance. While listening, the note under the status bar always shows what to say, the words heard, the taken command (check and haptic) or the camera's answer. | Android needs an on-device speech service and may end listening after an utterance, depending on the service. iOS closes the phrase at the pause in speech; Android cannot, and acts once an interim Start or Stop stands unchanged for 0.3 s. | Check the delay from the end of the phrase, record state, preset order, disabled actions, Settings return and stream microphone handoff on both platforms. |
| Page navigation | Return through the current overlay, selection or page without triggering camera actions. | User-approved Android exception: Settings, Media library and pairing omit large page-level Back buttons and reclaim their space. Android system Back / back gesture owns return navigation; contextual Close, Cancel and nested workflow actions remain. Photo/video playback restores its visible return control on both platforms. iOS keeps its other page Back buttons. | Android physical navigation checks; iOS unchanged. |
| Shooting-mode capture | Photo (`05` / `17`) and reported Live Photo (`4D`) use still controls without recording confirmation. Hide video color, FPS/angle, codec/bit-depth, timecode/duration and audio surfaces; retain photographic controls and saved assist preferences. Low-Light / SuperNight (`28`) remains video. Mode, recording, connection or lock changes dismiss stale panels/confirmation; current camera capabilities constrain format selection. Pocket 4 Pro index `13` displays 200p, with its captured Slow Motion trailer. | Native picker rendering. Regular Pocket 4 remains unqualified by the [Pocket 4 Pro Mimo survey](../handbook/src/content/docs/devices/pocket-4-pro/index.md). Standard/SuperPhoto editing, timers and storage UI remain separate follow-up work. | Physical iPhone + Pocket 4 Pro: Photo chrome in portrait/both landscapes, 3× SlowMo 200p readout and picker ceiling, live-frame progress and return to Video passed automated XCTest (2026-09-15). No capture was triggered. Android physical qualification remains pending: no device attached. |
| Connection FTUE and spine | BLE → SoftAP → UDP; **enable-once**; ephemeral local port; arm `0x02` on handshake ack (Mimo HEVC at join+17 ms; enable is later PLI); disconnect drops driver + decoder; session recovery holds last frame. Replacement UDP endpoints negotiate a fresh handshake/register/subscribe before one caller-owned enable; socket readiness is not peer migration. Pocket 3 first picture: wait for the legal FORMAT table, one 1080→boot `0x02/0x18` after a black enable, then one `0x09/0xa8`. Not Pocket 4. Xtra rebrands bind UDP **10004** with no TCP-7001 poke. Join Wi-Fi names VPNs / ad blockers on both shells; WAITING FOR LIVE VIEW repeats `LocalVPNFilter.liveHint` after 8 s with no picture when a local VPN is on. | iOS `NEHotspotConfiguration` vs Android `WifiNetworkSpecifier` + `bindProcessToNetwork`; Network.framework vs Android sockets. Android identifies Xtra by BLE MAC OUI `EC:9E:EA`; iOS has no MAC and uses the advertised name (`xtra` / `edge`). Android SoftAP `onLost` starts `SessionRecovery`; iOS samples absent camera path plus stale video at 1 Hz, with an eight-second reassociation grace before full recovery. Android VPN detect is `TRANSPORT_VPN`; iOS is CFNetwork scoped tunnel names (also fires for Private Relay `utun` — live hint still waits 8 s). | **physical** both |
| Discovery permissions | First run asks only for what the Bluetooth scan needs; a permission Android no longer prompts for opens the app's Settings page. The first pairing step tips "Before pairing, turn off DJI Frame Tap and force quit DJI Mimo."; after 20 s of scanning with no camera, **Still looking** says "Turn off DJI Frame Tap and force quit DJI Mimo on every phone near the camera. Make sure the camera is on and activated, then move closer."; a pairing or datalink-handshake failure ends with the same Frame Tap and DJI Mimo sentence. Scan start/stop/failure and advert counts are journaled; the report header lists radio and permission state. | Android: Nearby devices (`BLUETOOTH_SCAN` neverForLocation + `BLUETOOTH_CONNECT`) on API 31+, fine Location plus Location services on API 29-30; precise Location only for this phone's Wi-Fi name (Wi-Fi / Hotspot setup, Multiview). `WifiNetworkSpecifier` joins need no runtime permission and nothing needs `NEARBY_WIFI_DEVICES`. iOS asks Bluetooth once through Core Bluetooth. The Frame Tap and DJI Mimo wording is identical on iOS. | Unit tests for the permission decision. **physical** pending Android. |
| Saved camera home | PAIRED and NEARBY groups, full-width camera rows, selected-row progress and Cancel, Pair new camera and global Media/Settings actions. Pairing selection advances with Continue; reported connection phases remain authoritative. | Multiview opens with one tap on both shells; iOS holds its header button for Watch a feed. Android sharing remains deferred. | UI 2.0 simulator/emulator checks; physical qualification pending. |
| Gimbal drawer | Trailing inspector with Mode / Speed / Ramp; full landscape height and bounded portrait height. Motion Control footer retains existing experimental editor and actions. Capability hides this surface on bodies without a gimbal. | Native option controls and compositor implementation. | UI 2.0 simulator/emulator checks; physical qualification pending. |
| Phone Control and saved paths | One Motion Control card with Phone and Waypoints tabs. Phone steering, measured pan/tilt and supported zoom, one local save per camera, optional delay and armed gamepad R3. Camera REC stays separate. A start that is refused names its gate, offers Switch to Follow in FPV and Direction Lock, and logs what the camera last reported. A gimbal that does not follow stops the run. | Core Motion and Android rotation vectors feed the same rear-camera direction convention. iOS also turns AirPods head tracking off at the start. | [Experimental, tested on iOS and Android with additional checks pending](programmed-moves.md#phone-control-and-saved-paths). |
| Live chrome | DISP 1/2 maps, Field Monitor geometry (portrait 3×2 camera values, landscape row, fit/fill, corner controls), picker chrome, record as bottom sheet, zoom chip, gimbal 1–5 gain, expo stick throw (on-screen and a connected game controller), stick pan picture-relative (invert pan on rotate-180 at settle, not joystick 180; extra-mirror = TT180 && Selfie Flip off; MIRROR assist XORs), rec lamp `pressShutter`. Game controller (discussion #159): selected Left/Right stick is the gimbal stick (Left by default); Cross/A records (skips the rec-confirmation sheet); Circle/B recenters; Square/X is rotate-180; Triangle/Y tracks a face in frame or cancels; L1/R1 jump zoom out/in (out does not wrap to tele); L2/R2 hold-to-zoom (deeper trigger is faster); D-pad up/down ISO, left/right shutter; shutter-angle readouts follow the resulting camera value. Controls offers a saved Gimbal joystick Left/Right choice. Toast Gamepad connected/disconnected. Unplug rests stick and zoom. Controls **Gamepad** row is Connected / Not connected. Limit haptic is a rising-edge pulse after the head moves then stalls (phone plus controller rumble). Mapping, extra deadzone slider, and Linear/Smooth/Cinematic curves are not a Controls picker (fixed map; existing 0.08 deadzone + expo + 1–5 gain). iPad hides the system time / battery bar (HUD chips stay). Control toast parks under the mounted top bar (DISP 1 / operator-shown status bar) and on the feed edge when that bar is off (DISP 2). | iOS compositor-owned material vs Android composited translucent tint (no backdrop frame capture); Lucide icons plus the exact custom View Assist catalog. User-approved Android exception: hide both system bars in live view and photo/video playback; other pages hide the status bar while retaining system navigation (buttons or gestures, as configured on the phone). Chrome reserves navigation and display-cutout insets; the platform owns transient status-bar reveal. DualSense rumble uses `GCDeviceHaptics` on iOS and the pad `Vibrator` on Android (phone vibrator if the pad has none). iOS binds `GCController`; Android `KeyEvent`/`MotionEvent` plus `InputManager` for connect. Both shells GET Selfie Flip pid `0x0038` ~1 Hz on the live UDP ACK pump (untracked; not the shared `0x8E` SET/GET waiter) and echo pktType-`0x03` seq in window-ACK group 1 so those replies do not stall. A keepalive BLE Flip GET fires when UDP replies go stale (≥2 s). | **physical** both |
| Live streaming (RTMPS) | The shared OpenCine surfaces in OpenCine `docs/streaming/ui-contract.md`: the Live stream card on the Settings Sharing tab, and the Go live control at the top center of the picture with its status, notice and warnings. One camera only: the root Live View's, never a Multiview tile's borrowed Live View (no program strip). Camera Wi-Fi blocks Go live; a shared Wi-Fi network and the phone's hotspot allow it. Starting or stopping never sends a camera command, except with 1080p from camera (below). Leaving the app ends the stream and offers a restart; the screen stays awake while live. | Android first (OpenCine RTMPS part 3); the iOS shell adopts it with OpenCine's Apple live stream UI. Android exception until OpenCine's `OperatorSetupApp` carries the live stream source: the Settings card is not shown yet, so no key can be saved and the Go live control stays hidden. | Route mapping unit test (`PocketLiveStreamTest`). **physical** pending Android. |
| Live streaming: 1080p from camera | With a body declared able to publish its own stream (Pocket 4 Pro), the Live stream card offers **1080p from camera**; with no saved shared network it shows disabled with a pointer to the camera's Wi-Fi setup. With one: the camera joins the network and publishes 1080p to the phone, the phone relays it outward without the LUT and with the camera's sound (no microphone prompt). Go live asks first when the phone's hotspot is off, releases the camera from monitoring, shows the relayed picture full screen with the stream controls and the camera status line, and hands the camera back to the normal connect flow on Stop. A stream that ends with a notice keeps that screen until the notice is dismissed. Stop, leaving the app and quitting end the camera's stream first. Pocket 4 and Pocket 3 stay hidden until their hardware pass (no experimental switch yet). | User-approved Android exception until the Android hardware pass: the choice is hidden on Android (OpenCine's Android relay ships hidden). | Host tests (`LiveStreamHostTests`); OpenCine coordinator and provisioning tests. **physical** pending iOS (owner checklist), Android later. |
| Assists | Toolbar 1:1 (LUT, PEAK, FALSE, ZEBRA, WAVE, PARADE, HISTO, VECTOR, LIGHTS, ND, AUDIO, GUIDES, GRID, CROSS, DE-SQ, MIRROR); collapsed palette ranked by use; expanded catalog; leading options inspector; WAVE hold-without-drag opens options; scope plate metrics (`ScopeMiniChrome`); ND is a small HUD chip that first opens in the center, directly draggable like other scope panels; long-press Units switches Stops / ND32 / ND 0.3 (suggestion only, not a SET); number fields in those options (Zebra Highlight / Midtone) lift above the keyboard; number-pad Done dismisses the pad (tap outside still dismisses the popup). GUIDES / GRID / CROSS map to the recorded picture rect (1:1 is the square inside a 16:9 live well), not letterbox padding. | Metal vs Vulkan vs GLES; Vision vs ML Kit Face Detection; native compositors; inspectors reuse existing scope products and bounded source samples | Existing effects: **physical** both; new chrome: UI 2.0 qualification below. Guide-to-picture geometry: core tests; **physical** pending both. |
| Camera SETs | `CameraSetMailbox` fire-and-forget + 300 ms retransmit + 2 s settle; missed ACK does not revert HUD. FORMAT pin holds the chip/sheet until `cam_video_param_v2` reports the pair — other HUD copies are not confirmation. Empty `camcap_shutter` uses a documented video ladder (not the live 1/N alone) so Speed and Angle can SET; a published table still wins. WB `0x02/0x2C` Auto keeps tint (`00 00 00 <tint i16>`); Custom is kelvin+tint; one in flight (100 ms coalesce). COLOR drum follows the body (D-Log2 is Pocket 4 Pro only; Pocket 4 Normal/HDR/D-Log; Pocket 3 Normal/HDR/D-Log M; Nano 8-bit/10-bit/D-Log M). Auto ISO range floor is 50 on Pocket 3 / Pocket 4 and 100 on Pocket 4 Pro (wide); SET bytes unchanged. ISO D-Log ↔ D-Log2 hop; audio blobs and tap-focus stay round-trips. Two genuine SET timeouts in 5 s may rebuild UDP only when video **and** status are stale (encoder-pause with young `0x01` must not tear the socket). | JNI vs Swift `fireCamera` | **physical** both. Pocket 3 empty-cap shutter/FORMAT: core tests; physical pending. |
| Camera control seam (CORE-02 candidate) | ISO, white balance and record start/stop go through the OpenCineCore seam `session.control`. An ACK is acceptance; only the camera's own status confirms; a settle with no ACK or matching status is a timeout, never success; a NACK is a camera refusal. Rec lamp, gamepad and watcher toggles become an explicit start or stop from the reported state; start while recording (or stop while idle) sends nothing; unknown record state is refused with a control note. | iOS `status` stays camera-reported for these controls and shows a pending WB request through `pendingWhiteBalance`. Android keeps its optimistic HUD ISO/WB values and the seam reads separate camera-reported values. Apple Watch rec resolves the same way (iOS only). | Unit tests both (`DJICameraSessionAdapterTests`, `DjiCameraSessionAdapterTest`). **physical** pending both. |
| Zoom | Pocket 4 Pro single tap cycles 1× / 3× and double tap cycles 6× / 12×. Other cameras retain their supported single-tap stops. Hold opens the continuous logarithmic dial through the same coalesced pinch path and safety checks. Supported body stops: Pocket 4 Pro 1×/3×/6×/12×; Pocket 4 1×/2×/4×. Nano is a fixed 1× prime (DJI spec): `supportsZoom` is false, so the chip, disc, pinch and gamepad zoom are hidden or inert and no `0xB8` SET is sent (#413). Pocket 3 is per-FORMAT and measured on a body — 1080 1×/2×/4×, 2.7K and 2160 1:1 1×/2×/3×, 4K and 3K 1:1 1×/2× (see Pocket 3 zoom ceiling per FORMAT). A FORMAT whose ceiling is below the held stop walks the chip back and says so once — `4K caps zoom at 2×` — instead of dropping silently. SlowMo / TimeLapse / SuperNight drop digital zoom (Pro keeps 1×/3× optical). `CamFov` hybrid readout; pinch clamps to that max at 20 Hz without ACK wait. Idle D-Log2 hops to D-Log on the first step off 1× (`0x02/0x42`) and **holds every `0xB8` until `cam_image_effect` is D-Log** — color ACK and an optimistic HUD pin are not enough; the body ignores zoom while still D-Log2. The chip stays at live 1× until that hop lands. While rolling in D-Log2 the chip is gray (0.4, same as lock) but still hittable: tap and pinch toast `Can't change color while recording — D-Log2 can't zoom` and send neither zoom nor color. D-Log / Rec.709 / HLG still zoom while rolling. Chip / pinch must not drop the live picture (same-raster VPS is not an IDR hold; 4 s watchdog grace while the lens slews). | Hit-testing over SurfaceView vs SwiftUI | **physical** both |
| AE / AWB lock | Still long-press (0.6 s, haptic) then lift on the feed locks Auto exposure: core `AutoExposureLock` pins `@16` ISO (nearest whole stop) and applied shutter as Manual; yellow focus box with `AE-L`; EXPOSURE tile reads `AE-L` and its drum adds `AE-L` left of Auto (Auto unlocks; Manual only drops the lock, no SET); sun + lock-open unlock key beside the focus recenter key while locked (portrait: right of the View Assist column, `FieldMonitorLayout.aeUnlock` / `MonitorLayoutPolicy.aeUnlock`), returning to Auto. The hold haptic fires only when a lock is possible; track arming is silent on both. Exposure-mode choice, shooting-mode change (unlock is sent first), disconnect or an Auto report clears it. WB Mode drum and WB quick dial add **AWB Lock** left of Auto while Auto reports `cam_image_effect` `@5`: Custom at that Kelvin snapped to core `WhiteBalance.kelvinLadder` (2000–10000 K, 100 K; the drum on both), same tint. Core `AutoWhiteBalanceLock` keeps AWB Lock selected (tile `AWB-L`, sheet opens on Mode) until Auto / Custom / Kelvin / tint is chosen (Custom at the same value sends nothing) or the camera reports another mode or Kelvin. No native `0x02/0x68` lock (no captured clear). | Android reads capture / holds / AWB target through JNI `exposureLockDecision`; iOS calls the core directly. | **physical** pending both |
| Focus box lock | A still long-press (0.6 s, the AE-lock hold) that starts on the tap-focus box (its side plus a 14 pt margin) toggles a lock instead of AE lock: heavy haptic, lock icon at the box's lower corner, VoiceOver/TalkBack announcement. While locked, feed taps do not move focus (control note "Focus box locked. Long-press it to unlock."); long-press+drag tracking, AE lock elsewhere and the focus recenter key still work, and recenter or disconnect unlocks. | Android mirrors `LiveFeedFocusGesture.hitsFocusBox` in Kotlin. | iOS: unit tests (`LiveFeedFocusGestureTests`); Android: `TrackingBoxTest.pressOnTheFocusBoxHitsItWithAFingersMargin`; **physical** pending both |
| Tracking | Long-press+drag search box `0x02/0xA6`; tap face bracket → ActiveTrack; green cancel X and focus-reset. Gamepad Triangle/Y tracks the AF-C face in frame, or cancels if already tracking. | Vision vs ML Kit Face Detection | **physical** both |
| Motion Control speed | No operator rate calibration. No artificial speed ceiling; duration controls retain a 0.5 s floor. Native maximum repeatable speed is not yet qualified. Takes (and iOS head tracking) run on Fast with tilt unlocked and restore the operator's Speed / Tilt locked 1 s after release or on disconnect. Native pitch is planned from the live pose at Start. | Both shells | **physical** both |
| Head tracking | iOS: Controls **Head Tracking (Experimental)**, off by default. A Lucide compass above the right-side joystick cluster is **Calibrate Head Lock** (VoiceOver / settings keep that name). It captures shared forward from a still head and fresh native camera pose. The same 44 pt control becomes a square STOP. Nose direction maps to native pan/tilt targets; the native command horizon is 100 ms. Roll is readout only. STOP clears Head Lock. Manual control, Motion Control takes and inactive scenes take priority. Stale measurements and callbacks cannot keep driving. One motion request owns permission-pending startup; missing samples show motion/permission guidance and an explicit retry. Scopes may sit beneath the compass in either orientation. | Android has no AirPods IMU — no Controls row and no live compass. Layout helpers still park a `headTrack` region above the cluster. Native head response remains under physical qualification; [contract](head-tracking.md). | **physical** iOS |
| Watch companion | Apple Watch: live preview, timecode, storage, camera battery, rec/shutter. Phone is the radio. Rec on the wrist skips Record Confirmation (same as gamepad Cross/A). | iOS only. Wear OS later. No complication, no phone battery on the wrist, no Digital Crown gimbal. | **physical** iOS + Watch |
| HDR display | Operator Setup → Display **HDR display**, off by default. Outdoor panel brightness, not a grade: WAVE / HISTO / PARADE / VECTOR / zebras / false color still read decoded camera codes. Screen recording and AirPlay drop back to SDR so the file is not HDR-boosted. Does not change camera COLOR or recording. | iOS: EDR Metal present (`rgba16Float`) plus window EDR; `UIScreen.isCaptured` forces SDR. Android: window `COLOR_MODE_HDR` / API 35 headroom; API 35 `ScreenRecordingCallback` forces SDR. GPU backends differ. LCD / non-HDR panels no-op. | **physical** both |
| Operator Setup | Seven tabs (Link, Sharing, View Assist, Controls, Display, Storage, System); Display includes HDR display; Field Monitor solid cards; bundled Sora and tabular digits; landscape navigation rail / portrait scrolling tabs; NOTICE legal | Frame.io row is “Not configured” until iOS keys exist. Sharing browse / advertise / join / control is **iOS-only** (Bonjour `_opc-mon._tcp` on the same camera Wi-Fi, no peer-to-peer discovery or streaming; host Wi-Fi QR join code). iOS uses bounded encode admission and independent per-watcher video windows ([relay performance](watcher-relay.md)). iOS watcher now reuses local monitor assists/scopes, telemetry, REC tally, fitted focus, token-gated camera controls, and bounded reconnect. Android Sharing stays Coming soon until its relay, monitor, and join flow are implemented. | **physical** iOS for Sharing; both for the other six tabs |
| Media | Camera catalog, SoftAP HTTP cache, 720p LRF/XRF proxy playback, View Assist parked on the live Field Monitor assist slot, LUT / PEAK / FALSE / ZEBRA grade that proxy (identity player + overlay/replace feed), live HEVC held while library or Operator Setup covers the monitor (do not drop pktType `0x02` ingest, #177; Android keeps the SurfaceView attached under that overlay, #248). Next/prev keeps the processed-feed host so an armed LUT rebakes the new item without cycling the chip. Shot color lives in the media cache (`color.json`) so Auto LUT works disconnected. **Proxy** tag when only the 720p sidecar is on the phone. Storage **Full Resolution Caching** (on by default) also caches the original on open. Playback LUT replace hides the identity player once the GPU owns the cube (live already does). Pocket 3 `/v2` is always storage 0 (single microSD), even when the list handle has the internal bit. Newest catalog page lists even if `0x02/0x0c` ACKs E0 after a take; older pages still need playback. Every `/v2` request goes to the connected camera's address; on a Wi-Fi or Hotspot setup the camera is asked once per connection whether it serves its files there (3 s, never while recording), and while it does not, Media lists only the clips that play from the phone (an original or a proxy), with a notice that counts the hidden ones and the way to the camera's own Wi-Fi. | Frame.io upload and LUT bake on export: iOS only. iOS Share **Bake LUT** has **Bake exposure** (on by default) so the LUT exposure pull is written into the file; off keeps the cube at 0.0. iOS Share **Convert log** (off by default) is a technical D-Log ↔ D-Log2 transform, exclusive with Bake LUT; Rec.709 display stays Bake LUT. Android share/save uses the original (`MediaHTTP.deliveryPath`). Playback uses the shared UI 2.0 header/footer and a separate 82% metadata drawer; Android does not capture a backdrop for glass. GPU backends: iOS `CIFeedView` vs Android GLES. iOS playback stacks `AVPlayerLayer` and `CIFeedView` as siblings: Metal nested in `AVPlayerLayer` is a black LUT plate. Android playback already matches live: ExoPlayer writes an OES surface and `LiveFeedEffectsSession` grades LUT/FALSE/PEAK/ZEBRA in GLES (`PlaybackFeedView`); TextureView is only the window. | **physical** both |
| Present path | `FeedPresentPolicy`: skip duplicate timestamps, latest-wins bake, freeze ≠ flush (2 s keep last sample), unhide replace-grade before the drawable, offscreen `isEnabled = false`, one `0x09/0xa8` in flight (`SerialSessionGate`), one Metal/GLES present in flight. LUT 50/50 is a cube option, not a decoder/swapchain tear: split without a cube must not cover identity. LUT cubes at the 720p feed raster then stretches Rec.709 (`bakeSize` then bilinear). Decoder-output age and present age are separate; GPU completion / layer enqueue is not display scanout. | iOS Metal / `CIFeedView` vs Android Vulkan / GLES `LiveFeedEffectsSession`; debug line is `control-live.log` / logcat, not operator chrome. Extra-mirror commits on the feed host at present (TT180) after holding the last picture 3 frames / 120 ms so the current orientation is not X-flipped in place. iOS `CAMetalLayer.allowsNextDrawableTimeout` (no MainActor block). Android already gates GPU split on a loaded cube. | **physical** both for existing present policy. Decoder-output follow-up: **qualification pending** (see Decoder-output recovery). |
| Diagnostics | Operator Setup → System → **Report a problem** (native Sentry form) or **Diagnostic options → Save diagnostic report**; Connection setup always shows **Report a problem** below the target and retains **Share Diagnostics** in its overflow menu. Journal in app documents. Typed feed-incident spool is local on both shells (Share extras, bounded retention). | iOS copies a compact paste on screenshot for TestFlight feedback (Apple cannot attach files to that form). Android has no TestFlight screenshot hook — Share only. MetricKit is iOS. Automatic error reports require a configured HTTPS DSN and explicit consent. iOS hosted incident delivery, crash symbolication and the upload gate were physically verified in a development build. Both shells provide an adjacent Reporting Privacy link and optional consent copy naming Sentry/OpenCapture. Android adapter qualification and release-CI enablement are tracked in [deployment](sentry-deployment.md). | Local spool: unit tests. **Physical qualification pending both.** No Android device attached; Earlier iOS baseline was blocked; later operator-assisted Pocket 4 Pro runs passed 11 focused lifecycle cycles and 21 mixed checks. iOS synthetic cloud delivery and symbolication are proven; Android physical reporting and distributed-release enablement remain pending. |
| Decoder-output recovery | Fresh complete AUs + silent native output: one decoder rebuild and one enable; the owner resends the keyframe request every 2 s until an IRAP newer than it lands, and after two unanswered requests (~4 s) renegotiates the endpoint (BLE and SoftAP kept). An answered request keeps the 16 s picture deadline, then datalink rejoin. A repair picture deadline with video packets still fresh never starts BLE `SessionRecovery`; the watchdog owns the stall again, bounded to 3 deadlines (~60 s) per episode without a picture (core `decoderRepairStep` / `nextSessionHoldCycles`, JNI on Android). Fresh native output does not PLI. Blocked enable is not a spent rung. Settings cover does not drop `0x02` ingest. | iOS VideoToolbox vs Android MediaCodec. Packet-without-complete-AU stall uses the existing enable / endpoint ladder (portable tests). Renderer-only local repair is **not implemented**. Seeded physical runners now cover iOS Debug XCTest and opt-in Android instrumentation; see the connection stress guide. | iPhone + Pocket 4 Pro: 11 focused lifecycle cycles and 21 mixed checks passed after fixing iOS foreground/watchdog ownership. See [physical results](audits/2026-09-14-physical-feed-stress.md). The [September 22 Android campaign](audits/2026-09-22-connection-stress-campaign.md) reproduced delayed post-loss picture recovery, including a ~20.5 s presentation gap. Complete overlap and broader performance qualification remain pending. |
| Multiview prototype | Experimental shared Wi-Fi with independent per-camera BLE provisioning, bounded identity-verified LAN discovery, normal UDP preview, per-camera and group recording with fresh status confirmation. | iOS and Android. Pocket 3/4/4 Pro and Nano have preview profiles. Action/360 and unprofiled Osmo can attempt network-only setup. Audio, phone hotspot, unprofiled models and four-camera thermal behavior remain unverified. | Physical iPhone: Pocket 4 Pro, Pocket 3 and Nano preview together, automatic discovery, all three record starts/stops and tally borders confirmed. Dedicated parallel-setup, saved-stage restoration and AP-return checks remain pending. |
| Multiview stage polish | Camera-list grid icon, four-slot grid/Center stage, cutout-aware toolbar and full-feed portrait rows / landscape trailing strip, header close/network and LUT/Fit/Layout toolbar, Clean DISP and supported Auto LUT, Live View record lamp, centered network setup and Add picker, device-only credentials, bounded recovery and borrowed Live View. | Experimental on iOS and Android. Android names the source Phone hotspot (Android offers no Personal Hotspot API or password) and binds LAN sockets to the Wi-Fi network. Borrowed Live View disables Sharing; the relay lifecycle and watcher controls remain single-camera only. Returning to the stage cancels programmed motion and head tracking. Hotspot status is interface detection, not a reliable Settings-switch flag. No frame-accurate synchronization. | Earlier physical iPhone checks covered setup, scan cancellation, Add, password bounds, Fit/Fill and tally. The September 27 layout revision has separate qualification below. All three feeds resumed after app switching; Pocket 3 took roughly a minute. Borrowed full controls, hotspot transitions and repeated Wi-Fi joins still need physical verification. |
| Nano transport assembly | Shared length-based assembly across transport groups and length-aware private AVC metadata parsing. | Both shells use shared assembly. Android passes raw access units to MediaCodec, so applying the private metadata filter to its decoder input and physical regression remain pending. | iPhone captured-stream replay: 359/359 decoded, zero errors. Nano normal monitor physically confirmed smooth by the operator; live counters matched ~25 fps with no missing decoded pictures. Android and Pocket regression pending. |
| Nano frame-queue protection | Preserve AVC parameter sets and IDR when trimming a live frame backlog. | iOS queue uses a latched codec; Android has a different buffering path. The iOS regression fix is not yet physically verified as a stutter fix. | iOS synthetic overload regression plus physical cadence comparison pending |
| Level | **LEVEL** View Assist in the framing group (after CROSS), tap-only. Camera attitude quaternion (`0x04/0x05` `@24`), not phone IMU. Nikon Z virtual-horizon strips (8 pt dark band (black 32 %), 1 pt white centreline, 2 pt cross-bar marker, zero notches, no glow, faint text-only shadow, number at the start, no end labels, ±8° full scale, centreline/marker/number green < 0.6°): roll 28 tall along the bottom (lift 84 landscape / 22 portrait); tilt centres vertically, right of centre by the same distance roll sits below centre, kept 6 inside the picture. Bubble (±10° ring, 5° inner ring, centre cross, 13 pt bead amber / green) within 25° of plumb, hysteresis 65° / 60°. Dash and `No level data` after 1 s without a valid sample. Gimbal drawer **Double-tap** Recenter / Level (saved, default Recenter) drives stick double-tap and gamepad Circle/B. Level: one `0x04/0x14` target to horizon or plumb, ±0.5° within duration + 1.5 s, else stop and `Couldn't level: N° off`; FPV adds the roll note. | Not in playback. Sharing watcher does not show LEVEL (attitude is not relayed). | **physical** both pending: roll sign on a rolled handle; roll sign in selfie with Selfie Flip on and off; top-down snap with the handle angled. Core and Kotlin fixtures from 1,014 captured frames. |
| Action 6 body | Live `0x09/0xa8` to `0x41` with no Nano gate and no Pocket `0x02/0x68`; Normal 10-bit `3F` / D-Log M `3D`; Photo `05`; Timelapse `0x02/0x01`; Action `0x02/0xBF` favorite layout; aperture state/capability subscriptions appended after the base keys. APERTURE tile takes the FOCUS slot (`supportsAperture`): live iris `cam_expo_param` `@13`, strategy choices from `camcap_aperture_ctrl_strategy` (captured fallback per exposure/mode), SET `0x02/0x8E` pid `0x0044`. Gimbal, tap focus and focus modes hidden. | Android mirrors the flags, color map and parsers in Kotlin; iOS reads them from the core. | **physical** pending both (loaner returned; Mimo survey only) |
| Explicit skip | — | VideoToolbox, MetalFX super-res, iOS 26 Liquid Glass API, Frame.io OAuth, MAG | n/a |

Datalink bind, ACK, enable-write, and decoder latch facts live in
[`live-session.md`](live-session.md). Android I/O that implements these rows
lives in [`ANDROID.md`](../ANDROID.md). First-run copy and operator voice:
[`UX.md`](UX.md). Live-path SLOs: [`PERFORMANCE.md`](PERFORMANCE.md).

Missing-format decoder recovery uses the shared watchdog on both shells; the
Android JVM fallback matches it. An established feed with expected but silent
native output and fresh complete AUs remains eligible for the existing bounded
repair after losing parameter sets. Portable and iOS integration regressions
cover this state; physical iPhone/Pocket and Android/Pocket qualification of this
September 21 correction remains pending. No stall threshold or ACK rate changes.

## Chrome metrics

Must match across shells. Do not keep a second copy in `ANDROID.md`.

- The reference and device matrix are [UI 2.0 design](UI-2.0-DESIGN.md).
  Sora, cyan `#00A3E0`, dark solid page cards and translucent floating chrome.
  Camera-value type is 16/9 on phone (approved iPhone 16 Pro Max HUD) and 18/9
  on tablet; label tracking 1.26. On-feed labels keep Sora at their existing
  role sizes. DISP is 12 bold with 0.04 em tracking. Operator Setup cards keep
  an 8 pt/dp measured gap under the 13 pt title so stacked rows do not overlap
  labels. Cameras page titles are 19 phone / 24 tablet; catalog cards use a 13
  corner.
- Capture drums are 86 pt/dp tall with animated horizontal values, a fine tick ruler,
  a cyan center mark and fading edges.
  Camera-derived options remain authoritative; settle commits through existing
  command handlers. Pending camera choices ignore older echoes for up to two
  seconds; only the corresponding reported field confirms a choice. Unrelated
  status messages cannot release that protection. Shooting mode, WB, focus,
  Auto ISO ceiling and gimbal mode/speed share this bounded behavior alongside
  exposure, audio, format and color. Width caps: 480 phone / 620 tablet, also bounded by viewport.
  Detent haptics are a medium impact on coarse neighbors (shutter 172° → 180°)
  and on dense-list majors (Kelvin 5600K, ISO 400, 1/50). The zoom disc pulses
  on whole stops (2× / 3× / 4× / 6× / 9× / 12×); duration dials pulse on whole
  seconds. Hundredths, 0.5 s duration steps, and in-between Kelvin stay silent.
  Gated by Haptics.
- Camera-value pickers (ISO, shutter/EV, exposure, WB, focus, audio) grow from
  bottom-center. Auto-exposure EV keeps the compensation as the value and shows
  the applied shutter in the caption (`EV 1/200s`), using `cam_expo_param`
  offsets 20–22 in Auto on both shells. Offsets 2–4 retain the manual setting.
  Missing or unsupported applied values clear the caption to `EV`; the current
  readout supports integer reciprocals only. ISO continues using offsets 16–17.
  Updates retain the existing 5 Hz HUD budget without polling or additional
  camera commands. Regression coverage exercises changing Auto telemetry and
  Manual settling. The operator confirmed the fix on iPhone 16 Pro Max with
  build source `0645792d` on 2026-09-22; the camera model was not recorded.
  Android physical qualification remains pending. FORMAT, COLOR and shooting mode hang from the top well of those
  controls: portrait details sit under the info bar and keep Format / Color / Mode
  category tabs; landscape attaches to the screen top with no extra category row.
  Portrait floating lower corners are 16; landscape attached bottom edges stay
  square. Details keep a close control; the grabber is details plus bottom-edge
  only. Tap keeps the full details drawer. Hold/drag is a compact 128 pt/dp dial
  (visible header + 86 drum, no tabs, toggles or grabber). Landscape shooting
  mode is its own top sheet (not FORMAT). A top tap or hold leaves the lower
  camera-value strip visible and hittable. The original touch alone commits on
  lift. Portrait Settings and Media accept the first tap through an open picker;
  returning restores that picker. A held preview cannot send camera GETs or SETs. Focus offers the same
  five native choices through either gesture. Only camera-supported focus and
  white-balance choices are offered; the prototype's independent Face tracking
  switch has no corresponding backend operation. Compact holds, top MODE taps and
  portrait storage were checked on iPhone; see the qualification details below.
- LUT 50/50 stays pinned. LUT exposure slider is −3…+3 at ½ stop,
  input-referred before the cube (ETTR pull). Not camera EV. Playback Auto
  uses clip Keys `com.dji.camera.ColorGammaSxS` on the **original** take
  (D-Log / D-Log2 / Rec.709 / Rec.2100 HLG). LRF/XRF proxies are Rec.709
  even for log — do not read them. A 2 MiB Range of the original tail is
  enough when the 4K file is not cached. Last live log is the fallback when
  the atom is missing. Opening LUT in playback does not restamp Auto from the
  live SET — including disconnected library clips (no camera `inPlayback`
  flag). `nclx` stays Rec.709 for log.
  Share is one page on both apps: Send to (Share, Save to Photos, Frame.io on
  iOS), Look, Quality and File details, which stay closed until asked for. Look
  is one choice: As shot (the default), LUT baked in with Bake exposure under it
  (on by default), or Convert log (D-Log ↔ D-Log2 only). The last Look and
  Quality come back. Android shares the unchanged original and says so.
  Share card hugs; max height 520 dp so it stays off the status bar.
- Floating chrome follows the reference tint RGB `(20,22,24)`: 0.52 compact,
  0.62 expanded, 0.82 info and 0.86 delivery. Text and icons use tighter,
  darker local black shadows, independently of the plate tint. Readout
  halos fade instead of clipping at the glyph or tile bounds.
  Gimbal-controls icons and the zoom chip label retain the local glow. The
  joystick ring/knob instead uses native difference compositing at rest, adapting bright/dark ink to the
  picture with no halo, image readback or sampling timer. Held ink stays cyan
  with normal compositing. Touch geometry and command cadence stay unchanged.
  Compact
  hold/drag camera-value popups use the same detent haptics as the full drums.
  Landscape camera values and the assist plate sit
  `max(home-indicator, 14) + 10` pt/dp above the physical bottom so they
  clear Apple's home bar.
  iOS honors Reduce Transparency with a solid near-black plate.
  Floating glass tracks the visible picture at up to 60 Hz on a 320 px
  (Android 213×120 tap) GPU blur; it does not screenshot the window or start a
  second decoder. Android uses that sampled tap plus RenderEffect, not a more
  opaque drawer.
- Lock, Settings and Media share their visible size and 14 pt/dp corners.
  On cutout phones in landscape, their top positions move down by 2.5% of
  viewport height to clear rounded screen corners. Lock and Settings share a
  vertical center; Lock's Lucide glyph uses 26/54 of the tile for optical balance.
  Top capture settings, tally and timecode share a vertical center. The landscape
  tally/timecode move left by at least 8 pt/dp, staying 12 pt/dp inside the picture.
  Osmo camera batteries show the reported percentage, including 0%; missing
  readings show a dash. Only level-based inputs use battery bars.
- `ScopeMiniChrome`: 0.72 rounded plate, hairline, 16 dp corner, 16 dp shadow.
- View Assist favorites use the live system-button side: 54 pt/dp phone, 48 tablet,
  with proportional 29/54 icons. Palette rows use that same height. The expanded
  catalog keeps those same cells and icons; labels fade over the glyph without
  changing the tap target. Tap the arrow to open or close; press and drag it so
  the plate follows the finger, then snaps. The landscape
  expand lane adds 12 pt/dp of hit area to the right of its original 15 pt/dp lane;
  the glyph and the palette's bottom-leading anchor stay in place. Collapsed
  shows the frecency favorites (frequency × recency, 36-hour half-life,
  persisted): two in landscape, one in portrait under the chevron on the compact
  plate; extra glyphs fade in opacity so the arrow reads first. The open plate
  keeps that order until it fully collapses. Press-drag keeps
  the expanding edge under the finger; a flick coasts open or closed. Android
  portrait tracks native screen coordinates against a fixed origin, so resizing
  the popup cannot feed back into finger movement. Lock/cancel does not toggle
  expansion, and the collapsed popup retains its compact touch footprint.
- Settings and Media keep full-height landscape navigation with brand/title at
  its top. iOS places Back outside to the left in landscape and beside the title
  in portrait; Android uses system Back and reclaims that space (approved exception).
  iOS Back uses the live control's material, shape, size and press response. iOS shares
  the live corner geometry; Android uses native safe insets. Media's grid and list
  buttons and all three thumbnail sizes share one horizontal row at the bottom of
  the 206 pt/dp Media sidebar, or pinned at the portrait page bottom. Grid/list
  is two 32×28 cells; sizes are 28×28 cells with 7/10/13 rounded-square dots. Pull-to-refresh replaces the Refresh toolbar button and
  works with grid, list and empty catalogs. Filter uses the same chip chrome as
  Sort (icon plus Filter label). The filter card hangs from the trailing Filter
  chip, clears the larger landscape island/cutout lane even when the page zeros
  the clean-edge inset, and shrinks above the home indicator instead of clipping
  a 420 pt/dp plate. Date is a start–end range through the native
  calendar (iOS graphical DatePicker sheet, Android DatePickerDialog), not a
  per-day chip list. Colour filters known log/display profiles from cached shot
  colour. Sorting, filters and selection persist
  when changing display mode. The live signal indicator and Link Health use the
  same red/orange/green bands: below 50, 50–79, and 80+. Existing signal measurements
  and bar mapping remain unchanged.
- Media selection indicators are hidden while browsing. Hold enters selection;
  a continuous sweep follows displayed order in grid and list. While selecting,
  a vertical swipe scrolls natively and keeps the selected IDs; a sideways-dominant
  start claims a range, then may move freely. A hold then drag still sweeps in any
  direction, including into the edge autoscroll band. An unselected origin selects,
  a selected origin deselects, and reversal restores prior state. A touch that
  began as a vertical scroll cannot become a sweep later. Both shells use an eased
  56 pt/dp edge band with a maximum 720 pt/dp per second scroll rate. Lift,
  cancellation, catalog reordering, layout changes and selection exit stop the
  gesture; normal browsing retains scrolling and pull-to-refresh.
- Fresh windowed scopes (WAVE / PARADE / HISTO / VECTOR / LIGHTS / ND) and the
  floating false-color reference key open at
  the canvas center. Existing saved centers remain unchanged. AUDIO first opens
  on the left at vertical center; it is draggable and provides Vertical / Horizontal
  orientation plus optional per-channel dBFS readings. Its position and options
  persist independently of camera audio configuration, with separate portrait
  and landscape placements. Silent channels keep the meter visible at its floor.
  The meter stays slim: 28 × 168 pt/dp vertically, 168 × 28 horizontally;
  enabling dB readings does not enlarge the plate.
- In portrait, the fitted feed centers on the canvas vertical mid-line; STBY,
  timecode and REC SETUP occupy an independent row below the safe top. Feed
  controls follow the picture, while value/system strips keep their bottom slots.
  Tall pictures stay canvas-centered when chrome cannot fit around them. Landscape
  zoom uses the trailing half-disc: 10% larger preferred radius, bounded by
  viewport, and one continuous material to the physical edge. In portrait the disc
  is a bottom half-circle flush to the screen edge, covering camera values and
  system buttons until closed. Minor ticks are equally spaced on the log ring;
  labeled marks stay at 1 / 1.5 / 2 / 3 / 4 / 6 / 9 / 12. Pointer input and
  the moving ring retain fractional values without hundredth rounding or
  whole-stop snapping. Reaching or crossing a whole stop gives one haptic pulse;
  labels and accessibility steps still use hundredths.
  The disc hub shows hundredths (1.53×); the chip still shows tenths. Past the
  last optical stop (Pocket 4 Pro 6× / 12×) the chip uses the same digital-crop
  amber as the disc ticks.
- The expanded Motion Control editor passes joystick and zoom-chip touches to
  the original controls. Single/double tap keeps the existing zoom stops; a hold
  opens the existing zoom disc above the editor. Closing the disc restores the
  full editor. Default portrait placement leaves the zoom chip exposed; manual
  window positions keep their normal drag bounds and overlap priority. There is
  no separate zoom slider in Motion Control. Existing
  lock, FORMAT and D-Log2 recording rules still apply; manual zoom can take over
  an active or paused program. Other outside
  taps minimize without activating covered controls. Window dragging uses local
  transient placement and one shared-model commit on release.
- Pocket 4 Pro zoom: single tap cycles 1× / 3×; double tap cycles 6× / 12× / 18× when
  the active mode supports digital zoom. Other cameras retain their supported
  single-tap stops. Holding the chip still opens the continuous dial.
- Movable scope panels (WAVE / PARADE / HISTO / VECTOR / LIGHTS / ND): drag
  immediately after 4 pt/dp of movement. Drag the corner directly to resize;
  preferred scale 0.6…1.6. A shared placement rectangle excludes record/media/
  settings lanes plus 8 pt/dp padding. The joystick, zoom, and gimbal-controls
  cluster does not restrict placement in portrait or landscape; controls draw
  above scopes. Focus reset and audio meters do not reserve a whole side lane.
  Scopes may sit partly under the top and bottom readout/assist bars; those bars do not reserve
  the whole edge. Bottom placement reaches the screen edge with 8 pt/dp padding
  plus only 12 pt/dp below the body for the resize target; the rest of its touch
  area sits above the corner. iOS keeps its 56 pt target; Android caps its 90 dp
  target for small chips, with a 44 dp minimum. The portrait system button row
  remains protected. Horizontal limits use the visible panel body, giving equal
  8 pt/dp left and right margins. The visible corner fits in that padding; its
  expanded touch area may extend beyond a side boundary or beneath fixed controls.
  Fit and clamp the body and vertical resize extent on every render, drag, resize,
  and restored position. Position storage
  remains relative to the full canvas. Stationary holds still open existing
  panel options; toolbar long-press options remain available. Geometry tests
  cover portrait/landscape, scales, restored corners, and Android densities.
  iPhone drag placement, including the final portrait right-edge spacing, was
  confirmed by the operator on 2026-09-12. Android physical qualification remains
  an exception for this change: no Android device was available; matching geometry
  tests, the debug build, and lint pass. The operator approved merging after CI.
- Histogram gutters 17.5 dp (traffic lamps + 0 / 100), not 17.5 px.
- Clipped means the live-tap clip shelf on both shells: the ceiling minus
  `ScopeExposureCeiling.clipShelfCodes` (7 codes; D-Log2 ISO 1600 → 240–247,
  about ⅓ stop). The live stream is 8-bit HEVC (`420v`) and a blown window
  read 242–244, so the clip tools mean "clipped or within about ⅓ stop".
  Limits and CineStop start their clip band on the shelf too; the cube bakes
  snap it to the lattice point below and pull it in by the soft-edge width, so
  trilinear sampling paints clipped highlights fully red.
  Traffic Lights and HISTO lamps light when any channel reaches it, zebra
  100% paints it (highlight zebra compares the brightest channel), and
  CineStop red starts there. The WAVE 100 line stays the ceiling itself.
- Zebra stored thresholds stay 0–100 IRE; 0–255 readout is encoded codes via
  `ScopeDisplayScale.signalNative`.
- CineStop paints five whole-stop scene zones around 18% gray, identical on
  every camera because each curve is decoded to scene stops first: −2 dark
  green, −1 yellow-green, 0 gray (127), +1 light pink (skin anchor), +2 soft
  yellow (upper skin limit). Violet is crushed (−7 and below) and red is
  clipped from the camera's live-tap ceiling (+11 when unknown). Other
  shadows are flat dark gray (102) and other highlights flat light gray
  (179); zones past the ceiling never paint. The ruler runs from −8.5 to one
  stop past this curve's clip, labelled every second stop from −6 and kept
  1½ stops clear of the clip mark (D-Log2 at ISO 1600 reads +8, clip). Saved
  key `SceneStops`; default.
- Video (formerly PStops, then CineStop) is Video Mode IRE on the WAVE axis:
  sparse 0–4 / 5 / 10–12 / 41–48 / 61–70 / 92–100 stripes over grayscale.
  Rec.709 18% hits 41–48 green; D-Log2 18% is a gap. Its saved key stays
  `CineStop`, so earlier CineStop, PStops and ZC Stops choices load as Video.
- IRE is six video-level WAVE zones over grayscale: BDL (0–2.5 purple),
  NBDL (2.5–10 blue), 18%MG (38–42 green), MG+1 (52–56 pink), 80%WC
  (80–95 yellow), 95%WC (95–100 red). Rec.709 18% hits 18%MG; D-Log2
  18% is a gap. 95%WC is live-tap ceiling red.
- FALSE Scale is CineStop / Video / IRE / Limits. A Read row on every scale
  picks LOG (default) or 709: 709 reads each pre-LUT code through the grey
  axis of DJI's official Rec.709 cube (`LiveColorScience.rec709LookIRE`; D-Log M
  uses the Nano cube), the way RED Video Mode and ARRI apply these scales; LOG
  reads the signal like WAVE (default). Rec.709 / HLG always read the signal. Android
  passes the choice as scale ordinals 4 / 5. Saved as `falseColorRec709`.
- Gimbal cluster: stick + zoom chip + gimbal-controls button as one
  trailing-bottom parking spot in every orientation. Zoom stacks above the
  stick. The gimbal button sits beside the plain zoom value above the stick. On width-constrained iPad, record sits
  on the canvas floor: the cluster stays on the right edge and lifts above
  the record button. The stick does not move when the button appears.
  Nano hides stick, button, and the gimbal sheet (`hasGimbal`) and the zoom chip
  (`supportsZoom`). The DISP Zoom Chip / Gimbal Stick toggles are hidden on bodies
  without the capability; a saved toggle never remounts them. Gimbal, zoom, tap focus
  and focus mode are Pocket-only in `CameraModel`; Action, 360, drones and unknown
  bodies fail closed (#124). Android reads `hasGimbal` / `supportsZoom` from the
  facade JSON.
  The gimbal inspector opens from the trailing edge: width min(460, 0.92×viewport),
  full landscape height, at most 52% portrait height, with independently scrolling options.
  Mode / Speed / Ramp tabs each present their dial in the same shared inspector;
  the Motion Control footer remains available in every tab.
  Motion Control editor is 340 dp wide. Both the editor and minimized pill
  drag directly after touch slop, with no hold required. Duration dials and sliders
  retain their own gestures; dragging suppresses button activation.
  iOS keeps the control-action guard independent of position so dragging does
  not rebuild the editor's controls. Android already defers local position reads
  to its offset callback. Duration dials retain their hit targets after release;
  iOS still suppresses release-tap writes for 150 ms without a refresh timer.
  Duration dials are 180 × 44 dp, with moving ticks, a fixed index, and a
  spring settle. They swipe horizontally in 0.5 s steps (12 dp per step), with
  adjustable accessibility actions. Start shows a cancellable 3–2–1 countdown
  before automatic preparation and approach; the settle at A remains separate.
  All A/B/C rows stay visible; unset rows read Not set. Unset readouts and Loop's
  help text use the brighter secondary text color in both shells. SET captures a waypoint
  and RESET replaces it with the camera's current pose and zoom; Clear remains separate. Full-editor
  outside taps minimize without activating underlying controls. Until a real drag,
  full and minimized panels share the default top and recenter with the viewport.
  Manual positions remain preserved and clamped. There is no drag handle.
  C enables Smoothness: nonzero values round B with a timed Bézier fillet
  and show a subtle dashed preview. Smoothed takes use bounded 20 Hz native
  look-ahead commands; A/C remain exact and B is intentionally bypassed.
  Marker-only measured-velocity prediction is capped at 100 ms.
  Waypoint letters paint under the floating card as directions on the
  gimbal unit sphere, projected through live `0x04/0x05` (look-up is
  above center). Run needs A and B. Both shells
  use camera-timed legs, preserve chosen durations, settle 2 s at A,
  and add no hold between A→B and B→C. Missed deadlines or stale feedback
  stop the take with an operator message. Final position is checked after
  feedback catches up. The editor omits qualification and debug copy; qualification status remains documented below.
  Yaw unwraps onto −48…225 (raw −135 at the positive endpoint); tilt
  targets stay within −44…70. Measurements are never clipped into fake
  endpoints; capture and native dispatch reject out-of-range targets. Full contract and pending
  physical qualification: [Motion Control takes](programmed-moves.md).
  Run preps Fast + tilt unlocked. Zoom-changing programs follow the saved zoom
  path; equal-zoom programs send no zoom SET. No motion debug plate is displayed.

## Connection reliability audit (2026-09-12)

Both shells keep recovery active until a new source frame reaches presentation,
revalidate the camera network after foreground return, and use the saved-camera
connection spine when the route or picture cannot recover. Full-session automatic
retries share a three-minute total budget and eight-attempt limit; Retry and
Operator menu stay available with stage-specific progress. The prior watchdog
ladder remains separate and finite. Gimbal driving stops during inactive scenes,
warmup and recovery. ACK cadence, enable-once and the last held picture remain
the transport/presentation contracts.

Both shells journal low-rate delivery measurements. iOS reports ACK/video/AU
cadence and main-queue pressure; Android additionally reports decoder submission,
output and source presentation. Platform decoder and GPU repairs differ because
VideoToolbox/Metal and MediaCodec/Vulkan own different lifetimes. Automated
regressions cover the corrected cancellation and freshness defects. Physical
Pocket 4 Pro cadence, long app suspension, network-change and wearer AirPods
qualification remain outstanding; Android has no attached physical test device.

The iOS-only AirPods IMU exception remains. The audit is not evidence that the
reported Redmi stutter or all iPhone freezes are resolved.

## Native motion qualification

Direction Lock (2026-09-11): both shells replace the unavailable Locked option
with Direction Lock and send the verified camera-direction command. Camera mode
reports distinguish it from Tilt locked, and another mode releases it. The iPhone
protocol probe passed; integrated iPhone menu verification and physical Android
verification are pending (no Android device attached). Joystick-hold Lock Gimbal
is a separate, paused investigation. See [gimbal controls](gimbal-controls.md).

Native Motion Control takes remain experimental on both shells. Three short iOS
Pocket 4 Pro A→B→C runs passed; broader repeatability, Pocket 3/4 firmware and
physical Android qualification remain outstanding. The iOS-only native AirPods
path is implemented with the existing no-Android-IMU exception, but rapid
retargeting and wearer response are not yet physically qualified. See
[Motion Control takes](programmed-moves.md) and [head tracking](head-tracking.md).

Motion Control UX (2026-09-08): physical iPhone checks passed for duration
dial swipes after a hold, dragging from both minimized buttons without
activation, intentional taps, and countdown cancellation. Android implements
the same controls; physical Android verification is pending (no device).

Native rotation safety: approach uses reachable-arc segments, and exact legs
spanning at least 180° use timed native sub-moves along the reachable arc. Last-mile dispatch
rejects ambiguous pan directions from fresh actual feedback. Selfie Flip is a
presentation/stick mapping concern, not a sign change for native waypoints.
Waypoint letters and the dashed preview follow settled rotate-180 pan orientation
XOR MIRROR assist on both shells, independent of the camera Selfie Flip setting.
Stored positions and native commands stay unchanged. Regression tests cover front,
selfie, manual 180 and MIRROR combinations; physical selfie-overlay qualification
remains pending on both shells.

Motion Control continuation uses Start/Pause/Resume/Stop in both shells. Pause
freezes remaining time; Resume requires fresh, settled feedback and has no new
countdown. While paused, Restart replaces Clear and starts the saved program
from A with the normal countdown/preparation, retaining all points and settings.
Duration dials run from 0.5 to 120 seconds (left increases, right
decreases). Android physical qualification remains outstanding.

Motion Control Loop (2026-09-21): both shells offer an off-by-default Loop
switch, chosen before Start. Each timed endpoint reverses the saved path without
an added pause: A→B→A or A→B→C→B→A, repeating until Stop. Each reverse leg uses its
original duration and retraces the same smoothed curve. Countdown, approach to A
and the two-second settle happen only once; the return begins while the existing
bounded waypoint check verifies the turnaround. Exact reversals also accept a
fresh endpoint observation within 0.15° and 200 ms, bracketed by ordered approach
and departure on the finite path across the full feedback window. This handles
native motor easing without claiming constant-speed timing; missing or invalid
feedback still stops the move. Smoothed endpoints use a bounded
history of dispatched timed commands for the same affine feedback-delay fit.
Pause/Resume keeps the direction and loop; Stop, manual control,
feedback/waypoint failure and session interruption end it. Closing an active editor
minimizes to the control pill. Both shells retain points, durations, Smoothness and
Loop across editor dismissal within the camera session; Clear resets points,
Smoothness and Loop while keeping duration preferences. Session reset clears the
program. Both editors cap their preferred height at 420 pt/dp, keep the header
and action bar fixed, and scroll settings between them. A bottom fade appears
only while more content remains below. Automated regression coverage is separate
from physical qualification;
the operator confirmed the corrected A/B loop on iPhone. Broader physical loop
qualification and sustained live-view budget checks remain pending on both shells.

Programmed zoom (2026-09-22): both shells follow linear zoom factor over each
whole leg, including reverse loops. Pocket 4 Pro sends distinct lens positions at
up to 50 Hz on the existing transport scheduler; other bodies retain 20 Hz. No
delayed start or native gear schedule remains. Duplicate lens targets consume
sample slots, and saved endpoints remain pending until admitted. Before timed
zoom begins, fresh post-preparation feedback must confirm A within two lens ticks.
Pocket 4 Pro lens feedback has an independent 850 ms deadline; gimbal feedback
retains 300 ms. Zoom targets B even when the angular path rounds it, pauses/stops
with the take and resumes from fresh settled lens feedback. Restart restores the
saved path. D-Log2 blocks zoom-changing programs both idle and recording, with no
automatic color change. Received color/FORMAT changes stop an unsupported take
before its next write. Gimbal-only programs remain available in D-Log2.

A physical iPhone/Pocket 4 Pro 20/50 Hz comparison reduced filtered near-still
video-frame pairs from 21.2% to 1.6%, with 25 fps picture, 40 Hz ACKs and no drops
or recovery during the 50 Hz legs. This is a single-scene measurement, not broad
optical qualification. Android code and tests match; physical Android validation
remains pending because no device is attached. Integrated pause/resume/Restart and
wider zoom ranges remain under qualification; see [evidence](programmed-moves.md#evidence-and-qualification).

Motion zoom controls (2026-09-22): both shells keep the existing chip and disc
accessible while the editor remains open, replacing the added in-editor slider.
General dial input retains fractional values without whole-stop snapping.
Simulator and native hit-testing checks cover editor retention and the control
exclusions. Android instrumentation builds but cannot run without an attached
device. Physical iPhone layout verification remains pending: earlier XCTest
launches timed out enabling automation, and the phone disconnected before the
first camera comparison could run. The later native-rate video comparison improved
programmed-zoom continuity; see [measurement limits](programmed-moves.md#evidence-and-qualification).

## Multiview session network and shutdown (in validation)

Every new iOS Multiview session opens the network picker with empty camera slots.
Choose Wi-Fi (including another device's hotspot) or this phone's Personal
Hotspot, choose or enter its name, supply the password, then tap Connect. Local
Wi-Fi joins and verifies the phone's network before setup completes. Added
cameras use that confirmed session network. Changing the source or network name
invalidates confirmation; assigned cameras must be removed before changing it.

Saved credentials are suggestions for an explicitly selected network. Legacy
Keychain stages no longer choose the network, skip setup or restore assigned
camera slots. Layout, focus and Fit/Fill preferences remain saved. Returning
from another app or a tile's Live View retains the current session.

Closing the stage closes monitoring, then attempts the documented AP switch over
independent BLE links. Failed cleanup remains saved for the next close attempt;
entering a new session does not reset or reconnect cameras in the background.
Legacy assigned cameras are migrated into the cleanup ledger when needed.
Force quit cannot guarantee cleanup. No record-stop command is sent.
Opening Wi-Fi starts a bounded camera scan; choosing a current/saved network
or entering one manually does not wait for results. Connecting or cancelling
waits for the scanning camera's same-link AP return and BLE release. The scan
records its camera immediately before station mode and restores it after
completion/cancellation. Failed resets survive closure and relaunch. Concurrent
scan cancellation and stage closure share one reset task per camera.
Automated session-choice, cancellation/retry and persistence tests cover these
transitions. Physical network selection, provisioning and AP return remain pending.
Android matches this session model (see Android Multiview below).

## First-picture random-access gate

The iOS compressed-frame decoder waits for initial AVC IDR / HEVC IRAP submission
before treating inter frames as picture. This prevents a Pocket 3 P-only stream
from settling first-picture recovery. Android has a different presentation path;
its equivalent behavior and physical regression remain to be checked. iOS
regression reproduced false presentation before the fix. Five consecutive
Pocket 3 normal-monitor joins passed on iPhone; broader model regression remains
pending.

AVC now starts in VideoToolbox before the first IDR, avoiding a compressed-layer
to VT handoff that stranded Pocket 3 mid-GOP. HEVC routing is unchanged. Nano
uses the same AVC route: repeated parameter sets and assist toggles preserve the
VT session in regression tests; physical cadence verification is pending. Pocket
3 first picture at approximately 25 fps is physically observed across five
consecutive normal-monitor joins. Android's MediaCodec ownership does not use this iOS
handoff; its physical regression remains pending.

### False-color map continuity (iOS)

The iOS asynchronous CI cube cache now retains coherent paint/mask pairs during
exposure updates and builds from immutable core exposure anchors. Android does
not use this CI cache; its rendering path is unchanged. D-Log M now has a distinct transfer in both shells: scopes use direct signal
percentages, and scene-stop math is explicitly an empirical Pocket 3 estimate.
Calibrated sensor clipping warnings require separate curve/range validation. See `docs/pocket3-dlogm-curve.md`.

Pocket 3/iPhone continuity was physically checked on 2026-09-10: 60 screen samples
across approximately 30 seconds retained the paint with auto ISO active. D-Log M
calibration and other camera-model regression checks remain outstanding.

### Live assist alignment during resize (iOS)

The iOS shell commits video and assist child geometry together during rotation
and portrait fit/fill changes. This fixes independent AVSampleBufferDisplayLayer
animation relative to its Metal overlay; Android does not use that layer pair.
Pocket 3/iPhone physical verification covered eight fit/fill changes and four
rotations with false color, peaking, and zebras active. See `docs/live-session.md`.

### D-Log M signal scopes

Swift and Kotlin preserve the full normalized signal axis for D-Log M without
D-Log black/EI anchors. The iOS scope chip is `DLM ≈`; the false color reference is `DLM ≈`
on both shells, with help explaining the Pocket 3 estimate. No implicit D-Log
vectorscope LUT is used. Signal endpoints are not measured sensor limits.
Synthetic all-code/ISO tests cover the mapping. Pocket 3/iPhone was checked on
2026-09-10: active RGB waveform, approximately 25 fps, and a journal confirming
`transfer=dlogm clip=255` at ISO 320. Android camera validation remains pending. See `docs/pocket3-dlogm-curve.md`.

LUT exposure compensation (including baked exports) and Face Priority EV retain
their pre-existing D-Log-based approximation for D-Log M in this scope-only fix.
They are not calibrated D-Log M operations. Changing scopes must not silently
change saved looks, exported images, or automatic camera exposure; correcting
those operations requires separate validation. Scene-stop estimates do not drive them.

### Multiview foreground recovery and reconnect

The iOS decoder checks both decoded-picture age and GPU-present age: repainting
an old LUT image does not establish a recovered camera. A failed foreground decoder repair escalates through the
existing bounded session-rejoin budget. Each failed tile offers one Reconnect
action plus Remove. Reconnect tries saved identity/LAN discovery first, then
camera network setup if needed, preserving the LUT choice. Android Multiview
uses the same ladder through the core `MultiviewRecovery`. Pocket 3 LUT-on foreground freeze was reproduced physically;
post-fix physical app-switch testing confirmed all three feeds resumed. Pocket 3
required a full rejoin and took roughly a minute; this is recovery proof, not a
claim of seamless foreground return.

Multiview shows reported camera timecode as HH:MM:SS inside each feed, including compact
side tiles; very short feeds retain it in camera options. Nano has no timecode
readout. It follows the existing 5 Hz settings
updates. LUT, FIT/FILL, Layout and Camera settings share the toolbar; the
September 27 composition below defines Wi-Fi placement. The first empty tile provides Add camera, and the remaining empty slots
stay quiet. Per-camera options stay available inside compact feeds.

### Multiview stage composition (September 27 revision)

Both shells implement the approved Grid and Center stage presentation. Grid
uses four equal rows in portrait and a 2×2 layout in landscape, filling the
available stage without a fixed aspect ratio. Center stage keeps its full-width
16:9 portrait main feed. Short resized windows fit that main feed smaller while
preserving 16:9 and room for reachable secondary feeds and controls. The main
camera's readouts sit directly under the main feed. Secondary portrait feeds
fill the space below them, beside a plain, always-visible tool column (no
chevron, drag or collapse) spanning exactly the first to the last secondary
feed. Camera
name/model, reported timecode, battery/storage and recording state are in-feed.
There are no side information panels. Compact feeds retain a camera options
menu instead of requiring promotion to access their actions.

Landscape Grid keeps its tile rectangles across cutout orientations, with the
palette aligned right or left for a right-side cutout. Landscape Center stage
has a larger 16:9 main feed with bottom in-picture exposure readouts; the existing
metadata sits above that row. Wi-Fi moves below Exit. The View Assist palette
is Live View's landscape palette in Live View's lower-left slot (two-row
collapsed rail, horizontal drag or chevron reveal); the main feed starts past
it. A far-right strip of 16:9 feeds fills from the main feed's gap to the
trailing margin (the cutout reserve on a cutout edge) and scrolls all three
secondary feeds above the Record row, fading only content alpha at edges with
more cameras. DISP sits left of Record on that row at the shared button size. Scrolling and promotion retain camera owners
and mounted picture hosts. Portrait keeps the full-width main picture. Grid readouts retain their separate bottom row. The
session title and connected count are absent. Record stays in its normal Live
View position; DISP does too except in landscape Center stage (beside Record, above).
Neither follows the toolbar; no Record all caption is added.

Fit contains the source, Fill crops inside the tile, and the choice remains
saved with the stage. One tap changes selection without leaving Grid. Layout,
selection and rotation preserve the four tile/decoder owners and existing
telemetry cadence. The first empty slot offers Add camera; others are quiet.

Earlier qualification (before the scrolling-strip refinement below): nine shared
geometry regressions covered portrait, both landscape
cutout edges, phone/tablet sizes, resized windows and native system control
positions. The native iOS UI flow passes Grid/Center stage, selection, camera
options, one Add slot and Clean recovery in portrait and both landscape
orientations. Mounted UIKit-host identity is checked across layout changes.
Android passes 1,127 JVM tests and lint; two API 35 emulator tests exercise
compact feed telemetry, camera-menu actions and Clean recovery access.
`just check` and `just native-check` pass. The signed app was installed directly
on the connected iOS 27 iPhone, and the running process was verified against
that installation. The earlier XCTest attempt installed only its test runner
before timing out enabling UI Automation; it did not deploy the updated app or
run any tests. The operator confirmed the revised stage on the iPhone after the
direct installation. That confirmation precedes the camera-controls refinement
below. No physical
Android phone is attached. Camera-connected frame-rate and
thermal qualification also remains pending. Earlier September 10/23 camera
checks establish retained connection and recording behavior, not this revised
layout.

### Multiview camera controls (September 27 refinement)

Newly added cameras start with Auto LUT on. Per-camera choices survive layout
changes and reconnects. Normal/HDR and unknown color retain the existing
automatic-conversion policy; the default does not force a log conversion onto
every feed. Timecode uses the same HH:MM:SS presentation as Live View, without
changing decoded protocol data. Nano still has no reported timecode. Each tile
reuses the platform's Live View camera battery gauge. iOS includes charge state
and low-battery colors; Android retains its native amber gauge without a charge
indicator.

The ellipsis button opens a compact floating menu over the stage using the
existing monitor popup components. Live View, individual recording, Auto LUT,
reconnect and removal retain their existing availability and confirmation rules.
The selected-camera readouts form a tighter group at the bottom. Camera settings in the
toolbar opens Live View's trailing gimbal side panel (shared `MonitorInspector`
edge, width, glass, reveal and tap-outside dismissal). Connected-camera tabs run
along the top, setting categories form a full-height vertical rail on the right,
and the existing Live View setting controls scroll to its left below a live
preview of the selected camera. The preview reuses the assist inspector preview
and that tile's existing sample path (iOS inspector sample demand, Android
present tap), only while the panel shows that camera. Controls target the chosen
camera while all feed owners stay with Multiview. Tab changes, camera removal
and reconnect retire pending edits instead of applying them to another camera.
Camera, recording and settings tabs have a single gray edge line with an accent
segment for selection: left in vertical rails, bottom in horizontal strips.
There is no tab box, fill or divider. Shared Settings scrolling masks content
opacity at available top/bottom edges without a painted MORE overlay.

Exit keeps native Lock size and glass styling. Wi-Fi retains native Settings
size: 8 pt right of Exit in the top-left corner in portrait (Live View's
portrait corner row), below Exit in both landscape arrangements. The
palette uses the shared View Assist reveal, favorites, icons and native touch
targets. Landscape Grid mounts exactly the Center stage chrome (Wi-Fi under
Exit, Live View's horizontal palette floating over the lower-left feed, the
selected camera's values inside its tile); only DISP keeps Live View's slot
above Record. Center stage reserves the far right for the scrolling feeds.
Portrait Grid runs the feeds full width with the collapsible palette in the
bottom row, mirroring DISP's gap on the right of Record, growing up over the feeds;
the feeds reach down to Record. In both Grid orientations the selected camera's
values sit small and inline in its tile footer, between the left and right columns;
portrait Center stage uses the fixed tool column described above.
These approved Multiview placements are explicit exceptions to Live View's
Settings position; native Record/DISP geometry remains shared.

Exit handles the captured `07/45 00 06` pairing refusal with up to three BLE
sessions, separated by three seconds. It requires normal pairing approval and
an accepted AP switch, and leaves successfully restored cameras alone. iOS
awaits Bluetooth disconnect before another attempt. Other rejections still
retain the device-local cleanup journal and show the retry message. The reply
is treated as a retry condition, not as pairing approval or a confirmed mode.
The native regression replays the first-Exit reply at the real cleanup owner;
the attached iPhone then passed the same first-Exit sequence with Pocket 4 Pro
and Nano. Both initially returned `00 06`, retried once and acknowledged AP
return within six seconds. Three complete sessions passed the first Exit with
both cameras, including the final joined-tab and stage build.

The iOS foreground repair now forwards compressed-frame discontinuities to the
same decoder/watchdog policy used by Live View. Tile snapshots include native
output age and reference loss, and a decoder repair keeps the socket, sends one
enable and waits for fresh source and presentation under the existing deadline.
UIKit activity notifications supplement scene phase without extending the grace
on duplicate events. Android already supplied these decoder-loss signals and
maps decoder repair without replacing UDP. The iOS native regression reproduces
receive-queue overflow during suspended delivery; it failed before this wiring
and passes after it. On the attached iPhone, Pocket 4 Pro and Nano both restored
fresh source and presented frames after 5-second and 35-second app switches;
the journal showed decoder repairs with the existing endpoints.

Physical iPhone checks passed compact menus and both joined camera tabs in
portrait and both landscape orientations, default Auto LUT, and unchanged
Record/DISP and tile frames while opening/closing popups. The final build also
passed shared tab-edge and touch-target checks, native toolbar-column alignment,
and landscape feed tops level with Exit/Wi-Fi above the bottom readouts. Both
horizontal and vertical global Settings tabs passed joined-edge and selection
checks on the phone. Both feeds recovered again after 5-second and 35-second
app switches. A short final
delivery sample measured 39.9–40.1 Hz ACK, no queue drops, and 24.8–30.8 GPU fps;
this is not a thermal soak. Actual setting mutations were covered by native
command-routing tests; real-camera SET/readback round trips remain a separate
check. No physical Android device is attached; Android qualification is build,
lint, JVM and emulator coverage only.

Multiview recording tiles reuse Live View's red tally border, inset around each
tile including compact secondary previews. Borders follow per-camera reported
recording state, not a pending Record all request. Empty and stopped tiles have
no tally. Physical iPhone verification on 2026-09-10 confirmed red borders on
Pocket 4 Pro, Pocket 3 and Nano after Record all, and none after Stop all. The
journal confirmed all three starts and all three stops. Android shows the same
tally; Galaxy S25 + Pocket 4 Pro start/stop confirmed on 2026-09-23.

### Pocket 3 FORMAT fallback

Pocket 3 returns a nonzero result for the `camcap_video_format` subscription
while ordinary status subscriptions succeed. In normal Video mode, both shells
therefore use the documented Pocket 3 list when the reported table is empty:
1080p/2.7K/4K landscape and 1080p/2160p/3K square, each at 24/25/30/48/50/60 fps.
Those pairs match accepted `0x02/0x18` writes in the [Pocket 3 survey](../handbook/src/content/docs/devices/pocket-3/modes.md#shooting-modes-and-formats).
9:16 is not in that fallback: the survey produced native portrait only after
body Lock Portrait, with no accepted portrait SET. Selecting catalog 9:16 bytes
hung waiting for confirmation ([#345](https://github.com/erik-sutton95/OpenPocketCine/issues/345)).
A body already on 9:16 keeps that reported size. A reported table always wins.
Unknown modes, SlowMo and livestream retain their existing handling. This is a
picker fallback; it does not rewrite reported camera capabilities. Synthetic
picker tests cover model and mode isolation. On 2026-09-11, physical iPhone
build 0.1.0 (99) selected and recorded landscape 2.7K/25 D-Log M, then retained
that format/color after app relaunch/reconnect. The complete camera original is
HEVC Main 10, 2688×1512, 25fps, 157 frames; full decode passed. This qualifies
one pair only. Other pairs, camera power-off persistence and physical Android
verification remain pending. See the [survey evidence](../handbook/src/content/docs/devices/pocket-3/connection.md#openpocketcine-recording-and-warm-reconnect).

### FORMAT retains the reported size while capabilities are unavailable

Both shells keep a reported portrait, square, 2.7K or unknown resolution visible
when the effective format list is empty. For example, a reported `3K 9:16`
shows a `3K` tab, and changing fps keeps its portrait resolution byte. The
legacy 1080/4K tabs remain when no current size has been reported or the size
is already one of those two landscape sizes. Reported capabilities and the
confirmed Pocket 3 normal-Video matrix still take precedence.

Core and Android picker regressions cover this behavior, including retaining the
portrait resolution when changing fps. After installing the correction on an
iPhone 16 Pro Max on 2026-09-11, the operator confirmed that the vertical 3K
picker worked. Physical Android verification and an on-camera fps-change check
remain pending. The operator's earlier session inputs were not captured, so the
reproduction does not establish that this fallback caused that session's behavior.

### Pocket 3 zoom ceiling per FORMAT (2026-09-18)

Both shells previously offered 1×/2×/4× on every Pocket 3 FORMAT except 4K 16:9
(`0x10`), which was clamped to 1×/2× from the DJI spec sheet. Measured against a
physical Osmo Pocket 3 on a Galaxy S23 Ultra (Android debug build, live UDP
session), that clamp is right for one byte and wrong for three.

The HUD chip cannot answer this: `zoomOptimistic` is pinned before the
`0x02/0xB8` write, so it shows the asked-for stop whether or not the body took
it. The evidence is the `zoomLens` the camera reports back through `cam_fov`.
The body clamps an over-ask to its own maximum instead of refusing it, so asking
past the ceiling reports the ceiling. 1080 accepting 4× (`lens=868`) is the
control that shows a real acceptance is distinguishable from a clamp.

| Byte | FORMAT | Offered before | Measured ceiling | `zoomLens` |
| --- | --- | --- | --- | --- |
| `0x0A` | 1080 16:9 | 1×/2×/4× | 4× | 868 |
| `0x2D` | 2.7K 16:9 | 1×/2×/4× | 3× | 651 |
| `0x10` | 4K 16:9 | 1×/2× | 2× | 434 |
| `0x69` | 1080 1:1 | 1×/2×/4× | 4× | 868 |
| `0x6A` | 2160 1:1 | 1×/2×/4× | 3× | 651 |
| `0x6B` | 3K 1:1 | 1×/2×/4× | 2× | 434 |

The ceiling follows the capture size class, not the aspect — a bigger frame
leaves less crop headroom, and 16:9 and 1:1 give the same answer at the same
size. 4K was probed with a temporary build offering 1×/2×/3×/4×, since the
shipping chip cycle had no way to ask past 2×: neither 3× nor 4× moved the lens,
so 2× is measured rather than inherited from the spec sheet. 3× is a full stop
on `0x2D` and `0x6A`, not only a clamp landing — an explicit 3× ask resolves.

`VideoResolution.pocket3ZoomMax` carries the ceiling in both shells, keyed by
the same byte groups as `sizeTitle`. The seven bytes the FORMAT picker cannot
reach (`0x0C`, `0x42`, `0x43`, `0x5F`, `0x67`, `0x6C`, `0x7D`) inherit from a
measured sibling in their size class and are **not** themselves qualified. A
byte the catalog does not name, or a session with no FORMAT reported yet, keeps
the body's full 1×/2×/4× range.

A FORMAT change can therefore pull the ceiling out from under the stop the
operator is already holding. Neither shell refuses: the chip walks back to
whatever the new capture size allows, so without a word it just falls and
nothing on screen says why. Both shells now write one control note after the
FORMAT SET goes out - `CamFov.ceilingNote`, rendered as `4K caps zoom at 2×`
with `VideoResolution.sizeTitle` and the new ceiling. It is emitted after the
send so the synchronous note clear in `fireKind` / `fireCamera` cannot eat it,
and only when that clear left the note empty, so a `not live` failure line
still wins. Silent while the held stop still fits, which is the usual case.

Verification of the note: core and shell unit tests on both sides, and
**physical Android** on 2026-09-19 (Pocket 3, Galaxy S23 Ultra, debug build,
live UDP session). 1080 at 4× (`lens=868`) → 2.7K showed `2.7K caps zoom at 3×`;
2.7K at 3× → 4K showed `4K caps zoom at 2×`; 1080 at 2× → 4K showed no note. The
body resets the lens to 1× (`lens=217`) on every FORMAT change, so the chip
lands on 1× under the note rather than on the new ceiling. The chip cycle then
walked 1×/2×/3× on 2.7K and 1×/2× on 4K, each chip pin released by a matching
`cam_fov` within ~0.5 s. Physical iOS verification of the corrected stops and
of this note remains pending: no iPhone is available to this project.

### Zoom chip pin expiry (2026-09-18)

The survey left the chip latched: `zoomOptimistic` — the asked-for factor the
chip shows for the write's round trip — only cleared when `cam_fov` came back
reporting that same factor. Nothing else could clear it, and three ordinary
things stop the body from ever reporting it. It clamps an ask past its ceiling
to its own maximum. A FORMAT change resets the lens to 1× (`lens=217`). So does
the operator working the camera directly. Each left the chip showing a zoom the
camera was not at for the rest of the session — observed as `4×` on the chip
with the lens at 3×, and again as `3×` with the camera back at 1.0×.

`CameraValuePin` is now the one rule, and both shells call its `reconcile`:
the pin outranks the reported value until the body confirms the ask, or until
the 2-second settle passes — whichever comes first. Chip taps write a lens
position outright rather than ramping, so an honoured ask returns well inside
that window. Zoom hands `CamFov.matches` in as the confirmation test, because
its live factor is derived from a lens position and lands a hair off the number
that was asked for; exact equality would never release the pin. The check runs
ahead of the unchanged-bytes guard in `noteZoomIfChanged`, because a clamped or
self-reset body reports identical bytes every push and would otherwise never be
looked at. The same pin carries the gimbal mode and speed dials, which confirm
on exact equality.

Android also had the chip one frame behind: the status merge published
`_status` *after* calling `noteZoomIfChanged`, so `refreshZoomHud` read the
previous frame. It now takes the live factor as a parameter and the merge hands
over the frame it is folding in. iOS computes `zoomReadout` on demand and never
had that lag.

Measured on a Pocket 3: at 2.7K 16:9 the chip cycled to 3×, the body honoured
it, and the chip held 3× off `cam_fov` for half a minute. Switching FORMAT to
4K resets the lens, and the chip now follows the body down to 1× instead of
staying latched at 3×.

### Log conversion export (iOS)

Share **Convert log** chooses one **Output curve** (D-Log or D-Log2) for the
whole selection. Already-matching clips are copied at Original. Unknown profiles
remain eligible until the original file is read; non-log clips are skipped.
Actual conversion applies the technical cube to encoded values without sRGB
color matching and rewrites the embedded QuickTime shot-color key to the
destination curve while retaining other metadata. Ordinary Bake LUT keeps its
existing display-color path. Android continues to share the original.

### Share quality (iOS)

**Original** is the camera file, byte for byte, in its own container. Choosing
another format only moves the same streams into it; a clip that does not fit
there is reported, never encoded again on its own. **High** keeps the full size
at about the clip's bit rate, **Medium** halves the bit rate, and **Low** fits
1080p at 12 Mbps (18 Mbps above 30 fps) or less. A baked LUT or converted log is
always encoded, so Original is not offered there. Encoded files are HEVC and a
10-bit clip stays 10-bit; frame rate, color tags, timecode and audio carry over.
The panel shows the size, exact for Original and an estimate otherwise. Read-back
tests cover every level on generated clips; real camera takes on an iPhone still
need physical verification. Android has no exporter yet.

Synthetic video export regressions cover pixels, both curve directions, embedded
metadata, and unchanged source files. The original toggle was tried on an iPhone;
the new destination picker and a real camera take through an NLE still need
physical verification.

## UI 2.0 qualification

This refactor changes both native shells and introduces reusable native UI modules.
The transport, signal-health mapping, camera SET arbitration, watchdog, and main
feed ownership remain the existing implementations. Earlier physical results in
this document apply to those earlier builds; they do not qualify the new chrome.

- The page-controls follow-up was verified on iPhone 16 Pro Max with a live
  camera and an 85-item catalog. Settings/Media Back controls measured 54 × 54
  in both orientations; landscape Back matched the live Settings height and sat
  outside the full-height sidebar. Grid → List → Grid returned to its initial
  state. The final Media display row measured 186 × 44, stayed fixed at the
  portrait page bottom while scrolling, and sat inside the 206-wide landscape
  sidebar bottom. All three thumbnail sizes responded and the original size was
  restored. Pulling an empty Favorites category started a new camera catalog
  listing. Both favorite assist buttons measured 54 × 54; a native tap at the
  expanded right edge of the 27-wide arrow target opened the palette. Live signal
  and Settings showed the same green Stable band. Matching Android build, tests
  and lint run in this change; physical Android qualification remains an exception
  because no device was attached.
- Media filter restyle: Filter uses the same chip as Sort (icon plus Filter).
  The filter card uses the larger landscape island lane (including when the
  Media page zeros the clean-edge inset) and shrinks above the home indicator
  instead of clipping a 420 pt/dp plate.
  Start and End open the native calendar; colour chips list cached shot
  profiles. iPhone 16 Pro simulator: Filter matched Sort height and vertical
  center in both orientations. iPhone 16 Pro Max Release install launched.
  Physical Android qualification remains an exception because no device was
  attached.
- Media display restyle: iPhone 16 Pro simulator measured the Media display row
  at 172 × 34 — two 32×28 grid/list cells and three 28×28 size cells in matching
  9-radius black-35% capsules, selected white 14% (not cyan). Grid → List → Grid
  stayed in place. iPhone 16 Pro Max Release install launched. Matching Android
  compile, icon catalog test and monitor-ui lint; physical Android qualification
  remains an exception because no device was attached.
- Media selection: browsing hides per-clip circles. Hold enters selection; a
  vertical swipe keeps the selected IDs and selection mode while the gallery
  scrolls natively; a sideways-dominant drag starts a range; a hold then drag
  still sweeps in any direction, including the edge autoscroll band. iPhone 16
  Pro Max WDA on a 3-clip offline catalog: grid hold selected 1, a vertical swipe
  moved the gallery without changing that count, then a sideways drag expanded
  the range to 2; list kept 1 selected through a vertical swipe; a later hold
  still entered selection. Shared range/edge policy tests and iOS UI tests cover
  reversal, both edges, native-scroll regression and horizontal-start range.
  Android unit tests cover `scrollLocked`; the host no longer aborts a live sweep
  when the selection tray shortens the gallery, and it clears nested-scroll theft
  when catalog identity changes cancel a gesture. Physical Android remains an
  exception because no device was attached.
- iOS: WDA on iPhone 16 Pro Max exercised all nine camera full-details pickers,
  all nine assist tabs, Operator Setup sections, media grid / list / player /
  info / share, zoom tap/double-tap, gimbal tabs, lock/unlock and audio orientation,
  dB display and movement. Forty-five independently queried assist-tab switches
  completed in 29.42 seconds without a crash. Compact top/bottom holds were
  captured during contact, retained active dial contrast and dismissed on release
  without changing the camera value. Padded top-readout taps and direct FORMAT
  to ISO replacement worked on the phone, and portrait storage remained visible.
  The final Release also passed first-tap portrait Settings/Media navigation,
  hidden covered controls and restoration of the same ISO picker on return.
  Persistent picker accessibility frames match their bounded panels. Automated
  coverage tests verify Close, Record and navigation are not hittable beneath
  Settings/Media and return afterward; mounted hidden nodes can still appear in
  XCTest inventories. This is not a VoiceOver traversal qualification. Shadow, CPU layout and Release
  live/settings measurements are in [PERFORMANCE.md](PERFORMANCE.md). Sustained
  120 Hz, thermal and long-session qualification remain outstanding.
- Android: build, unit tests and lint plus emulator layout review. Native emulator
  pointer injection verifies direct picker replacement, original-touch hold and
  release ownership, no commit for a stationary hold, and disabled-readout
  dismissal. Portrait Settings/Media receive the first native tap through a retained
  picker on phone/tablet layouts; disabled and unmounted controls retire their input
  exclusions. Actual compact panels measure 128 dp in both orientations.
  Physical hardware and camera-session proof remain an outstanding exception.
- Android TalkBack: physical SM-S918B / Android 16 pass over the live-view
  readouts and the assist cells. The REC chip, both battery rows, the timecode
  and the assist cells each publish one labelled stop, and the assist cell keeps
  `ACTION_CLICK` and `ACTION_LONG_CLICK` after the label replaces its subtree.
  `LiveChromeSemanticsTest` pins this against the platform accessibility tree
  rather than Compose semantics, which reports a merge the platform does not
  perform. Media, settings and pairing carry the same container leak and are a
  later pass; this is not a full TalkBack traversal qualification.
- Lock, battery percentage, and top-readout alignment were launched on a real
  iPhone and are part of the WDA chrome pass above. Matching Android corrections
  pass build, unit tests and lint; physical Android visual review remains an
  outstanding exception.
- The subsequent portrait-centering, zoom-extension, Motion Control drag/input
  and raw-inspector fixes have automated coverage described in their tests.
  These follow-up changes are not covered by the earlier iPhone pass above:
  phone automation works, but the camera network was unavailable for this pass.
  Live-camera joystick placement, inspector refresh and physical drag smoothness
  remain pending; Android has no attached physical device.
- Portrait View Assist, FIT/FILL and the joystick cluster now anchor above the
  camera-value strip, independently of picture crop and source aspect. Matching
  shared-layout regressions cover phone/tablet FIT/FILL and source aspect changes;
  a rendered iOS test compares the actual control frames across both modes.
  WDA on iPhone 16 Pro Max verified identical toolbar, fit button, joystick, zoom
  and gimbal-button frames through FIT → FILL → FIT with the live camera connected.
  Physical Android verification remains an outstanding exception.
- Both shells use the reference's fixed heavy blur, saturation and tint when a
  passive displayed-look source is available. These surfaces have no Liquid Glass
  lens or refraction effects. Foreground controls stay sharp. Low-resolution source
  work is shared, latest-wins, and capped at 60 Hz with thermal backoff so the
  plates track live and playback motion; no full-resolution
  backdrop capture or additional decoder is introduced. Scope/guide/chrome graphics
  drawn above the video are not included in this passive video source, so overlapping
  overlays do not establish exact whole-window backdrop parity.
- iOS compressed-layer-only live sessions can lack decoded pixels. Their native
  compositor fallback has system-defined blur and tint; the UI must not force a
  decoder handoff or live-enable request just for chrome. Reduce Transparency
  uses opaque surfaces. Android unsupported hardware/API or unavailable sampled
  sources use an explicit opaque fallback. These cases do not claim 1:1 material
  parity. These fallback paths and long-session blur thermal behavior remain
  unqualified.
- Android scope inspectors reuse the existing sampled
  scope products. LUT, peaking, false-color and zebra previews reuse the existing raw
  tap and production shaders in a bounded, isolated EGL worker with no second feed tap.
- iOS retains raw main-feed pixels independently of scope bundles, so image
  inspectors work with all scopes off. Android already admits image-only raw taps
  without enabling a scope. No second decoder or scope work is introduced.
- iOS inspector previews use the existing sampled source and scope products with
  bounded, cancellable work while open. One retained renderer preserves its occupied
  slot and 200 ms admission floor across tabs and remounts; stale source/option
  results cannot publish. Observing that occupied native slot in an actual test
  or on a physical camera session remains pending.
- iOS playback inspection at the end of a cached clip found that enabling LUT can
  retain the identity picture until playback resumes. Restart then showed the
  grade, and opening Clip information retained the graded picture and blur.
  Playback producer/decoder behavior is unchanged by this UI refactor; immediate
  parked-at-end regrading remains outside this qualification.
- iPad supports native window resizing across supported iPadOS versions. On iPadOS
  26, system-reported window-control exclusions keep the top controls reachable.
  Physical iPad resizing and camera-connected session qualification remain pending.
- iOS Multiview Layout switches Grid/Center stage directly. A dedicated WI-FI
  button below FIT/FILL opens Shared Wi-Fi in portrait and landscape. Clean hides
  session controls, assists and WI-FI; DISP restores them.
- Watch companion and watcher transport remain unchanged. Nikon/backend migration,
  shared delivery extraction and additional cloud destinations remain later phases
  of [the shared-engine plan](SHARED-MONITOR-ENGINE.md).

### Simplified System support

Both shells offer a native Report a problem form with optional reply email and
reviewed technical details, Automatic error reports, offline Reporting Privacy,
and a separate chevron Diagnostic options disclosure. Public GitHub reporting
and mail-composer handoff are removed from this section. A first-launch prompt
asks for optional automatic reports; Not now preserves manual reporting and the
later System opt-in. Manual reports queue independently of automatic consent and
wait until the camera upload gate opens. Physical iPhone validation passed the
first-launch prompt, remembered decline after relaunch, native form, chevron
disclosure and offline privacy navigation.
No manual report was submitted in that run. Physical Android and hosted manual
feedback delivery remain pending.

### Pairing support access

Both shells show **Report a problem** below the pairing target in portrait and
landscape, including scanning, permission-blocked and failed states. It opens the
existing native form and optional privacy view before any camera is saved.
Closing it does not cancel or restart pairing. Local **Share Diagnostics** remains
in the overflow menu. Physical iPhone 16 Pro Max validation passed on 2026-09-21:
the button is reachable before pairing in portrait and both landscape directions,
opens the native form, and returns to camera discovery on Close. The overflow
still offers Share Diagnostics. No report was submitted. Android build, unit
tests and lint pass; physical qualification is pending because no Android device
is attached.

### Manual report image attachments

Both shells accept up to three explicitly selected images through the system
photo picker. Selected pixels are resized and re-encoded as bounded JPEGs without
source location metadata or filenames, previewed and removable before Send.
Automatic reporting remains image-free. Manual-report text reserves space for
recent activity and incidents instead of cutting off inside an old MetricKit
payload. Physical iPhone validation passed opening and cancelling the system image picker,
including first-launch consent and support navigation. Image normalization and
envelope contents have automated test coverage; no Android device is attached.
Hosted image attachment validation is pending.

### Playback polish and centered camera home

Both shells use equal landscape gutters on Your cameras, based on the larger
physical side inset, so the page stays centered in either orientation. Playback
uses the Settings/Media Back control, consistent rounded action buttons and
inset header actions. Assist inspectors reserve the full cutout clearance for
their navigation tabs. Video framing and playback transport remain unchanged.

Share names Google Drive, Dropbox, NAS (SMB), LucidLink, Backblaze B2 and
Vimeo Review in one quiet Coming later line. It does not start authentication,
exports or uploads. Existing destinations retain their
current behavior. Simulator UI checks passed both landscape orientations and
portrait, centered camera-home bounds, 54 pt Back, on-screen header actions,
cutout-clear assist tabs, scrolling future destinations and return from Share
to the same player. Physical iPhone automation could not initialize because
Xcode returned authentication canceled; physical validation remains pending.
Physical Android remains unavailable because no device is attached.

### Dial stale-echo regression

Production iOS status-ingress tests cover shooting mode, white balance, focus
and parameter dials, including unrelated pushes, rejected commands and subsequent
external changes. Android tests cover stale mode echoes, partial audio replies,
unrelated exposure data and bounded gimbal settling. The iPhone 16 Pro Max
physical run passed Video / SlowMo / Photo / return transitions, repeatedly
sampling the selected value for 1.5 seconds after each dial release without a
snapback; the device journal confirms successful mode-command ACKs. A later
Photo LUT run encountered a stalled feed and an unacknowledged mode command,
whose two-second expiry correctly restored the reported mode and canceled a
subsequent drag. Android build, unit tests and lint pass; physical Android qualification
remains an exception because no device is attached.

### Controller and camera-value follow-up (2026-09-15)

Both shells retain the selected Left/Right gimbal joystick across launches and
stop held motion when entering its settings. D-pad shutter steps retain the
camera's legal shutter-speed list and synchronize the angle readout and saved
angle preference. Camera values move down 4 points/dp with slightly wider gaps;
assist and gimbal anchors retain their prior positions.

Core checks passed (978 tests); iOS simulator tests passed (656, one skipped).
Android assemble, unit tests and lint passed; the iOS device build passed.
Physical controller and spacing verification is pending: the paired iPhone was
unavailable and no Android device was attached. These changes are not covered
by earlier physical passes. Changed Swift files pass formatting; the full Swift
formatting gate still reports pre-existing violations in unrelated files.

### Virtual joystick mapping

Both shells expose saved on-screen joystick pan/tilt inversion, a 0–25% dead
zone, and Linear / Standard / Fine response. Defaults remain uninverted, 8%,
and Standard (the existing squared response). Sensitivity keeps its current
shared on-screen/gamepad meaning; the new mapping controls apply only to touch.
Picture-relative pan inversion composes once with the operator's pan choice.
The wire bounds, rest packet, tap gestures, and transport cadence are unchanged.

The repository gate passed (984 core tests). Android assemble, 858 unit tests,
and lint passed. The iOS suite passed (659 tests,
one skipped), and a simulator UI test verified
inversion persistence across relaunch and restoration. The settings screenshot
was reviewed. A signed device build was installed and launched on the iPhone.
Physical UI verification remains pending: Xcode timed out enabling automation
before the test started. No physical Android device was attached; live gimbal
feel and cadence under the new non-default mappings remain unqualified.

### Virtual joystick touch range

Both shells derive input from raw finger displacement, with full radial input
at 1.35 times the visible outer radius. The knob still clamps to its original
visual travel. The 35% extension leaves full-right input reachable from the
center of the 88-point portrait stick, whose center is 60 points from the edge.
An engaged drag continues updating inside the tap threshold, so returning to
center reaches the configured dead zone. Initial tap recognition is unchanged.
This changes touch normalization only; gamepad mapping and wire limits remain.

Verification: `just check` passed with 990 portable tests; `just ios-test`
passed 659 tests (one existing skip); `just android-check` passed assembly,
unit tests and lint. Regression tests reproduce early saturation and the missing
center update before the fix. Physical joystick feel, sustained camera cadence,
and Android device verification remain pending.

### Automatic reporting on install and upgrade

Both shells offer the automatic-reporting prompt when a reporting destination is
configured and no explicit choice is saved. An undecided installation remains
eligible after an update; prior Enable and Not now choices are preserved.
Android local builds now support an ignored reporting configuration file, matching
the existing local iOS configuration path. The installed Android build previously
had an empty destination, which suppressed the prompt without recording a choice.

Physical Galaxy S25 verification: the unconfigured build showed no prompt and
had no saved consent. Installing a configured build over the same app data
showed Enable automatic reports, Not now and Reporting privacy. Consent remained
undecided; no app data was cleared and no choice was made by automation.

Validation: `just check` and `just android-check` passed, including 30 reporting
tests covering absent, accepted and declined saved choices. The no-environment
Android build contained the configured destination. iOS production behavior is
unchanged; its existing local configuration and consent gate already apply.

### Android reporting prompt layout

Android uses a compact, scrollable consent card with explicit typography and
full-width Enable automatic reports / Not now buttons in one vertical stack.
This avoids the default alert action wrapping and excess spacing seen on the
Galaxy S25. Reporting privacy remains a separate action, and consent callbacks
are unchanged. iOS uses its existing scrollable vertical sheet.

Physical Galaxy S25 screenshots verify portrait and landscape with both actions
fully visible. The card widens up to 560 dp in landscape and remains scrollable
for limited space. A Debug-only preview displays the production prompt with
no-op callbacks, allowing review after consent without changing the saved choice.
Repository and Android build/test/lint gates passed.

### Android shell comparison (2026-09-15)

The Android Field Monitor now uses the iOS camera-value, record, telemetry,
zoom and gimbal placement policy. Portrait values retain both rows; landscape
camera drawers anchor to the bottom instead of jumping above the assist rail.
Readout shadows preserve layout constraints. The separate assist popup retains
its slot position and stays hidden behind Settings, Media and assist inspectors.
Inspector help, scrolling previews and the pinned LUT exposure/comparison footer
follow the iOS behavior. Camera home and pairing use the shared page treatment,
with explicit selection before Continue and real session phases driving progress.
Android Bluetooth permissions, system Wi-Fi approval and unavailable Sharing
remain platform differences.

Physical Galaxy S25 checks with Pocket 4 Pro cover the live layout, camera
drawers, operator settings, assist inspectors, populated media and pairing.
Hardware input tests cover immediate motion drag, capture/zoom ownership,
media selection and the separate palette window; hardware pixel tests cover
sampled materials. iOS simulator reference and immediate-motion tests pass.
The paired iPhone remains locked, so physical iOS verification of the new drag
is pending. The [coverage ledger](audits/2026-09-15-android-shell-parity.md)
records remaining limits; this is not a claim of pixel identity or all-device,
thermal, tablet or accessibility qualification.

### Android shooting-mode access correction

At the user's request, Android always shows shooting mode immediately after color
in the landscape top row, including widths below 800 dp. Portrait retains
REC SETUP → Mode (Photo uses MODE). Record/Photo shutter has no mode long-press
shortcut. This overrides the earlier narrow-landscape fallback copied from iOS;
iOS is unchanged in this correction.

### Android readout glow and outer margins

Android now builds the readout bloom cumulatively like the iOS shadow chain,
keeping glyphs sharp over the combined halo. Bloom padding expands the render
layer without changing layout or touch bounds. At the user's request, Android
live controls move 4–6 dp toward their respective edges, retaining cutout
clearance and full button sizes. Portrait system controls sit 6 dp lower.
iOS remains the visual baseline and is unchanged in this adjustment.

Android portrait STBY/timecode/REC SETUP sits 6 dp lower at the user’s request;
the shared frame also moves its tap/hold picker anchor. Landscape is unchanged.

### Portrait recording format readout

The portrait REC SETUP control shows the current format as its value (resolution
tab title plus frame-rate drum label, e.g. `4K25p`) at the timecode size, with the
color mode label hanging smaller beneath it; both turn accent while its sheet or
quick control is open. `REC SETUP` appears only until a video format is known.
Stills keep the small `MODE` label, which opens the Mode sheet. iOS and Android match.

### Android Operator Setup alignment

Android Settings follows the iOS card borders, row spacing, compact information
buttons, switch treatment, intrinsic-width tabs, and Controls section grouping.
The active-link status card is visible in both orientations. Supported settings
retain their existing actions and saved values; Android still uses system Back.
Sharing and platform-specific hardware/settings remain capability differences.
iOS is unchanged in this Android visual correction.

## Automatic-reporting build configuration

Both shells ask on a configured installation when no Enable / Not now choice
exists, including after an update introduces reporting. Saved choices persist.
Xcode Cloud now rejects iOS archives without a packaged reporting destination,
independently of symbol uploads. Android retains its existing Play configuration
checks; no shell consent behavior changes. TestFlight verification of the next
configured build remains pending.

## Multiview network and grid layout (in validation)

The dedicated Multiview network button exists on both shells. Physical
verification of this button is pending.

Both shells' revised Grid fills the space between controls with four equal
tiles: four portrait rows or two landscape columns. Tile shapes follow the
viewport; FIT preserves the full source and FILL crops inside the tile. See
September 27 stage composition above for current qualification.

### Android crash hardening (2026-09-16)

Play Vitals rollup [#348](https://github.com/erik-sutton95/OpenPocketCine/issues/348)
had four live Android crash families: ML Kit face detection reading a recycled
bitmap, photo sharing inserting into the Images collection under `Movies/`, a
Bluetooth write after the binder died, and disconnect resuming suspended control
round-trips with an `IllegalStateException`. All four are Android-platform
specific (ML Kit, MediaStore, `BluetoothGatt`, Kotlin coroutine waiters); iOS
has no equivalent path, so iOS is unchanged. The Vulkan trio and the
`DatalinkDriver.open` assertion from the same rollup were already fixed on
`main` (#186/#187/#190/#189) and now only appear on stale version code 1.

`just android-check` passes (assembleDebug, unit tests, lint, Vulkan host test).
Unit tests lock the gallery directory rule, dead-binder classification, and Face
AF watchdog ownership. Physical qualification on a real camera and device —
slow-frame face AF under load, a hung ML Kit task, JPEG/HEIC/DNG/MP4 share and
Save to Photos, and a forced Bluetooth-binder drop including during pairing —
remains an outstanding exception because no Android device was attached.

### TestFlight 111 Sentry hardening (2026-09-19, in validation)

The portable incident classifier now ignores retired assist clocks in a
compressed-layer feed and waits for an active assist failure to clear before
recording recovery. The Android shell has a separate Kotlin classifier; updating that mirror is an
explicit exception to this iOS TestFlight triage. Android incident accounting
remains unchanged. No watchdog timing or stream-enable policy changes.

The playback-time guard, Core Image/native upscaler preparation, SwiftUI capture-label snapshots, streaming proxy downloads, media
cache snapshots and filesystem scheduling fixes address iOS shell paths.
Android has no AVPlayer, VideoToolbox model session or SwiftUI body evaluation,
so these implementation changes are an iOS-only exception. Cache permissions,
original/proxy rules and retained catalog behavior remain shared product policy.

Physical iPhone/iPad camera proof and live-rate/thermal budget measurements are
outstanding: no device was connected during this task. Simulator tests are not
physical qualification. Remaining OS crashes and live-camera outages
are recorded in the [Sentry audit](audits/2026-09-19-testflight-111-sentry.md).

### Field-driven stall recovery (2026-09-22)

Evidence: 1,960 TestFlight feed incidents (14 days) pulled from Sentry. Shared
core, both shells through the JNI facade: the encoder-pause ladder sends one
enable, not two, before the endpoint rebuild, and the post-enable GOP hold follows
the stage that stopped once the enable is older than `stallThreshold`.

iOS-only implementation fixes, each with an Android counterpart that differs:
the SoftAP AU queue keeps complete AUs across a later gap and holds 50 (was 8);
`-12903` after picture is known reference loss; the mirror-flip hold decodes
compressed frames with `DoNotDisplay`; foreground return renegotiates the
endpoint (keeping BLE) instead of a full reconnect when video is stale on the
same network. Android's queue lives in `CompressedAccessUnitAdmission` and its
foreground path in `PocketCameraSession`; they were not changed here and are an
explicit exception. Android did change: a MediaCodec input miss marks references
broken, and the P-frame input wait is 20 ms instead of 0.

iOS-only diagnostics exception: incident samples add `statusAge`,
`uplinkReplyAge`, `sendErrorAge` and `sendErrorCode`, and Sentry events add
`trigger`, `recoveredBy` and `gap`. Android's Kotlin incident models are unchanged.

Registration heartbeat, both shells: the 1 Hz `0x00/0x88` registration runs
whenever a datalink exists, and the watchdog's encoder-pause rung re-registers
before its enable. iOS previously skipped the heartbeat whenever the scene was
inactive or a foreground check ran; Android skipped it while `holdsMonitor` and
Media overlapped. Proven on iPhone + Pocket 4 Pro with RVI captures (Control
Center 20 s: old build lost video for 22.1 s, fixed build none; forced 30 s
heartbeat loss: re-register restored video in 2.0 s, twice). Android is not
physically verified.

iOS-only: a BLE drop with fresh UDP video reconnects BLE beside the picture.
Android's `onLinkLost` still starts full session recovery; explicit exception
until the camera's behaviour without BLE is measured on Android. Not physically
exercised on iOS either (see live-session).

Camera-body gallery follow (#273) is on both shells, verified on iPhone + Pocket 4
Pro and Galaxy S25 + Nano. Android BLE
setup now discovers services from `onMtuChanged` (1.5 s fallback) instead of
overlapping the MTU request (#369, #351); verified on a Galaxy S25 (ready in
842 ms), not yet on the reporters' phones.

Physical qualification is pending for the rest of the above.

### iOS live-display ownership follow-up (2026-09-20)

Retired single-camera and Multiview hosts cannot resize a display layer adopted
by another host or reclaim its decoder/feed bindings. Native regressions exercise
both handoff directions, late zero-size layout and continued replacement-host
resizing. This is an iOS-only implementation correction: Android does not use
`DisplayLayerView`, SwiftUI representables or `AVSampleBufferDisplayLayer`.
No watchdog thresholds, ACK cadence or live-enable policy change. Physical
iPhone/iPad camera and live-rate/thermal checks remain pending; no phone was
reachable during this follow-up. The [current triage](audits/2026-09-20-sentry-current-issues.md)
keeps the unresolved field failures separate from the reproduced ownership bug.

## Anamorphic Desqueeze

Both shells expose **DE-SQ / Anamorphic Desqueeze** in View Assist and playback.
The presets are 1.1×, 1.2×, 1.33×, 1.5×, 1.6×, 1.8× and 2.0×. Custom retains
its own value, steps by 0.01 and spans 1.00×–2.00×. Horizontal increases the
picture aspect by the factor; Vertical decreases it. All source pixels fit in
the picture area; active DE-SQ suspends portrait Fill and hides its control,
restoring the saved choice when switched off. Factor/direction are shared and persisted; live and playback
activation are independent, with photo and video sharing playback activation.
Defaults are off, 1.33×, Horizontal. New clean-view pin preferences include
DE-SQ; existing saved pin sets remain intact.

The corrected rect owns framing and playback pinch/pan bounds. LUT, false color,
zebra and peaking follow the picture correction; scope measurements and exports
retain source geometry. iOS uses its existing bounded CI/Metal path; Android
uses native final presentation geometry. No new decoder, sampling loop or camera
command is introduced. The photo viewer supplies a DE-SQ toggle and options.

Qualification: native regression tests cover factors, persistence, visibility,
rendering and picture geometry. iOS simulator UI checks exercise the presets,
custom retention, direction, rotation and cached video playback. The operator
accepted the feature after testing the development build on an iPhone 16 Pro Max.
Physical Android qualification remains an exception because no Android device
was attached; the maintainer authorized merging with that check outstanding.
This functional acceptance does not establish measured camera-connected cadence
or sustained thermal performance.

## Camera EV meter

Both shells offer a tap-only **EV** toggle beside ND in View Assist and settings.
The toolbar button uses the text **EV**. The saved on/off choice controls the
camera meter in DISP 1. Its transparent 28 × 180 pt/dp footprint stays just inside
the actual picture's left edge (6 pt/dp inset), nominally 16 pt/dp above vertical
center, including portrait and desqueeze. A thin white line and small sun marker
use the same dark glow as other HUD readouts. The signed number is above, with +3 and −3
at the line's ends. It moves upward before shortening to leave 12 pt/dp around
the actual assist toolbar, including expansion. If neither side of the toolbar
leaves 72 pt/dp of height, it hides temporarily until the toolbar closes.
It has no drag/resize controls, inspector, DISP 2 pin or playback presentation.
Legacy EV placement/size preferences and pins are ignored; activation is retained.

`cam_expo_param` offset 15 supplies camera-metered EV in third stops, separately
from configured compensation at offset 6. Missing/unsupported bytes show a dash
without a needle. No histogram, transfer curve, scope demand or polling is added;
the existing 5 Hz status publication carries updates. Camera settings and
recordings are unchanged. See the [protocol evidence](../handbook/src/content/docs/protocol/commands.md#camera-metered-ev).

Qualification: Pocket 4 Pro and Nano captures show the meter changing while
configured EV remains fixed. Pocket 3's 44-byte layout is supported by captures,
but independent meter movement on that body remains unqualified. The field's
precise metering algorithm and calibration are not inferred from the trace.
The revised EV toggle, native reading, portrait/both-landscape bounds and live
frame progress passed a physical iPhone 16 Pro Max check on 2026-09-22. This
short check does not qualify sustained thermal performance or all camera modes.
The subsequent slim sun-marker design, EV text button, toolbar clearance,
portrait/both-landscape bounds and continued frames passed a fresh physical
iPhone check on the same date. The final white/shared-glow styling passed
simulator checks; its live rerun could not reach a connected monitor.
**Android physical qualification remains pending** because no device is attached.

## Android Multiview (in validation)

Android Multiview follows the iOS stage: camera-list grid button, shared-network
setup wizard, empty four-slot Center stage, camera picker, tile readouts and
timecode, per-tile LUT/record, Record all/Stop all, red tally, Grid/Center
stage, Fit/Fill, DISP clean, WI-FI button, bounded repair, device-only saved
networks, saved layout preferences, camera Wi-Fi return with a persistent
cleanup ledger, and double-tap into borrowed Live View (grid button replaces
lock, Media hidden). Stage geometry is `MultiviewPresentationLayout` ported to
Kotlin; station commands, join/station/scan/discovery/support decisions and
`MultiviewRecovery` come from the Swift core over JNI.

Android-only differences:

- Source copy is **Phone hotspot**; Android has no hotspot password API.
  Hotspot detection is the tethering interface (`swlan*`, `ap*`, `wlan1`).
- Local Wi-Fi reuses the current Wi-Fi by SSID, otherwise requests it with
  `WifiNetworkSpecifier` (WPA2). LAN sockets bind to the Wi-Fi `Network`.
- The watchdog snapshot includes the Android decoder's output clock,
  reference-loss flag and last IRAP age (as single-camera Android does); `rebuildVTSession`
  rebuilds the codec, keeps the picture and requests an IRAP.
- Returning from borrowed Live View rebuilds every tile decoder and requests a
  keyframe, since all tile surfaces are recreated.

Physical Galaxy S25, 2026-09-23 (Pocket 4 Pro + Nano, phone hotspot): setup,
provisioning, discovery, identity check, preview, Auto LUT, tile and group
recording, promotion, Grid, Fill, DISP clean, Live View round trip, watchdog
repair and camera Wi-Fi return (one Nano reset failed and succeeded on the next
close). Pending on Android: Local Wi-Fi join, landscape/tablet, four cameras,
Pocket 3, app-switch recovery and thermal behavior.

### Per-camera connection setups (discussion #406)

iOS saved cameras carry OpenZCine-style setup chips: **Camera Wi-Fi**, plus
optional **Wi-Fi** (a router, which the iPhone joins too) and **Hotspot** added
per camera, for every Osmo body. Both reuse the Multiview station sequence, now
shared as core `StationJoin`, then verify the camera's `07/07` identity on that
subnet before registering. Bodies without a captured preview profile (Action,
360) take its experimental path. A Camera Wi-Fi connect after either sends
`07/48 00` first to restore the access point. Add setup's camera scan returns
the camera to its access point on the same link. Core, iOS simulator and
portrait/landscape UI checks pass. Physical iPhone 16 Pro Max with a Pocket 4 Pro
(2026-09-24, `PhysicalStationSetupTests`): Add setup › Wi-Fi from the camera scan,
Wi-Fi from the camera's access point (live 23 s after the join), Camera Wi-Fi
back (live in 13 s) and Wi-Fi again (24 s) all went live and stayed live.

Android has the same chips, Add setup sheet (the shared `StationNetworkSetup`
form with per-camera copy), connect progress and failure actions. Its station
sequence is a Kotlin `StationJoin` mirroring core, which Android Multiview now
uses too; the session binds the datalink to the Wi-Fi `Network` (the hotspot
path is unbound) and verifies `07/07` over UDP before registering. Exceptions:
Android has no Personal Hotspot prompt, since it detects the tethering
interface directly and a hotspot failure says so. The hotspot setup and Action 6
still need physical proof on both platforms.

### Shared Multiview network wizard

Both shells now use the Add setup interaction: Wi-Fi/hotspot choice,
current/saved/nearby network groups, automatic bounded camera scanning, manual
entry, remembered passwords with show/hide, compatibility guidance and inline
join errors. Selection remains possible during a scan; Connect waits for cleanup
before joining the host network. Back/Cancel and stage shutdown retain cleanup
ownership. Assigned cameras keep network setup read-only. Every new stage still
requires an explicit network confirmation.

iOS Add setup and Multiview share one `StationNetworkSetupView` and one camera
scan implementation. Android's `StationNetworkSetup` is a 1:1 port for both
Add setup and Multiview: the same large sheet (grabber, 38 dp top corners,
full screen in landscape), inline title with Cancel/back, page stack, choice
cards, grouped network rows, password and hotspot pages, Shared Wi-Fi page,
copy, sizes and scan rules, checked side by side on an iPhone 16 Pro Max
simulator and a Galaxy S25. Exceptions: Android copy says phone, hotspot and
this phone where iOS says iPhone, Personal Hotspot and Keychain, with Android
Settings paths; the bar title and buttons use the system font, drawn as iOS 26
glass capsules; the spinner is Android's; there is no configured-SSID list
(iOS `NEHotspotConfigurationManager`) and no in-wizard Location prompt, so a
missing permission or Location off shows the Settings row instead. Passwords
remain in the existing device-only stores. This
changes setup only; live ACK, watchdog, decoder and enable budgets are unchanged.

Automated qualification includes iOS Add setup and Multiview navigation/password
entry in portrait and landscape, and Android emulator scan-cancellation cleanup,
connect ordering and failed-join retry. Repository and platform checks are recorded
in the PR. Physical qualification remains pending: XCTest installed only its
test runner before timing out enabling UI Automation. The app was subsequently
installed directly on the iOS 27 iPhone and its running bundle verified; this
does not establish camera-connected setup or AP return. No Android phone was
attached.

### September 27 layout cleanup qualification

The shared Wi-Fi/hotspot form aligns fixed-height headings and field tops,
reserves a bottom safe-area/keyboard footer for Connect, and keeps manual
network entry reachable below long scan lists. iOS native tests retain each
camera's original display host through scrolling, promotion, Grid and rotation.
Android instrumentation likewise retains four TextureViews and decoder owners
with zero SurfaceTexture destruction across the same transitions, including a
real touch swipe and pixel checks against the underlying background. Repository
checks, 778 iOS native tests (one expected skip), simulator/Watch builds,
1,142 Android JVM tests, Android build/lint and 29 focused emulator cases pass.
The iOS UI flows cover the stage, scrolling/promotion, bounded popups, Wi-Fi
form alignment/footer, and tab selection in portrait/both landscapes. A complete
physical iPhone + Pocket 4 Pro/Nano run passed these layouts, borrowed Live View,
Settings tabs/fades, 5-second and 35-second app switches, and first-Exit AP return.
Real camera readback confirmed 180° at 25 → 50 → 25 fps as 1/50 → 1/100 → 1/50;
the test restored the original format, shutter and exposure preferences. The
joystick was inspected on the phone with LUT on/off. No new cadence or thermal
measurement is claimed, and no physical Android phone is attached.

One earlier full run left the Pocket 4 Pro picture stale after borrowed Live View
and a 5-second app switch. A reduced handoff run and the subsequent complete run
passed without a production recovery change. Its cause remains unresolved;
these passes do not establish repeatable recovery in every presentation state.

### Shutter angle through format changes

Both shells preserve an explicitly chosen manual-video shutter angle when the
operator changes frame rate in Live View, Multiview or a preset. The matching
shutter time follows camera format confirmation through the existing command
mailbox. Passive picker reseating cannot overwrite saved angle intent. Direct
shutter-speed choices, Auto/Photo and retired camera editors cancel obsolete
pending angle work; camera telemetry remains authoritative outside the bounded
transition. The regression tests cover mixed old-shutter/new-FPS snapshots,
mounted picker reseating and command order. Physical readback qualification is
recorded with the September 27 cleanup above.

### iOS connection failure copy (2026-09-28)

iOS pairing names its blockers: Local Network denial (detected from
Network.framework `.waiting` / `localNetworkDenied`, with Open Settings),
Personal Hotspot hosting during a Camera Wi-Fi join, and denied or powered-off
Bluetooth (the scan no longer times out while the system prompt is open). Local
Network privacy and Personal Hotspot are iOS platform concepts; Android has
neither, so those checks are an iOS-only exception. The DJI Frame Tap / DJI
Mimo pre-check ("Before pairing, turn off DJI Frame Tap and force quit DJI
Mimo.") and the 20-second empty-scan hint are shared copy; Android's permission
and scan UX lands them separately with identical wording. iOS single-camera
pairing now treats `0x07/0x45 00 06` as a deferral and retries twice after a
Bluetooth reconnect, matching both shells' Multiview. Android single-camera
`completePairing` still accepts `00 06`; that is an open exception until the
Android shell adopts the same retry. No physical iPhone or Android device was
used for this change.

### Common-control connection lifetime (2026-10-02 candidate)

The iOS common DJI adapter now has one lifetime per native connection. Operator
reconnect retires the old controls before replacing the target, including a
saved-camera scan. Recovery preserves the common session identity and advances
its link epoch. Owned close invokes existing native teardown once; borrowed
Multiview return retains the tile's native owner, and Settings/Media coverage
does not disconnect. No new camera command or stop-record action is added.

The shared binding and semantic scenarios have Swift/Kotlin mirrors; Android
session composition and verification follow in the coordinated DJI candidate.
The iOS private-simulator tests exercise the real Pocket session with unopened
SIMULATED datalinks through owned and borrowed shared-shell paths. Physical
camera/device qualification remains untested on both platforms. This foundation
does not complete the root/monitor/settings/media migration.

## Common Pocket monitor composition candidate

Both shells compose the actual connected or explicitly borrowed DJI session
through `AppShell`, `MonitorScreen`, common recording/timecode status and common
system-control positions. Settings and Media use the shell's one cover state
and retain the monitor. Return from a borrowed Multiview monitor releases its
view once while the tile keeps its transport and decoder. Watch relay keeps its
existing remote-source experience.

ISO, manual shutter speed, Kelvin and EV capture fields retain typed values
and the editor opened with the gesture or drum. Unknown recording/mode cannot
approve video capture. Basic focus mode and zoom cycle taps use the common
admission path; DJI tracking strategy, angle preference, Auto ISO limits,
exposure mode, locks and iris strategy remain bounded native actions.
Continuous zoom pinch/dial completion preserves its existing color-restoration
ordering. Native Settings/Media contents and transport ownership remain the
later P-1/P-2/P-3 work.

Automated checks and SIMULATED native fixtures are recorded in the execution
handoff. Physical iPhone/Android camera qualification for this composition is
untested; earlier hardware evidence does not qualify the new shared root.

## Apple native picture adoption candidate

The iOS Pocket adapter now uses the shared OpenCineApple decoder, assist engine,
source bus, compositor, frame baker, picture host, scaler and upscaler. The app
supplies the existing measured DJI profile and official look data. Native pixel,
format and presentation tests retain their existing numerical expectations.

Live camera calibration uses actual decoded reports on the runtime's current
source lease. A covered clip keeps a separate ceiling and tap history. Initial
attachment and recovery reset seed from the actual source owner; unknown reports
stay absent. Retiring an old runtime or clip cannot erase its successor. Covers
and borrowed Multiview return retain the tile's source and picture ownership.

This increment changes iOS native ownership. Android retains its existing native
decoder/rendering ownership and its actual consumer checks are recorded in the
handoff. Physical iPhone camera, assists and recovery qualification for the new
Apple ownership is untested. Remaining session/recovery/keepalive orchestration
and continuous DJI gesture migration leave full P2 unfinished.

## Apple connection-run ownership candidate

The actual iOS pairing, credentials, AP/station join, identity and registration
workflow now belongs to OpenCineDJIApple.DjiAppleConnectionRun. The app retains
saved-storage namespaces, permissions, native picture/watchdog, gimbal teardown
and full recovery policy. Captured attempts fence delayed and synchronous callbacks;
registration stays synchronous before initial enable, with original command pacing.
Android keeps its existing connection owner and platform-specific station/subscribe
cadence. SIMULATED traces prove workflow parity; physical qualification is untested.
Full P2 and the prior optical automation limitation remain unfinished.

## Apple heartbeat ownership candidate

iOS moves the actual registration loop, path-loss grace and Selfie Flip fallback into
OpenCineDJIApple. The app retains native picture/watchdog/gallery and motion policy.
Timing, command bytes and order stay unchanged; manual-clock/native endpoint checks cover
retirement and borrowed ownership. Android already owns its native registration in the
shared DJI layer and receives no timer or command change. Its actual native-staged consumer
gate remains required for the coherent shared candidate. Physical camera qualification is
untested. Full P2 and the pre-existing optical UI automation limitation remain unfinished.

## Apple recovery-episode ownership candidate

iOS now composes OpenCineDJIApple.DjiAppleRecoveryEpisode over the actual
ConnectionRun. The old app task, generation, retry loop, discovery race and
storm ledger are deleted. The app retains saved-identity enrichment at both
donor sampling points, permissions, secure storage, native teardown, picture
observations, motion and media policy. Complete recovery snapshots precede
observable notification, and captured attempts fence native cleanup and
synchronous same-camera replacement. Explicit transport ownership is required
before admission; borrowing a decoder does not grant connection authority.

The original eight attempts, 30s discovery, 180s total/attempt budget, 2.5s card
grace, stage deadlines and command pacing remain. The original task-group join
behavior also remains: a cancellation-ignoring OS wait may delay outer timeout
completion, while its late continuation cannot act against a successor.
Android retains its existing DJI scheduler and platform cadence; this is an
Apple-only execution-owner extraction, with neutral backoff mirrored separately.
The operator detail string uses a Swift Unicode escape for its original glyph;
runtime text is equivalent.

The five executed old-loop goldens and two demonstrated donor defects are
preserved in the execution proof. Shared affected manual-clock checks pass;
actual adopter compilation/native/full consumer qualification is pending.
SIMULATED registered/enable labels establish synchronous host order, not
physical wire qualification. Physical camera recovery, full P2 and the prior
optical UI automation limitation remain unfinished.

## Apple playback-feed, audio and conform ownership candidate

Pocket replaces its copied AVPlayer output/display-link/assist pipeline and audio
tap/polling implementation with the existing OpenCineApple owners. The app keeps
its measured DJI calibration, HDR preference, diagnostics, AVAudioSession policy
and typed operator-effect conversion. Output attachment still precedes native
item replacement; source retirement and old-owner shutdown affect only the
captured source. Portable conform preview uses OpenCineMedia's existing policy
and mirrored Swift/Kotlin vectors.
The original public tap and video-layout compatibility helpers remain unchanged
until the whole player/layout migration.

Unknown clip audio now stays absent through the meter overlay and inspector.
Known PCM zero remains measured silence. Android native playback keeps its
existing platform owner in this Apple adapter exception. The portable Swift
conform alias passes the actual Android native-staged consumer gate.

Two native retirement fixtures now establish a real encoded clip and AVPlayer
output through the existing owner constructor. Their original histogram,
output-attachment and successor-retirement assertions remain. The generated
clip is SIMULATED and both fixtures pass with their original assertions.
They do not expose a public test-only frame input.

Verification passes: 280 portable tests, strict concurrency, repository and
handbook checks, both simulator architectures, all 50 affected native iOS tests,
506 Android tests without skips, lint, debug/release assembly and JNI41 validation.
Staged and packaged native libraries match. Physical playback remains untested.
Whole player workflow/page, gallery/DUML, assists and delivery ownership remain
separate work. Full P2 and the prior optical automation limitation remain
unfinished.

### Pocket shared native export owner

iOS original copy and encoding, LUT baking, quality levels, export progress,
readability and metadata sidecars now belong to `MonitorMediaExporter`.
The app retains Documents/exports, filename extension rules, original error
cases and the D-Log/D-Log2 cube and embedded shot-color metadata policy.
The encoded-value and both-direction exported-movie golden assertions remain.
New app-adapter fixtures cover copy bytes, destination/name, metadata sidecars,
optional absence and preparation/completion progress. Repository checks,
both simulator architectures and all eight selected native tests pass.
Physical iPhone export remains untested.

This ownership move is Apple-only. Android continues sharing original files
with its existing delivery path; no Android conversion feature is added.
Full player/delivery workflow ownership and full P2 remain unfinished.

### Pocket actual DJI media producer

The actual connected camera now exposes an optional shared media service.
Playback entry, catalog wire order/assembler/pagination and finite live return
move into OpenCineDJIApple. The app retains primitive IO, captured snapshot facts,
genuine recovery admission and cache/favorite/view policy. Native ingress captures
its authority before actor queueing. Endpoint/catalog retirement stays separate
from same-session return, including the existing nil-driver recovery behavior.

Unknown/no-response catalog work retains cached records with the existing
list-failed message, an explicit correction from the donor's empty publication.
Actual empty catalog completion remains known empty. Gallery-open refusal,
newest-page fallback and all original recovery/cache assertions remain intact.
Thumbnail/transfer/delete operations remain absent in the optional service.

Shared owner/manual-clock and mirrored connection registration scenarios pass.
Pocket portable/strict/repository gates and both simulator architectures pass;
all six original recovery, eight original cache and two actual-port native methods
pass. Android shared/consumer gates, native staging, packages and JNI41 pass.
Physical camera behavior remains untested. The browse owner is Apple-specific;
Android retains its existing owner. This is a producer prerequisite, with app
production growing by 34 lines after explicit authority/registration bindings.
Whole library/cache/player ownership and full P2 remain unfinished. No pin move.

## Assist owner source proposal, 2026-10-04

Candidate only: the Apple shell composes shared assist state/snapshot, option and placement
owners, scope plots and retained native inspector work. DJI look catalog, color mapping,
measured 247/223 preview profile, warm-up bodies and camera-specific focus/attitude chrome
remain explicit app/integration inputs. Existing preference keys and numeric fixtures remain
preserved. The optional shared toggle side effect is nil by default; Pocket warms false
color before live persistence and after playback persistence, matching its original order.
Direct property changes do not trigger that hook. The actual inspector uses its source lease.

Temporary Android implementation exception: existing Android assist state/sample owners
remain in place pending a separate prerequisite proposal for shared immutable sampling-time
clip facts, per-model scope/inspector ownership and actual feed/playback lease composition.
The shared hook proposal is mirrored in Kotlin with a nil Pocket Android callback, preserving
its original absence of native warm side effects. Both candidates await reviewed application
and automated qualification. Physical iOS/Android and operator behavior remain untested.

Source review correction: Swift assist warm-up reads hasPreparedLUT from the actual cached
state owner, independent of clean/unpinned visibility; the app retains lutEnabled as the
other original condition. Querying availability does not resolve a look. Kotlin state
never owns LUT preparation, so no unused mirrored cache API/storage is added there; its
actual Media render plan/native owner already carries the prepared cube fact. Callback
API remains mirrored and nil by default. The admitted Apple inspector render now captures
inspectorFrame, the actual retained publication lease; inspectorSource remains the cheap
configuration tuple. These source corrections and the resolver-count scenario are unrun.

The app look provider starts not ready and returns nil before any catalog/native lookup.
After original preference/custom-file migration and last-color restoration, the factory
marks that provider ready and performs its original enabled-only final refresh. Shared
initializer defaults stay unchanged. A proposed shared readiness scenario records the
first native look request only after the restored selection/transfer are available.

The scope correction removes the old app ScopeTraceRenderer, vectorscope renderer and
texture pool. Shipping plots use shared MonitorUI Metal owners. ScopeTraceMetal is now
a typealias, so unchanged waveform/parade/scissor numeric assertions exercise that actual
shared geometry. The app display adapter keeps original LiveHDRDisplay configure,
effective HDR and present gain, including screen-capture SDR policy. Three proposed
SIMULATED native tests host the actual shared wave/parade/vector views and exercise
make/update display configuration, pixel format, layer EDR/colorspace and delegate owner.
They do not claim physical HDR brightness or rendered-pixel qualification.

### Applied Apple assist and combined delivery candidate

The reviewed Apple assist owner proposal is applied locally beside the seven-file
shared delivery adapter. Original app native fixtures remain unchanged. Added shared
state scenarios preserve every original test body; narrow formatting touches changed
code only. Shared delivery and DJI source are integrated locally in the owned checkout.
Combined app portable, strict, repository, both-architecture iOS and bounded native
qualification are pending. Prior settings/DJI results qualify their earlier sources,
not this uncompiled combined candidate. Android assist adoption remains a separate
source proposal, with the current Android implementation retained. Physical behavior
and full thin-app exit remain untested/incomplete. No pins or remote refs move.

## Apple ActiveTrack owner candidate

The Pocket iOS candidate delegates the complete ActiveTrack request/report/polling
workflow to OpenCineDJIApple. Existing native face/focus presentation, transport
admission and operator actions remain app policy. Wire commands, request IDs,
box math, 500ms cadence, six idle ticks and short post-CLEAR push hold retain their
existing meanings. Late old-driver acknowledgements and reentrant outgoing
publications cannot start work or mutate a successor tracking request.

This is an Apple-only native ownership increment. Android retains its existing
integration-owned scheduler and public behavior. Ten manual-clock integration
scenarios and four actual CameraSession native methods are prepared but unexecuted.
Compilation, simulator qualification and physical camera behavior are untested
for this candidate. No app pin or published interface has moved.

The paired Apple camera-settings candidate moves the whole serialized GET/SET
chain into DJIApple, including mandatory GET-before-DSP-patch and glamour disable.
Native audio meters, focus/face presentation, saved preference keys and operator
pins remain host policy. Existing raw bytes, GET order, nil/unknown semantics and
ordinary rollback behavior remain intact. Twelve tracking and ten camera-settings
manual-clock cases plus six actual-session native methods are source prepared;
none has been compiled or executed. Android retains its existing integration
request scheduler. Physical behavior and the full session checkpoint remain open.

### Apple tap-focus ownership candidate

A source-only Apple candidate moves the complete tap-focus sequence into DJIApple. The
existing untracked PREPARE, point/hint/commit order and three 800 ms deadlines remain
unchanged. iOS focus clamping, reticle/face behavior and diagnostic copy stay in the app.
Android keeps its existing integration workflow and no UI/command behavior change is
proposed there. Simulated continuation and actual absent-transport host fixtures are
prepared; automated/platform/physical qualification has not run for this candidate.

### Apple format-poke and zoom-color owner candidate

A source-only paired extraction retires12 native workflow methods and their copied task,
color-hop and queued-stage state. DJIApple owns both first-picture format changes/waits and
actual D-Log-confirmed queued zoom release, original mailbox options and wide-angle restore.
The actual app composition retains single-format editor/shutter policy, gesture/HUD and
ISO preferences/logging; no whole workflow callback remains.11 native callers and the actual
incoming-status confirmation hook are wired to the owner. All existing numeric and native
goldens are retained unchanged.23 new manual-gate shared scenarios and4 actual nil-transport
native scenarios are proposed, uncompiled/unexecuted. Android preserves its existing
integration behavior. Physical format/zoom/color/ISO behavior remains untested.

## All-camera Storage cache scope

Settings on iOS and Android count and clear every camera bucket through the shared
cache owners. Valid interrupted Clear roots remain counted and prepared deletions
can be retried. Live child symlinks do not redirect cache ownership. Clear removes
cached clips, thumbnails and camera indexes; the current gallery retains its
operation fencing and cache revision, and reloads from the camera when connected.
Favorites, preference keys and existing on-disk namespace spellings stay unchanged.
Physical verification of this adoption remains untested.

## Android release initialization

Android keeps the ML Kit component registrar constructors that its release
shrinker otherwise removes. Every release bundle runs the shared OpenCine dex
check, and pull requests build that bundle. This is Android SDK packaging; iOS
uses Vision and needs no corresponding runtime change.

## Validated custom LUT replacement on Android

The Android shared picker uses the supplied custom library for bounded document
imports and deletion. A rejected, oversized or truncated replacement keeps the
valid original, selected identity and prepared look. An accepted same-name
replacement refreshes the existing live, playback and inspector plan. Custom
filenames, list order, categories and displayed copy keep their current policy.
Explicit imports select and arm the stored look; Auto and official Auto retain
their current selection and arm. Deleting the selected custom look returns to
Auto and arms, as before.

The Swift picker already uses its validated, locked atomic store and refreshes
prepared and inspector payloads after import. Its source is unchanged for this
Android adoption repair. Automated source qualification and integration are
tracked in the existing LOOK-7 task handoff. Physical Android verification
remains untested; this is the recorded qualification exception for this change.

## Corrected hotspot help in the staged Chinese review catalog

The staged iOS review catalog follows the current Bluetooth and Wi-Fi connection help: camera Wi-Fi, a common Wi-Fi network, and this device's personal hotspot are distinguished. This does not change either platform's connection behavior, the OpenCine pin, or the shipped language list. Independent privacy/permission review and language opt-in remain separate.
