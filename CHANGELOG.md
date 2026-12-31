# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Prepare iOS Simplified Chinese translations for review. The language is not enabled yet.

- Mac: the module runs optimized for Mac, so text and controls show at normal Mac size instead of
  the whole window scaled to 77 %. In the dock the picture is centred below the status row with no
  dark band above it, a window stays at least 800 by 600, and the scroll wheel steps ISO, shutter,
  WB and the other dial settings while the pointer rests on one or its popup is open (a mouse
  detent is one step, a trackpad steps every short distance, down or right is the next value; a
  fast spin sends the latest value). The iOS and Android apps are unchanged (OpenCine #403).
- Mac: in the dock the camera window works like a desktop app. The title bar is a toolbar with
  the tabs, the take (STBY or REC and the timecode), and real Media and Settings buttons. One status
  row under it shows link, battery, card, format, log profile, mode and audio, and the picture starts
  below it. There is no interface lock on the Mac. Keys: ⌘R record, ⌘, settings, ⌘⇧M media,
  ⌘1 to ⌘9 a tab, ⌃⇥ and ⌃⇧⇥ the next and previous tab, D the display overlays. Its tab is named Osmo (was Pocket); the webcam input keeps its name. The iOS
  and Android apps are unchanged (OpenCine #403).
- Mac: the app builds for Mac Catalyst as the Osmo camera module of the OpenCine desktop app
  (`just macos-build`, manifest in `macos/module.json`). Started by the OpenCine dock, it feeds
  its clean picture to the dock's webcam input. Its window carries the dock's camera tabs in the
  title bar and moves like any Mac window (needs OpenCine 0.2.0). Not released yet: it waits for the hardware pass
  and Developer ID signing. The iOS and Android apps are unchanged (OpenCine #403).
- Mac: pairing a Pocket or Nano moves the camera onto the Mac's network (a router or venue
  Wi-Fi the Mac reaches by Wi-Fi or Ethernet) instead of the camera's own Wi-Fi, which a Mac
  cannot join. The network and its password are asked for once and reused for every camera
  after that, with Change network on the pair page. The iOS and Android apps are unchanged
  (OpenCine #403). The network page names the Mac's current Wi-Fi and the networks it sees
  nearby (Location allowed); with nothing to list, Other network is its first row and a line
  says why.

## [1.1.0] - 2026-12-22

The operator-facing iOS and Android lists are in the
[1.1.0 release notes](handbook/src/content/docs/releases/1-1-0.md).

### Added

- iOS and Android: network setup shows which Wi-Fi bands the Osmo Nano and Action 6 can join, and
  Android warns when the phone is on 6 GHz.
- iOS: share a clip as Original, High, Medium or Low, with the size shown first.
- On supported iPhones and Android phones, tap Voice in View Assist to listen for commands.
  Say “Camera, start” or “Camera, stop” to control recording. You can also recall a saved
  preset while the camera is idle. Long-press Voice to choose which commands to allow in
  Settings under Controls.
  Voice acts right after the command instead of seconds later. The monitor shows what to say,
  the words it hears and a check when it takes a command. Untested on hardware.
- Phone Control on iOS and Android. Turn or tilt the phone to steer the gimbal.
  Motion Control is one card with Phone and Waypoints tabs. Save path keeps a move
  with pauses and supported zoom changes; Play path repeats it immediately, after a
  delay or with a paired gamepad's right stick. Start video recording separately.
  When it cannot start, Phone Control says why and offers Switch to Follow in FPV and
  Direction Lock. It stops with a message when the gimbal does not follow.
- Teleprompter on iOS and Android: preview pasted text, TXT/Markdown files or
  direct HTTPS script links before saving offline. PROMPT in View Assist shows
  the reader over the live picture; hold it for opacity, preview, size, speed
  and mirror controls. Buttons beside Play change the speed while you read.
  Camera recording stays with the existing monitor controls.
- iOS and Android: Multiview's LAYOUT button opens a layout picker with Center stage, Side by
  side (two cameras, each 16:9) and 2 × 2, in place of the Grid and Center stage toggle. Press,
  hold and drag a tile onto another to trade places; the letters follow the tiles, and the order
  is kept for the next Multiview (OpenCine #482). Untested on hardware.
- iOS and Android: when the cameras of the last Multiview are found again, the Add camera tile
  offers Reconnect last cameras. It opens each into its old tile through the normal add, with the
  same serial number check, and never takes a camera another device holds. Multiview still opens
  empty (OpenCine #447). Untested on hardware.
- iOS and Android: Settings, System, Help & Feedback has Request a feature, which opens a new idea in
  the project's GitHub Discussions.
- Reference frame on iOS and Android: REF in View Assist compares the live picture with a saved
  frame. Save the live frame, or pause a clip in Media and use it as the reference. Blend lays it over
  the picture, Split shows it on one side of a divider you can drag, and Blink alternates the two.
- iOS and Android: GUIDES adds 3:2, a custom ratio, frame scale, and opacity for the guides and the
  mask. The main guide is solid and comparison guides are dashed. GRID adds 4x4, DE-SQ adds 1.25×,
  and Multiview has a GUIDES button that draws the frame guides on every tile.
- iOS and Android: the midtone zebra can mark the recording curve's 18% grey (Midtone marks, Mid
  grey), and LIGHTS shows the clip lamps, the posts or both.
- iOS and Android: scopes have an Opacity setting, pinch to resize and double-tap to reset, and the
  histogram can shade safe crush, middle gray and safe clip.
- iOS and Android: ROT in View Assist holds the screen's rotation without locking the controls.
- iOS and Android: in playback, a rotate button turns the clip a quarter per tap, 100p and 120p clips
  can also preview at 48 to 60 fps, photos zoom to 8x, and clip details show the bit rate (and the
  codec on Android).

### Changed

- iOS and Android: Share is one page with Send to, Look, Quality and File details. As shot is the
  default. On iPhone and iPad the last look and quality are remembered.
- iOS and Android: the second download of an open clip is called Saving full quality and shows its
  progress in the player.
- iOS and Android: false color and zebra take turns, so turning one on turns the other off.
- iOS and Android: peaking has a 0 to 100% sensitivity slider instead of three steps, and a Mono
  background switch. iOS also adds Yellow.
- iOS and Android: the LUT split line can be moved with the Divider slider, from 5 to 95%.
- iOS and Android: Low Power Mode and Battery Saver slow the scopes only, never the picture.
- iOS and Android: the record time left reads in hours from one hour up, for example 1h25m.
- iPad: a narrow window in Split View or Slide Over gets the phone layout.

### Fixed

- iOS: in Multiview with four cameras, the strip of other cameras scrolls again in landscape.
  Hold and drag still trades places.
- iOS and Android: Multiview brings a camera out of media mode by itself, and leaving Media no
  longer blocks the next live view.
- iOS: closing a connection delivers its last commands first. The app closed the socket right
  behind them, so the camera could stay in playback, keep a borrowed gimbal setting or finish a
  move by itself. Untested on hardware.
- iOS and Android: Remove and Reconnect stay available while a Multiview camera recovers, and
  Remove also cancels a connection.
- iOS and Android: Multiview looks for a camera for up to a minute after it joins the Wi-Fi, and
  retries when the camera is not ready to pair.
- iOS and Android: Wi-Fi packets that arrive out of order no longer freeze the picture, and a short
  repair no longer shows "Restoring picture" or closes a tile's settings.
- iOS and Android: on shared Wi-Fi or a hotspot, clips are requested at the camera's real address.
  When a camera does not share its files there, Media shows only the clips saved on the phone,
  says how many more are on the camera and offers its own Wi-Fi. Untested on hardware.
- Android: Media asks the camera again after a reconnect instead of keeping the last answer.
- iOS: sharing never encodes a clip again without saying so, and a baked LUT keeps the clip's bit
  rate, 10-bit picture, audio and timecode.
- iOS and Android: TimeLapse starts and stops from the app on the Nano, Pocket 4 and Pocket 4 Pro,
  in Live View and in Multiview. The app sent these cameras the video command, which they ignore in
  TimeLapse. Untested on hardware.
- iOS and Android: a record start that had to be sent twice no longer shows "camera rejected that
  value" while the camera is already recording.
- Android: the View Assist tool panels open on the left, as on iOS, clear of the Settings, Media,
  DISP and record buttons.
- iOS and Android: in portrait, the View Assist tool panels end above the record row, so their last
  options can be reached.
- iOS and Android: Phone Control follows the phone at the gimbal's own speed, as head tracking
  does. It was held to 45° a second, and a quick turn ended it. A phone held still now rests the
  gimbal. Untested on hardware.
- iOS Multiview uses the camera mode for TimeLapse start and stop and recognizes shutter
  refusals. A previous link's recovery can no longer restart the active connection (#739).
- iOS: opening Settings from a Multiview tile in Live View now shows the page and lets you
  return to the grid. The system status bar no longer overlaps the camera readouts (#742).
- iOS checks unfinished Multiview cleanup for the selected camera when reconnecting over
  Camera Wi-Fi, so an interrupted LAN session can restore the camera access point (#745).
- iOS: the whole Record all control in Multiview can be tapped, and nothing behind the open share
  popup, in playback or in Media, takes touches or is read by VoiceOver.

## [1.0.0] - 2026-12-01

First App Store release of the iOS app, after 0.2.0. The operator-facing lists are in the
[1.0.0 release notes](handbook/src/content/docs/releases/1-0-0.md). Builds against OpenCine
`80247e7`.

### Added

- iOS: privacy manifests (`PrivacyInfo.xcprivacy`) for the app and the Watch companion. They
  declare the required-reason APIs the code uses (UserDefaults, elapsed time since boot, file
  timestamps inside the app's container) and the data that leaves the phone only by the
  operator's choice: opt-in crash, hang and feed reports with a random install identifier, and
  the Report a problem form (message, optional reply email, chosen images, optional technical
  details).

### Changed

- iOS: live streaming (added in 0.2.0 as untested on hardware) is confirmed on real hardware
  (2026-11-30) and is a 1.0 feature: Twitch, YouTube, Facebook, Instagram or a Custom server from
  Settings, Sharing, Live stream, then Go live. Pocket 4 Pro **1080p from camera** is still
  unverified on hardware.
- iOS: App Store builds no longer mention TestFlight. After Share Diagnostics or a screenshot the
  note, and the Share Diagnostics help in Settings, name <support@openpocketcine.app> or a GitHub
  issue; TestFlight builds keep the TestFlight wording.
- iOS: the camera permission text says the app does not use the device's cameras (the linked
  external USB capture source is not offered on Pocket).
- iOS: the local setup templates (`*.local.xcconfig.example`) no longer ship inside the app.

### Fixed

- iOS: long freezes while live (Sentry OPENPOCKETCINE-IOS-4Z, -50). Status messages from the
  camera now reach the screen in one batch instead of one at a time, gimbal debug text is only
  built when the diagnostics read it, and each video frame reads the assist settings once
  (OpenCine #398).
- Camera Wi-Fi after a Wi-Fi or Hotspot setup on newer Pocket 4 and Pocket 4 Pro firmware: the
  app no longer waits about 15 s for the camera's access point role, it moves on once the role is
  stable (OpenCine #399).

## [0.2.0] - 2026-11-22

New version train after 0.1.8. The operator-facing iOS and Android lists are in the
[0.2.0 release notes](handbook/src/content/docs/releases/0-2-0.md). Builds against OpenCine
`4d043fc`.

### Added

- iOS: live streaming of the monitor's camera to Twitch, YouTube, Facebook, Instagram or a Custom
  server (plain `rtmp://` allowed there with a warning, for TikTok LIVE): Settings, Sharing, Live
  stream, then Go live over the picture. Camera Wi-Fi blocks it; a shared Wi-Fi network or the
  phone's hotspot allows it. While the monitor is closed, a Live pill at the top shows the stream
  with Stop. Untested on hardware (discussion #54).
- Android: the same live streaming (Live stream card on the Sharing tab, Go live on the monitor,
  the Live pill with Stop at the app root). Untested on hardware.
- Live stream quality: when the camera feed is below 1080p, the card offers **1080p upscaled**
  beside **Camera feed**, on iOS and Android.
- iOS, Pocket 4 Pro: **1080p from camera**. The camera publishes its own 1080p stream to the phone
  over the phone's hotspot or a saved shared network, and Go live relays it. Pocket 4 and Pocket 3
  stay hidden, and Android does not offer it yet.
- Zoom panel: holding zoom opens one panel on the trailing edge with the current zoom, three
  presets, a ramp key and a vertical ruler. Drag the ruler for smooth zoom (two decimals, a tick
  every 0.1x); tap an empty preset or hold any preset to save the current zoom, tap a saved one to
  go there. The ramp key opens a **Preset ramp** popup (Off, or 0.5 s steps up to 10 s). Replaces
  the half-disc zoom dial on iOS and Android.
- Go live sits under the timecode block (top right) and steps aside while the zoom panel is open.
- **Camera presets** card, first on the Settings Controls tab: save the connected camera's exposure
  and white balance under a name and recall them; recall reports what the camera skipped.
- GUIDES options add **Action safe** and **Title safe**, each with a size, drawn inside the frame
  lines on live view and playback.
- Android: the photo viewer has the playback View Assist bar (peaking, false colour, zebra) with
  the same options as clips.
- The monitor's lock button also holds the screen rotation, upside-down landscape
  included, so a phone mounted inverted no longer flips when it is levelled (discussion #564).

### Changed

- Pocket 4 Pro: digital zoom now reaches 18x (DJI's November 2026 firmware). On older firmware the
  camera stops at 12x and the zoom readout shows 12x (#645).
- Android Multiview matches iPhone: toolbar order Layout, Camera, Fit, LUT; tile tally (`REC 01:05`,
  `STBY`); the format line; a rejected record shows its note on the tile; and the settings popup
  follows the iPhone order and keeps its editor across a record start or stop. iOS Multiview now
  runs on OpenCine's shared Multiview screen with no visible change.

### Fixed

- A Pocket 4 Pro that reports an unrecognized Wi-Fi role is switched to station mode once
  instead of being refused by Wi-Fi or Hotspot setups and Multiview.
- iOS AirPods head tracking no longer drives the gimbal in FPV or Direction Lock, where it
  jumped the gimbal toward its limit; Calibrate asks for Follow or Tilt locked instead.
- When the gimbal is past the head tracking range, head tracking stops and says so instead
  of freezing silently while it re-sent gimbal setup about ten times a second.
- Diagnostics record the head tracking targets sent to the gimbal, with the gimbal mode and
  attitude layout, to help diagnose tilt near level.
- With subject tracking on, a frozen picture starts its first repair after about 2 s instead
  of about 6 s: the tracking poll no longer counts as a camera setting change.

## [0.1.8] - 2026-10-30

Public beta, cumulative since open beta build 128 (0.1.5). The operator-facing iOS and
Android lists are in the [0.1.8 release notes](handbook/src/content/docs/releases/0-1-8.md).

This beta is a parity and reliability update built on the shared OpenCine
foundation. Camera setup, the monitor, settings, View Assist, media and playback
use more of the same components and behavior as the other OpenCapture apps,
while keeping DJI camera capabilities and Pocket's familiar operating layout.

### Parity and reliability update

- Shared monitoring controls, camera setup, settings and media behavior are
  aligned across iOS and Android; camera-specific capabilities remain available.
- Landscape places colour beside codec. Portrait preserves readable rounded
  card-space values and cutout clearance, and Android restores the readout glow.
- Shutter Angle applies angle picks and follows exposure-mode and frame-rate changes. Supported
  native ISO, Auto ISO limits and native ISO selection are restored.
- Pocket 3 on current firmware: AirPods head tracking calibrates instead of
  waiting for the gimbal, small nods no longer swing the gimbal the long way,
  and Double-tap Level and Motion Control read its position.
- A long Media visit hands the live picture back correctly. Playback preserves
  Pause while buffering, seeking and scrubbing, and on app return.
- Camera-clip deletion, full-resolution caching and multi-clip sharing use the
  current selection. Camera playback and empty-filter states have clearer copy.
- Refused camera Wi-Fi joins offer practical recovery guidance. Android opens
  Wi-Fi settings for Wi-Fi failures and explains pairing timeouts.
- Watch and relay commands retain their camera/session ownership checks;
  mismatched watcher versions are told to update, and Watch capture works while
  the phone is locked.
- iOS no longer hangs while capture readouts update during long sessions, and
  VoiceOver no longer reaches live controls under a covering screen.
- Android no longer freezes while the live picture rebuilds after rotating or
  returning to the app. Playback stays paused after Share on both platforms.
- Shared diagnostics distinguish transport, decode and presentation incidents.
  This improves investigation; it is not a claim that every dropout is fixed.

The final camera/device walkthrough remains required before the next external
beta. The full release covers both platforms; platform-only details are called
out in the tester notes.

### Added

- Feed incident reports on iOS and Android separate incoming video, decode
  acceptance and display activity to help investigate interruptions without
  adding camera polling or network traffic. This does not establish a fix for
  every reported live-view dropout.

- False color **Read** option for every scale on iOS and Android. LOG (the
  default) reads the raw signal like the waveform, with the full highlight
  range. 709 reads log through the camera's official Rec.709 look, the way RED
  Video Mode, ARRI and most monitors apply false color, so 18% gray lands in
  IRE's green and clip means clipped in the Rec.709 image.
- **CineStop** false color on iOS and Android: five whole-stop zones around
  18% gray. Dark green is −2, yellow-green −1, gray 0, light pink +1 (skin
  anchor) and soft yellow +2 (upper skin limit). Red is clipped at the
  camera's own ceiling and violet is crushed. Other shadows are flat dark
  gray and other highlights flat light gray, so scene texture never
  distracts. Each log curve (D-Log, D-Log2, D-Log M, HLG, Rec.709) is
  decoded to real scene stops first, so a zone means the same stop on every
  curve and camera. CineStop is the default scale for new setups.
- MIRROR View Assist options on iOS and Android: **Horizontal** (on by
  default, the existing flip) and **Vertical**. Both on turns the monitor 180°
  for an underslung camera, such as on a car mount. Live View on every render
  path, the glass backdrop, the Apple Watch preview and video playback follow
  it; tap to focus, drag to track, focus and face boxes, the tracking cancel
  key and LEVEL roll map through it. Recordings and scopes stay unflipped, and
  Vertical does not change joystick directions.
- Per-camera **setups** on Android **Your cameras** (discussion #406), matching
  iOS: each saved camera keeps Camera Wi-Fi and can add **Wi-Fi** (a router this
  phone joins too) or **Hotspot** (this phone's hotspot) from **Add setup**.
  Setup chips switch between them, a progress bar shows the four connect steps
  and a failed connect offers Edit setup, Try again or Camera Wi-Fi. The
  station sequence moves out of Multiview into a shared Kotlin `StationJoin`,
  and a Camera Wi-Fi connect after a setup restores the camera's access point
  first.
- AE lock on iOS and Android: a still long-press on the live picture locks Auto
  exposure by pinning the camera's current ISO and shutter as Manual. The focus
  box turns yellow with an AE-L tag, EXPOSURE reads AE-L, and a sun-and-lock
  key beside the focus recenter button (left side in portrait) returns to Auto.
  Choosing Auto or Manual under EXPOSURE also ends the lock; Manual keeps the
  locked values. The press only buzzes when a lock is possible, so holding the
  picture in Manual is silent. White balance Mode and the WB tile's drag dial
  add AWB Lock left of Auto, which sets Custom at the camera's live Auto Kelvin
  snapped to the Kelvin drum. While locked, WB stays on AWB Lock and the tile
  reads AWB-L; Auto or Custom releases it, and a WB change on the camera ends
  it. Neither uses a camera-native lock.

### Changed

- Android release packages shrink unused code and resources, retain native
  camera and rendering entry points, and associate crash reports with the
  matching release mapping. Full-screen setup follows Android 15 and later.

- Record is never a blind toggle on iOS and Android: the lamp, record
  confirmation, gamepad, Apple Watch and watcher relay send an explicit start
  or stop for the state the camera reported. Right after connecting, a press
  waits for the camera's first record state ("Waiting for the camera's record
  state") instead of guessing. ISO, white balance and record go through one
  camera session per connection; on iOS the HUD shows the value the camera
  reported, with a pending state until it answers (the Android HUD is
  unchanged).
- Apple Watch, the watcher relay and a confirmed record command act only on the
  camera they showed. After a link change the watch says "Camera changed. Try
  again." instead of acting on another camera, and with Multiview Live View open
  a watch press is refused rather than sent to another camera.
- Multiview **Record all** and a tile's record (iOS and Android) send an
  explicit start or stop per camera after checking the confirmed plan again.
  Each tile shows its own result ("No confirmation · check camera", "N of M
  confirmed") and nothing is stopped or rolled back because another camera
  failed. A camera in Photo mode disables Record all and its own record action.
  The record confirmation closes when a camera's link is replaced or its
  capabilities change; on Android it now closes on the same changes as on iOS.
- Frame.io on iOS refuses an account, folder or file ID containing `/`, `?`,
  `#`, `\`, whitespace or control characters before sending any request. The
  saved sign-in is unchanged.
- Shared UI, media math, DJI camera control, Multiview record plans, Frame.io,
  gimbal motion, the watcher relay wire and the iOS video decoder now come from
  the shared OpenCine package (one repository). No visible change intended: screenshots, golden media
  numbers and relay wire bytes are unchanged.
- The previous CineStop false color scale is now called **Video**. Saved
  choices keep the same scale under the new name.
- False color code cleanup on iOS and Android.
- Android icons match iOS on every shared control: Multiview's LUT tool uses
  the View Assist LUT glyph and Exit an X, Live View battery, eye, tracking
  cancel, Fit/Fill, ISO native star, WB Auto and Face Priority badges, the
  recovery overlay, media selection and share, Settings reset and the Wi-Fi
  setup rows use the iOS Lucide glyphs. A test keeps both icon sets identical.
- The Android Wi-Fi and Hotspot setup wizard, on Multiview and on a saved
  camera's Add setup, now matches iOS page for page: the same sheet and title
  bar, choice cards, network groups, password and hotspot checklists, pinned
  Connect button and Multiview's Shared Wi-Fi page. Saved cameras' own Wi-Fi
  names are no longer offered as Multiview networks.
- Camera, recording and settings tabs use only a bottom or left edge line with
  a highlighted selected segment, without boxes, fills or inter-tab dividers.
  Settings scroll content fades in opacity at available edges; the painted
  MORE overlay is removed.
- Multiview Center stage has a larger landscape 16:9 main picture with bottom
  in-picture readouts, Wi-Fi below Exit, Live View's horizontal View Assist
  palette floating over the main picture, DISP beside Record and a far-right
  scrolling strip of three retained camera feeds with soft alpha fades.
  Landscape Grid uses the same chrome, with DISP kept above Record. Portrait
  puts Exit and Wi-Fi in the top-left corner; Center stage shows the camera
  values under the main picture and a fixed tool column beside the other
  feeds, and Grid runs full-width feeds with the palette right of Record,
  mirroring DISP. The selected tile shows its camera values inline with the
  tile footer, and tiles no longer have dark top and bottom gradients.
- Multiview Camera settings is a side panel like the gimbal drawer: camera tabs
  across the top, vertical category tabs on the right and a live preview of
  that camera's feed sized to the panel. Return to Multiview takes Live View's
  Lock slot and style. Add camera always offers the empty big tile first.
- Multiview starts newly added cameras with Auto LUT enabled, shows HH:MM:SS
  timecode and reuses Live View's camera battery gauges. Camera options open in
  a compact floating menu. The toolbar gains a Camera settings button with
  a tab for each connected camera, reusing Live View controls while feeds stay
  on the stage. Exit sits at the top-left with Live View Lock styling; the
  Wi-Fi icon uses Live View Settings styling. Removing the session heading
  and tightening the left gutter gives tiles more space.
- Multiview on iOS and Android uses the Add setup Wi-Fi/hotspot experience:
  current, saved and nearby networks, automatic camera scanning, remembered
  passwords, compatibility help and inline retry. iOS shares the same wizard
  and scan implementation with Add setup. Scan cancellation restores camera
  Wi-Fi before handing off the Bluetooth link; password entry keeps its layout
  when the keyboard opens. Fixed headings align both columns; Connect and manual
  network entry stay in a bottom safe-area/keyboard footer.
- The on-screen joystick has a Small, Medium or Large size under Settings →
  Controls (Medium, the default, is about 15% larger than before). On
  iOS its ink turns dark gray over a bright picture and light over a dark one,
  from a 4 Hz luma sample of the feed under the stick, because live video on
  iOS is composited on its own display plane where blend modes have no effect.
  Android keeps native contrast blending.
- Double-tapping the same spot on the feed starts object tracking there, as on
  the camera and Mimo. A new track no longer flashes on a face the camera was
  tracking before.
- Live View indicators are glass pills with the icon beside a coloured value:
  camera battery, phone battery and one link pill that swaps between signal and
  feed fps on tap. Tool buttons across the app share one system size, and
  scrollable lists fade at their edges.
- On iOS the REC setup button shows the current format and colour profile
  (for example 4K 25p over D-Log2), aligned with the timecode.
- Refreshed the website with current app captures, iPad and level examples,
  simpler navigation, and equal iOS and Android open-beta choices.
- Android Live View uses about half the app CPU on a Galaxy S25 with a live
  Pocket 4 Pro (1.83 to 0.88 G cycles/s with a LUT; 2.07 to 1.12 with LUT,
  PEAK and WAVE), at an unchanged 25 fps. Face AF looks for faces at 10 Hz
  until one appears and hands ML Kit NV21 converted natively, the always-mounted
  assist palette no longer wakes Main on every 120 Hz vsync, and status frames
  stop re-serializing an unchanged status. Face AF then runs ML Kit on 320×180
  (it found the same faces as 640×360 in 30 to 54% less time) and WAVE / PARADE
  reuse the previous build as their trail, bringing LUT to 0.62 and LUT, PEAK
  and WAVE to 0.81 G cycles/s: 66% and 61% less app CPU than 0.1.5 (1), about
  55% less for the whole phone. Sideload build 0.1.5 (2) carries it. A `perf` build type and
  `just android-perf-soak` make the measurement repeatable
  ([Android pass](docs/audits/2026-09-24-android-perf-pass.md)).
- Android `feed: cadence` diagnostics now log IRAP and parameter-set counts,
  the admission gate state and the decoder's configured, hold and surface state,
  to help narrow down which gate stops decoding when Live View freezes.

### Fixed

- Media gallery taps remain valid after the active source changes or reconnects.
- Playback controls distinguish waiting for data from an operator pause. Pause
  stays available while waiting and prevents a late buffer refill from restarting
  playback. Apple playback reports its actual transport state through the shared
  owner; Android uses the existing player listener.

- Paused media playback stays paused through looping, seeking and scrubbing
  instead of resuming unexpectedly.
- iOS archives include the camera-purpose information required by linked
  external capture support; archive validation rejects a missing value before
  upload.

- Android scopes, zebra and false color read the clip ceiling of the feed they
  show. A Multiview tile or playback scope no longer moves the live feed's
  WAVE 100 and false color clip, or the reverse.
- Frame.io on iOS stays signed in when a token refresh returns no new refresh
  token (it used to force a sign-in at the next expiry), and cancelling an
  upload batch reports "Cancelled." instead of counting failed clips.
- Android Live View shows the whole picture with the camera held upright,
  such as an Osmo Nano turned to portrait. The renderer cropped the vertical
  frame to its middle 16:9 strip before grading and cropped it again for
  display, so the picture was heavily zoomed in with no way back out.
- Live View no longer mirrors when you pan past 90° with the joystick right
  after connecting (iOS and Android). The app sometimes mistook its own pan
  for a camera reconnecting in selfie position, which mirrored the picture
  and inverted the stick until release. Multiview tiles keep the Live View
  pose after closing.
- A dropped feed recovers about 2.5 s sooner. The app's own restart request
  no longer counts as a camera setting change that holds the next repair
  step.
- Traffic Lights, histogram lamps, zebra and false color now agree on what
  clipped means on iOS and Android. The lamps used to fire from 95 IRE on
  any channel, so a scene just under clip lit every lamp while the waveform
  and zebra showed nothing. All of them now use the camera's measured clip
  shelf, about a third of a stop under the live-tap ceiling because the 8-bit
  live stream puts a blown D-Log2 highlight at 242–244 rather than the 247
  ceiling, and zebra at 100% finally marks clipped highlights. Limits and
  CineStop paint a blown highlight fully red instead of a faint pink blend.
- Android portrait Live View shows a vertical camera picture whole, like iOS:
  it fits inside the picture area and rests on the control bar. Sizing it to
  the area's height clipped both sides on narrow phones.
- Android pairing no longer stalls before the Bluetooth scan starts. First run
  asked for Location, Nearby devices and Nearby Wi-Fi together and scanned only
  when all were granted, so Approximate location or a denied Wi-Fi permission
  left the camera unfound (Android 12 also ignores a precise-only location
  request). Discovery now needs only **Nearby devices** on Android 12 and newer
  (Location plus Location services on Android 10 and 11). Precise Location is
  asked in Wi-Fi and Hotspot setup, where it shows this phone's Wi-Fi name;
  joining camera Wi-Fi needs no permission. Once Android stops showing the
  dialog, **Allow** becomes **Open Settings**; without Nearby devices, **Turn
  on** falls back to Bluetooth settings. Diagnostics journal scan start, stop, failures
  and 10 s advert counts, and the report header lists Bluetooth, Location
  services and each permission.
- Android pairing tells you to turn off DJI Frame Tap (it blocks pairing and
  connecting) and force quit DJI Mimo on every phone near the camera: a tip on
  the first pairing step, a **Still looking** hint after 20 s with no camera,
  and the end of the error when the camera never answers pairing or the video
  link. The wording matches iOS.
- The gimbal joystick no longer stays on Fast after head tracking or a Motion
  Control take. Both switch the camera to Fast with tilt unlocked; iOS and
  Android now put back the operator's Speed and Tilt locked setting about a
  second after the gimbal is released, and before a disconnect. Picking a
  Speed or Mode mid-run keeps that choice.
- Motion Control plans each point's tilt from where the camera points at Start
  (like head tracking and Double-tap Level), so tilting the handle after
  saving points no longer turns a 38° move into a 110° one.
- Gimbal attitude (`0x04/0x05`) is read only from the known 50-byte layout on
  both platforms. Another length used to parse as pan 0 / tilt 0, which could
  throw Motion Control and head tracking at the wrong pose.
- Pocket 3 gimbal attitude from current firmware (49 bytes) is read as a second
  known layout on both platforms; other lengths still fail closed. iOS head
  tracking calibrates instead of waiting for the gimbal, and Double-tap Level
  and Motion Control read the pose on iOS and Android. For this layout, native
  pitch targets stay continuous around the calibration, Start or live pose, so
  a small nod near level no longer wraps past 180 degrees and drives the gimbal
  the long way to its stop. Pocket 3 hardware validation is pending.
- The iOS `head-motion` journal row now counts why headphone samples were
  rejected (stale, stamped in the future, or superseded) with the last
  rejected age, so a head-tracking report with zero accepted samples is
  diagnosable.
- iOS pairing names what blocks it instead of failing at "Step 4" after a minute.
  A denied **Local Network** permission is detected on the video link within a
  few seconds and offers **Open Settings**; the permission prompt now appears
  during pairing, before the link opens. **Personal Hotspot** stops the camera
  Wi-Fi join with "Turn off Personal Hotspot, then try again." and keeps the
  saved camera password. A system Bluetooth prompt left open no longer fails
  the scan, and denied or powered-off Bluetooth get their own messages (the old
  one asked for "camera access"). The first pairing step says "Before pairing,
  turn off DJI Frame Tap and force quit DJI Mimo.", a 20-second empty scan
  repeats it with activation and distance, and video-link and Bluetooth
  timeouts name it too. A `0x07/0x45 00 06` pairing reply is a deferral, not
  approval: single-camera pairing reconnects and retries up to twice, as
  Multiview does. Diagnostics journal Bluetooth state and scan counts, every
  video-link open step, interface names on Wi-Fi addresses, and a
  `localNetwork:` header line.
- iOS reliability reports skip watchdog-termination tracking on development
  builds (reinstalls read as watchdog kills), keep Sentry's memory, thermal and
  foreground contexts, and mark memory warnings in feed incidents. The glass
  backdrop no longer blocks the playback pull thread on the main queue once per
  frame.
- Gimbal joystick diagonals move as fast as straight pushes on iOS and Android.
  Deadzone, response curve and sensitivity now act on the stick's throw length
  and split back along its direction; per-axis curves ran a full 45 degree
  throw at about 0.71x. A corner throw is clamped to the stick circle.
- The AE lock haptic is a stronger double heavy tap on both platforms.
- Android landscape Live View battery and link pills sit clear of the picture,
  aligned with the Lock button, instead of overlapping the feed by 6 dp.
- Android portrait Live View shows the Recenter focus button after an
  off-centre focus tap, in the same slot as iOS: leading of the joystick, on
  its bottom edge. The zoom chip (optical and digital-crop ranges) and the
  portrait storage readout gain the same dark glow as iOS.
- A selected shutter angle survives frame-rate changes in Live View, Multiview
  and preset format changes. The matching shutter time is sent after camera
  format confirmation; opening the picker no longer overwrites the saved angle
  with a transitional reading.
- Multiview Exit retries the captured temporary pairing refusal before showing
  an error, waiting for the old Bluetooth link to close on iOS. Successful
  cameras are left alone and genuine failures retain their cleanup record.
- iOS Multiview now forwards lost-frame signals after background suspension to
  the existing decoder recovery policy. Fresh camera packets no longer hide
  that failure, and decoder repair retains the camera connection while waiting
  for a new picture.
- Android Live View no longer crashes on MediaTek phones when it opens. The
  decoder's frame buffers were requested without GPU sampling usage, which the
  Vulkan import requires; MediaTek's graphics driver crashed on them. The
  native import now also refuses such a buffer and falls back instead of
  crashing.
- Live View no longer freezes for up to 8 s after a single lost video packet.
  The keyframe request is no longer held behind an earlier request the camera
  already answered. After a reconnect that brings video back without a usable
  keyframe, the picture is repaired after 15 s instead of staying frozen until
  the operator leaves.
- Android Live View no longer crash-loops on MediaTek phones whose Mali driver
  faults while importing decoder frames into Vulkan. Two launches that die
  during that import switch Live View to the non-Vulkan path for that app
  version, and native crash reports now name the phone model and SoC.
- Feed incident reports are graded by outcome: only incidents whose recovery
  gave up are errors, interrupted ones are warnings, and recovered or
  suppressed ones are info.
- iOS clip playback no longer hangs, and gets closed by the system, when you
  switch clips while the previous clip's frame is still being processed.
- Tapping to move focus no longer snaps briefly back to the camera's previous
  point before settling on the new one.
- On iOS a vertical camera feed fits whole in portrait above the system bar,
  without cropping its bottom edge, and Live View refits when the camera flips
  between horizontal and vertical. Capture value drums open on the current
  value instead of sliding in.
- The collapsed View Assist palette always shows the most-used tool.
- The joystick and gimbal controls on iOS and Android now use the same dark
  glow as other live-view controls, improving separation from bright footage.
- Android Live View no longer crashes on some screen sizes while gimbal controls
  are shown. Float rounding could make the Motion editor's default placement
  range empty, and `coerceIn` threw (Sentry OPENPOCKETCINE-ANDROID-6/7/8). The
  exposure meter placement had the same pattern.
- A frozen picture with video still arriving no longer waits 16 s on one
  keyframe request. The decoder repair resends the request every 2 s until the
  camera answers; after two unanswered requests (about 4 s) it renegotiates the
  camera endpoint, keeping Bluetooth and camera Wi-Fi. Field data: the camera
  answers in 0.1 to 1.1 s when it answers at all, and on the Pocket 3 the
  request brought the picture back 0 of 52 times.
- Pocket 3 "keeps connecting and disconnecting" (iPhone and Android): a repair
  that runs out of time while the camera is still sending video no longer
  disconnects Bluetooth and starts a full reconnect. The watchdog takes the
  stall back and repairs the endpoint instead, for at most three repair cycles
  (about 60 s) without a picture; then the normal reconnect runs.
- A video stall with the camera still talking now renegotiates the endpoint
  1.5 s after its one keyframe request goes unanswered, instead of 5 s. On
  build 158, 36 of 37 such stalls only recovered after that renegotiation.
  Zoom, AF-C, gimbal and camera-setting holds still apply.
- Feed incident telemetry: iOS records the endpoint and rejoin repairs, so
  `recoveredBy` no longer credits an earlier enable; `lastIrapAge` reports the
  last keyframe the decoder accepted (Android now fills it too). Android keeps
  an exhausted or recovered verdict when a disconnect follows, keeps one
  incident session across automatic reconnects like iOS, and records
  first-picture resends. An incident still open when the operator disconnects
  ends as `userEnded` (a warning) on both platforms, not `suppressed`.

### Public beta additions

- Media grid is staggered: portrait photos stand upright and every item fills the space above it.
- Caching and downloads show a live speed beside the percentage.
- Media selection leads with an Exit selection close; the bar keeps All, Share and Delete.
- Pinch-zoomed playback fills the screen past the clip's letterbox.
- Landscape Photo moves setup values to the status corner.
- iOS: connecting no longer freezes on Starting live view.
- Share finishes a clip whose cache the player left running or stopped.
- Bluetooth Remote Shutter is opt-in on iOS and Android; iOS ignores late volume changes.

## [0.1.5] - 2026-09-24

Cumulative operator-facing notes for the open beta build 138 (0.1.0) → 0.1.5
update are in the [0.1.5 release notes](handbook/src/content/docs/releases/0-1-5.md),
and for the build 63 → 102 update in the
[beta 102 release notes](handbook/src/content/docs/releases/beta-102.md), each with
separate iOS and Android lists.

- Experimental AirPods head tracking now maps shared-forward head direction to
  native gimbal angles with a 100 ms command horizon. Stale measurements,
  inactive scenes and old control callbacks cannot continue driving. Manual
  and programmed movement take priority; physical response qualification is ongoing.

### Added

- Android **sideload APK** for devices without Google Play, such as field
  monitors: one arm64 package for Android 10 or newer on GitHub Releases
  (`sideload-v0.1.5-1`). It is signed with its own key, so remove a Play copy
  before installing it. Process: `docs/android-play-ci.md`.
- **LEVEL** View Assist on iOS and Android: roll and tilt gauges against
  gravity from the camera's own attitude sensor, laid out like a Nikon Z virtual
  horizon (roll along the bottom, tilt right of centre), with a round bubble for
  top-down and straight-up shots. Shows **No level data** instead of
  a false level when attitude stops.
- Gimbal drawer **Double-tap**: keep **Recenter**, or choose **Level** so a
  joystick double-tap (and gamepad Circle/B) moves the lens to world level or
  straight down / up, with a toast that confirms the result. Experimental until
  checked on more cameras.
- **Osmo Action 6** support on iOS and Android, implemented from the
  2026-09-21 Mimo survey: live view (one `0x09/0xa8` enable to receiver `0x41`,
  AVC, no Nano gate or Pocket prepare), Normal 10-bit / D-Log M color with the
  official Action 6 cube, Photo and Timelapse capture bytes, and the
  Action-specific album favorite layout. An **APERTURE** tile takes the FOCUS
  slot: live iris readout and the aperture strategies the camera offers.
  Gimbal, tap focus and focus modes are hidden. Not yet checked on a physical
  Action 6; see the Action 6 handbook page for what is and is not wired.
- Per-camera **setups** on iOS **Your cameras** (discussion #406): each saved
  camera shows **Camera Wi-Fi** plus, after **Add setup** (a native sheet),
  **Wi-Fi** (a router; the camera scans as the page opens and lists networks as
  it finds them) and **Hotspot** (name filled from that scan) chips, on every
  Osmo camera including Action 6. The camera moves onto that network with the
  Multiview commands and goes live only on the address that proves its
  identity. A Hotspot connect first asks you to turn on Personal Hotspot unless
  the phone already shows it in use. Connecting shows a progress bar with one
  line of status; a failure offers Edit setup, Try again or Camera Wi-Fi and
  names router causes (WPA3-only, MLO, client isolation). The next Camera Wi-Fi
  connect restores the camera's own access point. Wi-Fi and Camera Wi-Fi are
  checked on an iPhone 16 Pro Max with a Pocket 4 Pro; Hotspot and Action 6
  are pending, and Android is not yet ported.
- Experimental **Multiview on Android**, matching iOS: the grid button on
  **Your cameras**, the two-step Local Wi-Fi / phone hotspot setup, up to four
  identity-verified camera tiles with Auto LUT, per-tile and group recording,
  Grid/Center stage, Fit/Fill, DISP clean, bounded preview recovery, saved
  layout preferences, camera Wi-Fi return on close, and double-tap into full
  Live View for a tile. Protocol and recovery policy come from the shared Swift
  core. Checked on a Galaxy S25 with a Pocket 4 Pro and Nano; see the Multiview
  handbook for Android differences and open checks.
- Camera **EV** meter on iOS and Android: a slim white line with a sun marker,
  +3/−3 endpoints and the number above it. It sits inside the feed's left edge,
  slightly above center, and moves or shortens to clear the View Assist toolbar.
  Its toolbar button reads **EV**.
  Toggle EV in View Assist for DISP 1; hidden in DISP 2 and playback. It reads camera
  metering telemetry independently from configured EV compensation, with no
  image analysis or extra polling. Missing values show a dash. Activation is
  saved; placement stays fixed, with no drag, resize or pin controls.
- Motion Control Loop on iOS and Android moves back and forth: A→B→A or
  A→B→C→B→A, with the same leg durations and smoothed path in either direction.
  Countdown and the initial settle run once; turnarounds have no added pause,
  with position verification continuing during the return. Exact reversals accept
  directly observed arrival and return when native motor easing differs from
  constant speed, avoiding a false waypoint-verification failure. Pause/Resume and Stop
  remain available; failures end the loop. The compact editor keeps its header
  and action bar fixed, with scrollable settings and a bottom overflow fade. Points, durations, Smoothness and Loop
  remain in the camera session when the editor closes. Close during a run keeps
  the control pill visible. While paused, Restart replaces Clear and starts the
  saved program again from A with countdown and preparation. The corrected A/B
  loop passed an operator iPhone check; broader physical qualification remains pending.
- Motion Control keeps the existing zoom chip and long-press disc usable while
  the full editor stays open, so points can be framed without a separate slider.
  Closing the disc returns to the editor. Both shells remove hundredth
  rounding and whole-stop snapping from the general zoom dial, preserving
  fractional input through the camera's integer lens command conversion.
  Whole-stop haptics fire once per crossing. Physical lens smoothness remains
  under investigation.
- Motion Control transitions between different zoom amounts saved at A/B/C,
  including reverse loops and measured Pause/Resume. B's saved zoom remains exact
  when the angular path is smoothed. Zoom-changing programs are blocked in D-Log2
  while idle or recording, with no automatic color-mode change; current camera
  FORMAT limits also apply. Physical zoom response remains unqualified.

- Anamorphic Desqueeze (**DE-SQ**) on iOS and Android: live view, video playback
  and photo viewing share 1.1×, 1.2×, 1.33×, 1.5×, 1.6×, 1.8× and 2.0× presets,
  plus a remembered Custom factor from 1.00× to 2.00× in 0.01 steps. Horizontal
  and Vertical corrections fit the full picture; framing and playback zoom
  follow the corrected aspect. Live and playback activation are independent.
  Recordings, exports and scope measurements remain unchanged.

- **Report a problem** is visible at every pairing step on iOS and Android,
  including before the first camera is connected. It opens the existing native
  form with optional technical details and images; local **Share Diagnostics**
  remains in the pairing menu.

- **HDR display** (Operator Setup → Display): optional outdoor boost that uses
  the phone's HDR panel so live view, scopes, settings, media, playback and HUD
  type stay readable in sun. Off by default. The picture is a brightness aid,
  not a grade — WAVE / HISTO / zebras / false color still read decoded camera
  codes. Screen recording and AirPlay drop back to SDR so the file is not
  HDR-boosted. This is not the body's HDR/HLG recording mode.

- UI 2.0 for the native iOS and Android shells: reusable camera, pairing,
  settings, media and playback presentation with Sora typography, Lucide icons
  and the custom View Assist glyphs. Phones and tablets adapt across rotation.
  Blurred translucent surfaces replace the Liquid Glass treatment. Camera-value
  drums, compact assist palettes, tabbed inspectors and the half-disc zoom
  control retain the existing camera actions and live pipeline.
  New windowed tools start centered; audio uses movable slim vertical/horizontal
  bars with optional channel dB readings. Tap opens camera-control details;
  hold/drag opens the compact dial and commits only on release. FORMAT, COLOR
  and shooting mode open from the top; other camera values open from the bottom.
  Top pickers leave the lower camera values available. Pocket 4 Pro zoom uses
  single taps for 1×/3× and double taps for 6×/12×.
  Portrait centers the fitted feed below an independent status row; View Assist,
  FIT/FILL and the joystick cluster stay fixed above the camera values. The larger
  zoom disc reaches the screen edge above system controls. Motion Control keeps
  the joystick usable while editing and reduces shared updates during window
  dragging. iOS image previews receive raw pictures even with every scope off.
  iOS reduces repeated shadow rendering and settings-card layout work while
  preserving the approved HUD geometry. Assist previews retain their admission
  limit across tabs and remounts. Android settings switches announce labels and
  on/off states. Measured performance and device qualification, including the
  outstanding physical Android exception, are recorded in
  [performance](docs/PERFORMANCE.md) and [parity](docs/PARITY.md#ui-20-qualification).

- Scopes, LIGHTS, and ND move with a direct drag on both shells; corner grips
  resize directly. Scopes can sit partly under the top and bottom bars while
  reaching closer to the bottom and underneath the entire joystick cluster
  in portrait and landscape, with equal left and right edge spacing. The
  record/media/settings rail stays clear. Larger panels
  fit the available space after resizing or rotation.

- Saved-camera rows now show their own connection progress and Cancel action,
  with names above availability/actions. On iOS, Watch a feed is an eye button
  beside Multiview in the camera-list header.
- Gimbal controls use Mode, Speed and Ramp tabs in a wider trailing drawer.
  Its Motion Control footer opens the experimental editor. Both shells.

- Direction Lock replaces the unavailable Locked gimbal option on iOS and
  Android. It holds the camera's pointing direction while the handle rotates;
  choose another mode to release it. Menu mode readback follows camera changes.
  Selecting a mode switches off iOS AirPods head tracking. The separate
  joystick-hold Lock Gimbal investigation is paused; see [gimbal controls](docs/gimbal-controls.md).

- Apple Watch companion (#101): live preview, timecode, storage, camera
  battery, and record / shutter on the wrist. The iPhone stays the radio.
  A watch rec tap starts and stops without the phone confirmation sheet.
  Wear OS and a complication are follow-ons.

- Convert log on iOS Share
  ([discussion #295](https://github.com/erik-sutton95/OpenPocketCine/discussions/295)):
  technical D-Log ↔ D-Log2 rewrite so mixed 1× / zoom takes share one
  curve. Off by default. Exclusive with Bake LUT. Rec.709 display stays
  Bake LUT. Camera original untouched. D-Log M is out. Android share
  still the original (`docs/PARITY.md`).

- False color **IRE** is six video-level WAVE zones over grayscale
  (crush / near-black / 18% gray / +1 stop / 80 / 95 clip). **CineStop**
  (formerly PStops) is Video Mode IRE stripes over grayscale. Saved
  PStops still load as CineStop.

- ND view assist (discussion #196): toolbar **ND** (next to LIGHTS)
  meters the live picture against middle gray and suggests a screw-on
  ND to balance the frame. Small HUD chip, parked bottom-left above the
  assist bar; drag directly to move. Long-press **Units** switches Stops
  (`+5.0`), filter factor (`ND32`), and optical density (`ND 0.3` /
  `ND 0.4`). Off unless you turn the chip on. The app cannot set a
  filter. iOS and Android.

- Gimbal controls button beside the zoom chip (#47, #79, #48, #211).
  One sheet: Follow / Tilt locked / FPV / Direction Lock, Slow / Default / Fast,
  stick ramp Off / Soft / Medium, and Motion Control. The sheet parks
  like a capture picker (slide-up glass above the capture bar). Ramp smooths
  stick input changes (#260); releasing the stick still stops immediately. Motion Control
  uses camera-timed A→B (optional C) trajectories with waypoint verification.
  It preserves durations from 0.5 to 120 seconds without rate calibration or
  an artificial speed ceiling. C enables adjustable Bézier smoothing and a
  dashed preview; markers compensate for measured motion between reports.
  Start counts down three seconds. Pause holds the remaining path; Resume
  continues from the stopped pose. Stop discards the continuation. The wider
  editor has swipeable duration dials (left increases, right decreases),
  refresh icons and C hidden until B is set. Hold anywhere to move the editor;
  dragging the minimized pill suppresses button taps. Debug chrome is removed.
  Preparation selects Fast and tilt unlocked. No zoom SET during movement.
  Manual control, disconnect and ActiveTrack cancel the path. Native targets
  respect the reachable pan arc and tilt limits, including selfie orientation.
  Nano hides the button. Both shells; physical precision remains experimental.

- Experimental iOS Multiview for Osmo cameras on shared Wi-Fi: identity-verified
  discovery, saved stages, adaptive grid/Center stage, per-camera LUTs and
  timecode, individual/group recording, tally borders and borrowed Live View.
  Pocket 4 Pro, Pocket 3 and Nano have been monitored and recorded together.
  Android Multiview is deferred; setup cleanup and hardware validation remain
  open before release. See the Multiview handbook and `docs/PARITY.md`.

- Local VPN / ad-blocker warning (#239): Join camera Wi-Fi tells the
  operator to pause VPNs and ad blockers or exclude this app. If the well
  stays on WAITING FOR LIVE VIEW for 8 s with a local VPN on, the same
  hint appears on the well. Diagnostics reports include `vpn=on|off`.
  Handbook troubleshooting names AdGuard, Blokada, and RethinkDNS. Not a
  bind-ladder fix — official camera apps fail the same way.

- On-device diagnostics: redacted journal, exceptions, MetricKit payloads
  (iOS), and **Share Diagnostics** on Connection setup (first pair) and
  Operator Setup → System. A TestFlight screenshot copies a compact paste
  (Apple cannot attach files to that form). No name, location, or Wi-Fi
  password. No upload. `docs/diagnostics.md`.

- Live head-tracking debug: yaw ring (12 o'clock is SET) and a vertical
  pitch ring (arrow-right is 0). iOS only. White arrow is the SET-relative
  nose (AirPods +Y forward, +Z up); sky arrow is live gimbal pan/tilt.
  A nod does not drag yaw; an ear-to-shoulder roll does not drive the yaw
  ring.

- Head tracking (iOS, experimental): Operator Setup → Controls
  **Head Tracking (Experimental)**, off by default. **Calibrate Head
  Lock** is shared identity: that AirPods pose and that gimbal pose are
  zero. Δatt yaw/pitch from SET are pan/tilt in degrees (physical take:
  a 90° head turn is attitude yaw, not quaternion look-right; yaw is
  inverted onto stick right). Stick
  throw closes live `0x04/0x05` onto that pose. Roll is shown only —
  `0x04/0x01` has no roll axis. STOP clears SET. On-screen stick and a
  game controller win while held. Android has no AirPods IMU.

- Game controller (discussion #159): left stick pans and tilts with the
  same expo throw as the on-screen stick. Cross/A records (skips the
  rec-confirmation sheet). Circle/B recenters. Square/X is rotate-180.
  Triangle/Y tracks a face in frame or cancels. L1/R1 jump the zoom chip
  (out does not wrap to tele). L2/R2 hold-to-zoom (deeper trigger is
  faster). D-pad up/down ISO, left/right shutter. Toast Gamepad
  connected/disconnected; unplug rests the stick. Controls **Gamepad**
  row shows Connected / Not connected. Joystick Sensitivity 1–5 is the
  same gain as the on-screen stick. A mechanical stop pulses the phone
  and rumbles the pad only after that axis moves then stalls (Haptics
  setting). iOS and Android.

- Play closed-testing pipeline (GitHub Actions signed AAB → `alpha` track)
  and tester notes under `Apps/Android/Play/`. Wizard:
  `just android-play-setup`. Contract: `docs/android-play-ci.md`.

- Play CI matches OpenZCine: fail-closed `play-closed` secrets, signed AAB
  artifact, auto-upload on `main` once `ANDROID_PLAY_UPLOAD=true`. Dispatch
  can attach the first Console AAB before the Play API robot exists.

- Live feed **observe** line (`feed: observe diagnose=… watchdog=… disagree=…`)
  so a physical take can classify freeze-in-seconds (#148) against
  `LinkDiagnoser` without changing repair. Contract:
  `docs/connection-reliability.md`.

- Live recover no longer re-enables on every recording-format VPS hop, no
  longer rebuilds UDP 2 s after an encoder pause while status is still
  arriving, and re-arms pktType `0x02` ingest on the enable write (including
  after a UDP rebuild). First picture waits the GOP-reset grace before a
  second enable or UDP rebuild, and does not GOP-cut a live picture with
  `still holding for IDR`.

- LUT exposure compensation in the LUT popup (live and playback, iOS and
  Android): plus/minus in half-stops from −3 to +3, applied as input-referred
  gain before the Rec.709 cube. Pull 1–2 after ETTR so the cube's mid-grey
  lands. Not camera EV. Persists with View Assist. iOS Share **Bake LUT**
  has a **Bake exposure** row (on by default) that writes that pull into
  the file; off keeps the cube at 0.0. Android share/save stays the original.

- Playback Auto LUT reads the shot profile from QuickTime Keys
  `com.dji.camera.ColorGammaSxS` (Mimo Color Recovery's field) on the
  **original** take. The 720p LRF/XRF sidecar is Rec.709 even for D-Log /
  D-Log2, so Auto was turning the cube off. When the original is not cached,
  a 2 MiB HTTP Range of its `moov` tail is enough. Last live D-Log / D-Log2
  is the fallback when that atom is missing. `colr`/`nclx` stays Rec.709 for
  log. A Rec.709 live SET no longer turns Auto off after you monitored log.
  Opening the LUT sheet in playback no longer restamps Auto from the body's
  current SET (that was applying live D-Log2 on a D-Log clip). Shot color is
  stored next to the cached clip (`color.json`) so Auto still binds when the
  camera is disconnected. A **Proxy** tag marks 720p-only cache. Storage has
  **Full Resolution Caching** (on by default) so opening a clip also pulls the
  original; off keeps only the proxy.

- LUT picker is DJI / Creative / Custom. Built-in Rec.709 conversions are
  gone. DJI Auto uses the official manufacturer cubes (and last live log
  color on playback). Creative is Mono / Contrast / Warm / Cool.

- Android closed-beta waitlist on the landing page. The Android CTA opens a dialog
  with the Tally signup (email required; Osmo and phone optional). Submissions stay
  in Tally, not git.

- Android playback LUT / PEAK / FALSE / ZEBRA grade in GLES on the 720p proxy
  (ExoPlayer → OES surface → `FeedEffectsGlProgram` → TextureView), same order
  as live. WAVE / HISTO tap that GL copy, not a TextureView `getBitmap`. Export
  still pulls the original 4K file.

- iOS playback LUT / PEAK / FALSE / ZEBRA follow live present order on the 720p
  proxy (`AVPlayerItemVideoOutput` 420 IOSurface → `LiveAssistEngine` →
  `CIFeedView` as a sibling of `AVPlayerLayer`). Preview LUT is not
  `AVVideoComposition` (export bake still is). The output asks for Metal
  420, not 32BGRA, so AVPlayer does not convert every HEVC frame to RGB.
  LUT replace hides the player once Metal owns the cube, matching live;
  overlay stripes keep the identity layer. Nesting Metal inside
  `AVPlayerLayer` presented LUT replace as a black plate (zebra / peaking
  still showed through). The look unhides only after a bake lands. SwiftUI
  `attach` no longer invalidates the in-flight cube. Auto LUT uses the last
  live color mode so a disconnected library clip still binds the D-Log /
  D-Log2 cube. Grade is GPU-only (no per-frame CPU blit). Pixel-buffer
  pulls run on `opv.playback-pull`. The LUT display link follows the
  display (24–120 Hz) and only bakes a new player frame — it is not
  capped at 24 fps.

- Shared `FeedPresentPolicy` (Swift core + Android lockstep): skip duplicate
  GPU timestamps, latest-wins if a bake is busy, freeze is a 2 s flag (keep
  the last sample — do not flush), replace-grade unhides the drawable before
  present, offscreen feeds disable Metal/GLES, and one `0x09/0xa8` write at a
  time (`SerialSessionGate`). Recreating the processed feed re-paints the last
  decoded buffer.

- LUT grade stays on the 720p working raster (cap 1440 px): 4K originals
  downscale before the cube, the baker pipelines the next frame, and the
  player stays as underlay so an empty Metal plate cannot black the monitor.
  Panel fit is bilinear. Next/prev keeps that host — a slide identity
  rebuild left LUT on a departing view until the chip was cycled.

- Shared Lucide HUD icon catalog (`OpcIcon`) on iOS and Android. The vendored set is 72 official
  24px stroke glyphs (plus a filled star). Pairing, media library, playback, LUT 50/50, chrome-edit
  eyes, live top deck / capture strip / battery / assist tools (zebra stripes stay custom),
  portrait fit-fill, and recovery chrome use the same paths. SF Symbols remain on settings
  sheets and a few playback destinations.
- Android clip player View Assist rail (independent of live, persisted as
  `OpenPocketCine.PlaybackAssists.v1`) and high-frame-rate conform preview
  (Real time + 23.976/24/25/29.97/30, muted, stretched time labels). GPU
  LUT/peaking/zebra on playback is still a follow-up; chips already toggle.
- Starlight protocol handbook for BLE pairing, camera Wi-Fi, and DUML at
  [openpocketcine.app/docs](https://openpocketcine.app/docs/) (`just handbook`
  locally). Markdown lives in `handbook/src/content/docs/`.
- **Face Priority** on the Auto EV sheet. On: the drum is grayed, EV follows
  faces to middle gray (median of several; fast third-stops for 2.5 s after a
  face appears, then one third-stop every 1 s), and a face mark sits on the EV
  label. Off restores the EV from before the toggle, or 0.0.
- Calculated shutter angle (5.6°–360°) on the SHUTTER sheet. The camera still
  takes 1/N; we convert from the live frame rate.
- ISO sheet **Auto Native ISO** toggle (default on). Off keeps ISO when switching
  D-Log ↔ D-Log2 instead of hopping 400 ↔ 1600.
- Shared Swift protocol core for DJI Osmo Pocket: DUML framing, BLE discovery, SoftAP join, and
  HEVC/AVC live-view depacketizing.
- iOS SwiftUI shell with saved cameras, live monitor chrome, and GPU assists (LUT import, peaking,
  zebra, false color, waveform, histogram, guides).
- Android Jetpack Compose shell in `Apps/Android/` consuming the same Swift core over JNI.
- Public repository hygiene: `just check`, secret scan, landing page at openpocketcine.app.
- README support note for optional [Buy Me a Coffee](https://buymeacoffee.com/eriksutton)
  contributions, with a nod to animal charities.
- Landing-page and README media-library and playback mockups, with a Frame.io
  identification mark on clip upload.

### Fixed

- Android clip playback: Delete and Cancel in the "Delete this clip from the
  camera?" dialog now respond instead of playing or pausing the clip behind it.

- Osmo Nano no longer shows zoom controls. The zoom chip, pinch, hold disc and
  game controller zoom are hidden or inert, and no zoom command is sent. DISP
  settings list Zoom Chip and Gimbal Stick only when the connected camera has
  them. Gimbal, zoom and focus controls stay off for Action, 360, drones and
  unknown cameras until they are verified (#124, #413).

- Opening the gallery on the camera now opens Media in the app, like DJI Mimo,
  instead of being kicked back to live within a second. Leaving on either side
  returns the camera to live view.

- Android pairing no longer times out on phones where Bluetooth service
  discovery overlapped the MTU request (camera approval never appeared).

- The live picture no longer drops about 10 seconds after opening Control
  Center, a system alert or another overlay. The camera stops video when the app
  stops re-registering with it, and that 1 Hz heartbeat was paused whenever the
  app was not in front. It now always runs, and when video does stop the first
  repair re-registers, which restored the picture in about 2 seconds on an
  iPhone instead of a 16-second median reconnect. The camera's TCP link is now
  read continuously, as DJI Mimo does.

- Live picture recovers sooner after the camera stops sending video. Recovery
  sends one restart request instead of two before renegotiating the connection;
  in 1,960 field incidents the second request almost never helped and delayed
  the fix by about 5 seconds. On iOS, returning from another app renegotiates
  the video link instead of fully reconnecting, a short main-thread pause no
  longer freezes the picture until the next keyframe, and frames that arrived
  before a gap are no longer discarded. On Android, a decoder input miss now
  requests repair instead of leaving a smeared picture.

- Auto exposure on iOS and Android reads applied shutter telemetry for the EV
  caption instead of retaining the remembered manual shutter. Missing or
  unsupported applied values clear the shutter caption; Manual controls keep
  their configured readback. The operator confirmed the fix on iPhone 16 Pro Max
  on 2026-09-22; Android physical validation remains pending.

- Motion Control waypoint letters and the dashed path compensate for settled
  selfie orientation and MIRROR on both shells. Saved positions and motion
  commands are unchanged. Physical camera verification remains pending.

- Both shells can recover an established live feed after the decoder loses its
  video format while compressed frames keep arriving. The existing watchdog
  still owns the single repair and bounded escalation; startup and grace gates
  are unchanged. Core, native decoder and Android fallback regressions cover
  the defect. Physical camera qualification remains pending; the
  [Sentry audit](docs/audits/2026-09-21-sentry-crashes-dropouts.md) records the
  remaining discovery, dropout and native-crash investigations.
- Android Bluetooth setup checks rejected native writes instead of waiting for
  callbacks that may never arrive. The tolerated notification fallback advances
  to the next characteristic. Failed required notification registration and
  rejected pairing-arm writes fail promptly.
  Stage diagnostics distinguish connection, discovery and notification waits;
  the deadline stays bounded. The reported Android 13 timeout still needs
  affected-device confirmation.
- Android frame-timing diagnostics retire old records during Media browsing,
  including when playback setup fails and video keeps decoding off screen.
  Live recovery and reporting remain suppressed while browsing.
- Both shells wait for the camera's valid initial command window before
  registration, preventing a short handshake acknowledgment from seeding the
  wrong command sequence. Explicit compressed reference loss can request the
  existing bounded watchdog repair sooner, preserving readiness/grace gates and
  requiring output newer than the repair. These address defects found during
  [physical Android testing](docs/audits/2026-09-20-physical-connection-followup.md);
  cross-platform camera qualification remains incomplete.
- iOS keeps an established live picture visible when FPS statistics age out,
  instead of returning to startup Waiting for live view. Both shells preserve
  recovery after compressed-queue loss; retired Android drains cannot discard
  a replacement connection's keyframe. First-picture recovery is bounded even
  with fresh packets, and repeated camera controls cannot indefinitely suppress
  recovery at a stalled decoder or assembly stage. Automated regressions cover
  these failures; physical qualification remains pending. See the
  [connection audit](docs/audits/2026-09-20-connection-regressions.md).
- Returning from Media sends one accepted live start and waits for fresh picture
  within the existing recovery deadline. Opening Media retires older picture
  deadlines without interrupting an active connection negotiation. This prevents
  repeated stream resets on return and false reconnects during playback on both
  shells; physical qualification remains pending.
- iOS retiring live-video views cannot resize a replacement's display layer or
  reclaim its single-camera/Multiview feed bindings. This prevents a reproduced
  zero-size readiness failure during host replacement. Physical qualification
  and investigation of the remaining Sentry live outages are pending.
- Android live view speaks whole phrases to TalkBack instead of fragments: the
  REC chip reads state and elapsed time as one stop, battery rows name phone or
  camera and say "level unknown" rather than an unvoiced dash, the timecode says
  what it is, and assist cells read their tool name, state and hold gesture in
  place of a 9sp abbreviation. A labelled container needs
  `clearAndSetSemantics`; plain `semantics` and `mergeDescendants` both leave the
  child text behind as a second stop. `LiveChromeSemanticsTest` pins that against
  the platform accessibility tree. Media, settings and pairing are a later pass.
- iOS playback assists wait for a ready item with a numeric seek position.
  Native upscaler preparation and media cache scanning/deletion no longer run
  in interface updates. Clear Cache preserves clip/color metadata and retries
  failed deletion. Capture tabs retain matching labels when camera modes change
  before rendering. Playback proxies stream to disk without buffering the whole
  video on the main thread. Physical qualification is pending.
- Feed diagnostics ignore retired assist timestamps on compressed-layer feeds
  and no longer call a continuing active assist stall recovered. The build 111
  [Sentry audit](docs/audits/2026-09-19-testflight-111-sentry.md) retains unresolved
  crash and live-outage groups pending device reproduction.

- Pocket 3 FORMAT no longer offers 9:16 from the empty-capability fallback.
  Landscape 16:9 and square 1:1 remain; 9:16 stays body Lock Portrait unless
  the camera already reports it ([#345](https://github.com/erik-sutton95/OpenPocketCine/issues/345)).
- Empty `camcap_shutter` uses a documented video ladder, so Speed is not stuck
  at 1/60 and the Angle drum can SET ([#343](https://github.com/erik-sutton95/OpenPocketCine/issues/343)).
- Frame guides, grid and crosshair map to the recorded picture, not letterbox
  bars beside a 1:1 live frame ([#346](https://github.com/erik-sutton95/OpenPocketCine/issues/346)).
- iOS 17 no longer crashes at launch when Live View releases AirPods head
  tracking. The connection-status calls introduced in iOS 18 are now
  availability-gated; iOS 17 keeps motion updates without them.
- Android crash hardening from the Play Vitals rollup (#348). ML Kit face
  detection no longer recycles a frame while ML Kit is still reading it (the
  ~21 `convertToNv21Buffer` freed-bitmap aborts); a hung detect unsticks Face
  AF without recycling. Photo and clip gallery inserts choose the MediaStore
  directory from the MIME instead of a fixed `Movies/` path, catch insert
  failures, and tell the operator when share cannot start. A Bluetooth write
  that hits a dead binder drops the link instead of killing the process
  (`DeadObjectException`); other write errors drop that payload only, and
  pairing CCCD/arm writes use the same dead-binder path. Disconnect cancels
  suspended control round-trips instead of resuming them with an
  `IllegalStateException`. The Vulkan trio and the `DatalinkDriver.open`
  assertion were already fixed on `main`.
- Connection reliability audit on iOS and Android: finite handshakes and recovery
  episodes, canceled-work ownership, camera-network checks on app return, and
  fresh-picture proof before recovery clears. Gimbal input is gated during
  warmup/recovery; Retry and Operator menu remain available.
- Replacement UDP ports now negotiate a fresh camera session before enabling
  live view; repair requires a fresh picture within a bounded wait. Old control
  requests cannot carry over into the new session. Physical Pocket 4 Pro logs
  identified a camera continuing to send to the retired port.
- iOS head tracking keeps one motion request while permission is pending and
  offers an explicit retry when motion is silent. Scopes can move beneath the
  Head Lock button in both orientations.
- iOS drawable acquisition moves off the main thread and stale decoder/bake
  results cannot refresh a replacement session. Android Vulkan rendering now
  signals presentation explicitly and live frame waits are bounded. New local
  cadence diagnostics support Pocket 4 Pro motion-stutter investigation; physical
  qualification and issue #334 remain open. See the
  [audit](docs/audits/2026-09-12-connection-audit.md).

- Pocket 3 initial AVC decode, Nano large-frame assembly and private metadata
  handling, plus bounded iOS Multiview foreground recovery. Pocket 3 recovery
  can still take about a minute after an app switch.
- iOS false-color continuity during exposure updates and video/assist alignment
  during rotation and Fit/Fill. D-Log M scopes now use direct signal levels in
  both shells; estimated scene stops are not calibrated sensor limits.
- Pocket 3 normal-video FORMAT choices include 2.7K and documented aspect/rate
  combinations when the camera does not supply capabilities. Reported tables
  retain priority; physical format/reconnect verification remains pending.

- Android WAITING FOR LIVE VIEW took 5–10 s after the 720p cube-then-stretch
  present (S25 / Pocket 4 Pro). Compiling `feed.frag` before the decoder
  surface, then on the ImageReader thread, missed `0x09/0xa8`. The
  constructor now creates ImageReader immediately; copy+blit compile on
  `opc.vk.gpu`; LUT pipes after the first picture. A failed GPU submit
  re-signals the present fence (frozen well, live HUD).

- Android live LUT still blotched D-Log2 next to iOS (S25 / Pocket 4 Pro).
  The 3D cube ran after bilinear-sampling 720p log RGB at the panel;
  iOS cubes at `bakeSize` (720p) then stretches Rec.709. Vulkan and the
  GLES fallback now cube at 720p, then blit that Rec.709 bake.

- Android live LUT looked like a chroma blotch next to iOS (S25 / Pocket
  4 Pro, D-Log2). The cube was an 8-column 2D atlas, so bilinear filtering
  mixed neighbouring blue slices — iOS uses `CIColorCube` (3D). Vulkan now
  uploads a 3D LUT and converts 4:2:0 1:1 at 720p (panel-rate 420 is the
  Adreno mosaic).

- Android live kept pixelated patches until something moved in that part
  of the frame (S25 / Pocket 4 Pro). Vulkan acquired the ImageReader
  AHB from the decoder but never released it, so static HEVC skip-blocks
  stayed in the GPU cache. Present now acquire/releases around the 720p
  YCbCr copy.

- Android Operator Setup over live view remounted the monitor (immersive
  system bars used two composition slots) and released MediaCodec while
  UDP stayed live — black well, no watchdog PLI. One content slot, and
  `setOutputSurface` failure rebuilds the decoder.

- Android live still looked pixelated with LUT off (S25 / Pocket 4 Pro).
  Operator Setup Fast was on, so every frame took the grade path, but
  Catmull-Rom was hard-coded off and an intermediate well sometimes stayed
  720p then stretched. Present now samples 720p RGB at the swapchain
  (Catmull-Rom when Fast; cube in the same pass when LUT is on).

- Android AF-C after ML Kit was a tad eager vs iOS. Lock now needs an eye
  landmark (`FaceStructurePolicy`), min face 0.10, and no ML Kit tracking
  IDs — `FaceTrackHold` owns the miss window.

- Android AF-C face lock was timid next to iOS Vision. The platform
  `FaceDetector` only finds frontal eyes and we fed it a 320×180 tap.
  Face AF now runs ML Kit (FAST, landmarks) on a 640×360 identity raster.

- Android WAITING FOR LIVE VIEW hung a GOP after connect. LiveViewScreen
  only exists once handshake publishes LIVE, and swapchain create compiled
  the LUT fragment shader on the UI thread before MediaCodec had a
  surface, so the enable IDR was dropped. The ImageReader now latches
  before that compile.

- Android live LUT looked pixelated against LUT-off (S25 / Pocket 4 Pro).
  The cube ran at 720p, then that contrast-stretched grid was scaled up.
  Present now bilinear-samples 720p RGB at the panel and applies the cube
  per display pixel, same scaler as identity.

- Android live face bracket sat on the opposite side of the subject on
  Vulkan. Detector PixelCopied the swapchain (already X-flipped when
  TT180/MIRROR is on) and the overlay mirrored again. Face AF now samples
  unmanaged 720p RGB, like iOS Vision on the identity VT buffer.

- Android live PEAK did not paint on the Vulkan path (S25 / Pocket 4 Pro).
  GLES already ran the 3-pass blur-radius detector; Vulkan graded LUT /
  FALSE / ZEBRA only. Live peaking now matches GLES/iOS: 720p re-blur,
  mask, closed stroke + hairline over identity (or over LUT).

- Nano COLOR SET/GET labelled `camcap_color_mode` `00 3F 3D` by list order
  (`00` D-Log M / `3F` Normal 8-bit / `3D` Normal 10-bit). Hardware is `00`
  Normal 8-bit / `3F` Normal 10-bit / `3D` D-Log M — the same `00`/`3D` as
  Pocket 3 Rec.709 / D-Log M. iOS and Android translate at the wire
  boundary (`family == nano`); ColorMode / COLOR_* semantic ids are
  unchanged.

- Pocket 3 COLOR SET/GET used Pocket 4 / Nano bytes: `00` was sent as D-Log M
  (the body took Rec.709), `3F` Normal was rejected, and `cam_image_effect`
  `@2` `3D` showed as Normal 10-bit (#176). Pocket 3 wire is now `00` Normal /
  `3C` HDR (HLG) / `3D` D-Log M on iOS and Android.

- Android live picture no longer goes black after Operator Setup or clips on
  API 34+ phones (#248, S25 Ultra / Pocket 4 Pro). Settings / media covering
  the monitor already kept pktType `0x02` ingest (#177); the SurfaceView still
  followed visibility and destroyed the Vulkan swapchain, and a failed
  reattach fell back to GLES (unbinding MediaCodec) while UDP stayed live so
  the watchdog never PLI'd. The live surface now stays attached under the
  overlay, a failed attach retries instead of abandoning Vulkan, and
  return-from-gallery treats leftover GOP packets as not a live picture.

- Pocket 3 media library after a take (#258): `/v2` always uses storage 0
  (single microSD), even when the list handle looks internal, and the newest
  catalog page still lists if enter-playback ACKs E0. Both shells.

- Renaming the Pocket SoftAP no longer joins the cached old SSID while the
  paired row shows the new BLE name (#257). Cached password is kept; a live
  advertised name that differs from Keychain / Keystore wins. Scan rows
  update when the BLE local name changes. Both shells.

- LUT 50/50 split dropped live view and stayed on Reconnecting until
  force-quit (#218): split without a cube was treated as replace-grade
  (empty Metal over HEVC), and overlapping LUT bakes blocked MainActor on
  `nextDrawable`, which starved HEVC ingest. 50/50 is a LUT option only
  (same gate as Android); Metal presents latest-wins with one drawable in
  flight and does not block. Toggling 50/50 does not GOP-reset. iOS present
  path; Android already skipped GPU split without a cube.

- First pair could never join the Pocket SoftAP again after a camera Wi-Fi
  reset (#235, #216): Wi-Fi credentials were cached before the join and kept
  through every failed join, so a regenerated passphrase was never re-read
  (Keychain survives reinstall; the wizard has no Forget). Credentials now
  persist only after a successful join, and a failed join with cached
  credentials drops them so the next tap re-reads them over BLE. A 5.8 GHz
  SoftAP in a DFS region (UK) beacons only after a ~60 s channel availability
  check, which is why Mimo "takes forever" there; one hotspot apply gave up
  in ~20 s with Unable to join. Both shells now keep applying the join for
  90 s, and the copy says 2.4 GHz joins at once. The connect spine (`creds:`,
  `wifi:` with the hotspot error code, `session: connect failed`) now lands
  in the diagnostics journal; a `joiningWifi` report used to carry no line
  about why. Both shells.

- Pocket 3 first picture still black until FORMAT or COLOR changed (#221,
  #147): the 1080→boot-4K poke waited 2 s then SETs a guessed 4K 30 if
  `cam_video_param_v2` had not landed, marked the poke done, and never
  retried. Wait for the legal FORMAT table (or 8 s), pick a pair from
  `camcap_video_format`, and only then mark the one-shot used. `feed:
  first-picture` lands in `control-live.log`. Both shells.

- Live feed that stalled and never came back (#218, #219, #216 family): the
  mid-session stall ladder now ends in a new datalink handshake on the same
  SoftAP (enable ×2 on encoder pause → one UDP rebuild → rejoin, last frame
  held) instead of session-preserving UDP rebuilds every 60 s under a
  Reconnecting chip. A rejoin that misses its handshake starts bounded session
  recovery (warm rehandshake, BLE reconnect, then the operator) instead of
  leaving a live phase with no datalink until force-quit. Any tracked camera
  SET (record, FORMAT, COLOR, WB, tracking box) now holds stall repair 4 s the
  same way AF-C / zoom / gimbal already did, so a long-press track or a chip
  tap cannot GOP-cut or rebind a live picture. Both shells.

- Highlight zebra (#136): the stripe now reads the frame's max channel,
  the same byte WAVE draws at 100, instead of Rec.709 luma. A blue-led hot
  sky whose luma sat under its hot channel never painted at 100. Factory
  Highlight is now **99 IRE** ("approaching clip"): 100 is the live-tap
  ceiling byte itself (D-Log2 247) and the ceiling ratchets to the frame
  max, so a typical 243–247 D-Log2 shelf missed it. Saved thresholds are
  untouched. Both shells; GLES, Vulkan, Core Image and the Android CPU look.
- iOS session recovery keeps the held frame across every reconnect
  attempt after a camera power cycle (#193). `run()` reset the decoder
  (`flushAndRemoveImage`) on each attempt, so the Reconnecting card sat
  over a black well; Android already skipped that reset while holding
  the monitor. Recovery outcomes (`session: drop` / `recovery attempt
  failed phase=…` / `stalled` / `recovered` / `exhausted`) now also land
  in `Documents/control-live.log` so a TestFlight log names the stuck
  stage.
- Live VideoToolbox (LUT / WAVE / PEAK / Face AF on) now asks
  `VTDecompressionSessionCanAcceptFormatDescription` when the camera sends new
  same-raster VPS/SPS (zoom, FORMAT, D-Log2 → D-Log hop) and rebuilds the
  session only on refusal, keeping the last picture. A kept session that
  refused the new sets failed every frame silently: frozen well, live HUD
  (#148, #194). Async VT decode errors are now counted, and the observe line's
  `decoderWedged` means an error after the last presented frame rather than
  any error this session.
- Android live picture no longer goes black after opening clips or
  Operator Setup (#177). Settings / media covering the monitor must not
  drop pktType `0x02` — Pocket has no periodic GOP, and the watchdog
  will not PLI while UDP video is still arriving. Return-from-gallery
  now uses the captured live-start (`0x02/0x68` then `0x09/0xa8` + IDR
  hold) instead of a raw enable write.
- Android live handshake miss is no longer an uncaught `IllegalStateException`
  (`error("camera never answered the datalink handshake")`, Play Vitals on
  Android 16 / #189). `DatalinkDriver.open` throws `DatalinkError.NoHandshake`
  like iOS `DatalinkError.noHandshake`. SoftAP still up → retry; path gone →
  pairing kick from connect, or a logged recovery miss that keeps the last
  frame. Production handshake / first-picture / enable-once gates go through
  JNI `cameraSoftAPDecision` (`CameraSoftAP`) so Kotlin is not a second ladder
  (#114). SoftAP `onLost` still holds `isProcessBound` through the 8 s
  reassociation grace (the Network object is dead; the process bind is not).
  Handshake `open()` timeout covers four UDP binds instead of racing 30 s.
- Android live Vulkan no longer aborts when leaving the monitor, rotating,
  or opening clips: `surfaceDestroyed` now drops the swapchain before the
  window mutex is destroyed, in-flight `nativeSubmit` drains before
  `nativeDestroy`, and a present after detach is a skip rather than a
  process abort (`vkQueuePresentKHR` destroyed mutex, `vkCreateImage`
  during submit, `DestroySwapchainKHR` on release).
- Auto ISO Rec.709 range labels start at 50 on Pocket 3 / Pocket 4 and 100
  on Pocket 4 Pro. The ceiling SET is unchanged — picking 100–400 on a
  Pocket 3 was already 50–400 on the camera (#180).
- Android clip playback no longer copies the LRF/XRF sidecar into RAM.
  A missing Content-Length used to grow `ByteArrayOutputStream` until
  `OutOfMemoryError` (Play Vitals, #188). Proxies stream to disk like
  originals; RAM GETs (thumbs) cap at 8 MiB.
- View Assist long-press options lift above the keyboard when a number
  field is focused (Zebra Highlight / Midtone). The number pad has a
  Done accessory; tap outside still dismisses the popup. Live and
  playback, iOS and Android (#135).
- Android handshake miss is no longer an uncaught `IllegalStateException`
  (`error()` in `DatalinkDriver.open`). SoftAP `onLost` still counts as
  path-ready during reassociation grace, so the miss rebinds UDP instead
  of crashing. After the path is gone, the session retries or returns to
  pairing (#189). Android 16 Vitals on S24-class devices.

- Head tracking closes on a dead-reckoned gimbal model with target-rate
  feed-forward instead of live `0x04/0x05`. Live attitude is ~0.25 s
  stale at ~10 Hz, and a proportional loop closed on it limit-cycled —
  the 17:10 take shows the gimbal blowing ~9° past a parked head and
  bobbing back. Full linear stick measures ~40°/s (Fast); stale
  telemetry only bleeds drift out of the model, is adopted once
  provably stationary, and is ignored while dead (`@20` froze mid-nod,
  replacing the frozen-tilt rest hack; yaw froze 8 s in the 18:29 take).
  The debug HUD gains a `pred` row — the model pose — for retuning
  `stickRateDegPerSec` on device.

- Head-track look is the SET-relative nose azimuth/elevation again:
  Euler Δatt yaw wobbles when nodding at a yawed heading, dragging pan
  diagonally through a vertical nod (18:29 take). The `panIsolateDeg`
  nod guard existed to mask that wobble and instead froze real pan
  error (a 15° stuck offset while nodding near SET) — removed.

- Head-track model rate corrected to the measured wire ceiling: a rvi0
  capture of Mimo's own joystick at Fast shows ~67°/s on both axes
  (the first 40°/s estimate read decaying throw as full throw), so
  full-stick catch-up now actually delivers 67°/s. ±550 is the wire's
  valid range, not a UI limit — a 1.6x over-travel build made the
  gimbal slow and jerky because the camera drops out-of-range stick
  frames instead of clamping. The handle joystick's ~82°/s is an
  internal channel `0x04/0x01` cannot reach.

- Head-track arrival streams center for ~1 s before lifting the stick.
  Arriving fast and lifting immediately made every gesture pause a
  grab/release cycle; rest→throw in the same second paused HEVC at
  18:29:47 (4 recovers and 2 UDP rebuilds to get the picture back).
  A real stop still lifts, so sustained center never streams.

- Head tracking look is AirPods Euler yaw/pitch from Calibrate Head
  Lock, not a quaternion nose. Stick throw is live gimbal error onto
  that look until they match. Rest lifts the stick.

- Head-track gimbal pitch ring reads `0x04/0x05` i16 `@20` (negated). A
  Mimo tilt take showed stick-down making `@20` positive; `@2` stayed 0
  and `@6` stayed ~13°.

- ACK groups 1–2 treat seq `0` as a real cursor: 34-byte `0x01` no longer
  rewinds group 1 after `0x03` has been seen (that muted SET/Flip while
  HEVC stayed live). Android UDP rebuild re-arms `0x02` ingest so keepalive
  / SoftAP reassociate cannot drop every video packet as leftover GOP.
  Tracked SETs no longer burn seq on a skipped write; Android seq+send
  serializes off Main. Same-raster BLA/IDR no longer tears MediaCodec.
  Watchdog retries a silent 9004 after the 60 s rebuild backoff even if
  BLE keepalive is young. Mid-session IDR hold releases once UDP is alive
  and a picture is on the layer. Gallery resume never `0x09/0xa8` while
  still in playback.

- Window ACK group 0 is latest `0x02` seq: 34-byte `0x01` no longer rewinds
  it after video has been seen, and seq `0` is not treated as missing.
  Live-view enable is untracked so `0xa8` still leaves on UDP `.waiting`.
  Rebuild ingest is generation-gated; leftover GOP from the old socket
  cannot mix into the new assembler. Stick rest can still emit while
  `liveAccepting` is down.

- SET mailbox matches ACK seq before a 0x8E GET waiter, so FOV/ISO-limit
  SET replies are not stolen (that waitLate then rebuilt UDP). Track-poll
  `0xA5` and skipped UDP writes are not uplink death. Photo/Record
  `waitLate` still clears `controlBusy`.

- Foreground recover no longer tears a live GOP: young HEVC or status on
  9004 skips UDP rebuild, and the post-enable escalate wait is the 8 s
  IDR grace (2 s discarded the new bind). Handshake keeps the socket when
  inbound 0x02/0x01 beat the 0x00 ACK. First-picture does not PLI a
  picture that already presented. Session recovery starts only on BLE /
  SoftAP loss.

- Pocket live GOP is often HEVC BLA_W_LP (NAL 16), not only IDR_N_LP (20).
  iOS IDR hold now releases on IRAP 16–21 so a live BLA picture is not
  frozen while UDP stays young. Duplicate UDP fragments no longer mark
  the whole AU corrupt.

- One live-repair Task at a time: do not cancel an in-flight UDP rebuild
  (the cancelled body still force-enabled after `await`). Mid-session
  `still holding for IDR` extra `0x09/0xa8` is gone — `FeedWatchdog.tick`
  owns encoder-pause. Analog/head-track treat `lastVideo=none` after a
  live GOP as stale and lift on every recover. UDP rebuild nils status
  clocks so the old 5-tuple cannot look like encoder-pause. Android SET
  timeout rebuild matches iOS (`statusFresh`), and stick notify rides the
  ACK thread instead of a Main 25 Hz job.

- Android UDP rebuild lowers the 0x02 ingest gate and re-arms after
  enable (leftover TRAIL P mixed into the new GOP). SoftAP reassociate
  rebuilds the 5-tuple without a force `0x09/0xa8` if HEVC already
  existed. DUML SET/stick seq+write take `sendLock`.

- A held gimbal stick no longer blocks recover forever (throw stamp was
  refreshing every 40 ms). Grace caps at stall+3 s of dead HEVC. Analog
  and head-track lift when video is stale. Center encode is rest, not a
  25 Hz center stream. Android stick tap-slop matches iOS (0.18).

- Encoder-pause recover: two enables, then one UDP rebuild; do not
  GOP-cut every 5 s for a minute when BLE notify is stale. Rebuild
  backoff is 60 s even if `lastBle` is old.

- Live UDP writes (SET, ACK, stick, Flip GET) serialize on the datalink
  queue so a MainActor SET cannot starve the 40 Hz window ACK. SET ACK
  timeout no longer tears UDP while DUML status is young (encoder pause
  looked like a dead uplink). Keepalive rebuild no longer GOP-cuts with
  `0x09/0xa8` when video had already existed. After UDP rebuild, re-arm
  pktType `0x02` ingest if live view was already accepting. Android JNI
  watchdog now parses gimbal-throw grace (`secondsSinceGimbalThrow`) so
  a stick throw does not GOP-cut the feed.

- Head tracking lifts the gimbal stick when catch-up rests (Mimo: `0x04/0x01`
  only while thrown). Streaming center at 25 Hz after a 1:1 close paused
  HEVC at 15–30 s; two enables then a UDP rebuild plus keepalive flaps
  looked like a dropped connection while status stayed live. Encoder-pause
  with young DUML status no longer rebuilds UDP; keepalive does not flap
  the 5-tuple. A leftover `y=-0.01` after close encodes as center
  (`axisLinear` snap) — treat it as rest, debounce the lift 0.3 s so
  grab/release chatter does not cut GOP, and stop commanding tilt if live
  pitch `@6` never leaves SET. After a 1:1 close, live-yaw wiggle must
  not re-grab the stick. Two failed encoder-pause enables now rebuild
  UDP once (22:16 brought the picture back); keepalive still will not
  flap while status is live. Look-at throw is full Mimo stick (±550)
  with `0x04/0x50` Fast + Follow (tilt unlocked) at Calibrate Head Lock
  — half-stick plus a 0.8 s pitch-stuck park was the crawl / limited nod.
  Catch-up is full stick until close (not error/10°, which was a 10× crawl).

- Head tracking yaw and pitch follow the head (AirPods `+rotationRate.y`
  is look-left; `+pitch` is nod down — both inverted onto stick right/up).
  Catch-up throw is capped at half stick so a 90° look does not hold full
  `0x04/0x01` and pause HEVC. Rest the stick when video goes silent; if two
  encoder-pause enables leave the picture dead, rebuild UDP after 15 s
  (status staying young used to sit in cooldown forever).

- AirPods head tracking pan integrates head-turn gyro from Calibrate Head
  Lock (attitude yaw and nose-vector lookRight both topped out ~5–10° on
  a 90° turn). Nod is inverted attitude pitch onto stick tilt-up.

- AirPods head tracking no longer lifts the gimbal stick every time the
  head is still. Rest is center while calibrated. Lift/grab chatter was
  pausing HEVC (status stayed live, watchdog `encoderPaused`, then
  `0x09/0xa8` RECOV about a second after Calibrate Head Lock).

- AirPods head tracking takes look from the SET-relative nose vector
  (quaternion). A vertical nod no longer zigzags pan from Euler yaw
  coupling. Looking past a mechanical stop still rests the stick.

- AirPods head tracking projects unbounded look onto the Pocket
  controllable pan/tilt box (−235°…+58° pan, −120°…+70° tilt). Looking
  past a mechanical stop rests the stick; looking back is 1:1 from SET
  again — it does not keep throwing and walk the center.

- Live gimbal stick (on-screen, gamepad, and iOS AirPods look-at) no longer
  writes `0x04/0x01` from the main thread. Stick notify rides the 40 Hz UDP
  ACK queue at 25 Hz; AirPods IMU stays off main and applies at that rate.
  MainActor stick + 100 Hz headphone motion was starving window ACK so the
  picture dropped and did not recover.

- Zoom in/out no longer drops the live picture while HUD and gimbal stay up.
  Same-raster VPS/SPS (zoom / FORMAT) does not tear the decoder or IDR-hold
  without `0x09/0xa8`, and the watchdog holds 4 s after a zoom SET the way
  it already does for AF-C.

- First picture no longer sits on WAITING FOR LIVE VIEW when persisted LUT
  or WAVE starts VT: if the identity layer already presented, that VT still
  gets a PLI. In-flight VPS/IDR access units are not dropped while MainActor
  is busy with Flip/GET.

- First picture ingest pktType `0x02` on UDP handshake ack, not on
  `0x09/0xa8`. Mimo is on-screen ~17 ms after SoftAP DHCP; enable at +3 s
  is a later PLI. Waiting for live view no longer sits through an 8 s IDR
  grace on an already-rolling feed.

- White balance Auto keeps tint (`0x02/0x2C` `00 00 00 <tint>`), matching Mimo.
  Auto no longer zeros tint, and a missed ACK no longer reverts the WB HUD.
  Kelvin/tint drums are latest-wins (one SET in flight, 100 ms coalesce) so a
  scrub cannot flood unacked writes. Tint while Auto stays Auto.

- FORMAT and zoom chips follow the connected body. FORMAT tabs/drum come from
  `camcap_video_format` (Pocket 4 Pro Video is 4K/1080 24–60; SlowMo 100/120/240
  is not a labeled Video SET). Zoom chips: Pocket 4 Pro 1×/3×/6×/12×; Pocket 4
  1×/2×/4× (no second tele); Pocket 3 1×/2×/4× but 4K Video max 2×; Nano 1×.
  SlowMo / TimeLapse / SuperNight lock digital zoom (Pro keeps 1×/3× optical).

- COLOR drum follows the connected body. D-Log2 (`0x41`) is Pocket 4 Pro only.
  Pocket 4 is Normal / HDR / D-Log; Pocket 3 is Normal / HDR (HLG) / D-Log M
  (`0x00` — `0x17` D-Log showed "colour 4" and crashed the stream). Nano stays
  the captured 8-bit / 10-bit / D-Log M wheel. (#160)

- Pocket 3 first picture: 4K 25/30 boot with HUD and gimbal live stayed
  black until the operator switched FORMAT to 1080 and back to 4K. Same-tab
  FORMAT is a no-op, so that `0x02/0x18` round-trip never left the wire.
  After one failed enable, first-picture recovery now SETs the other labeled
  resolution, restores the boot 4K, then sends one `0x09/0xa8`. Pocket 4 /
  4 Pro stay on the enable / UDP ladder. (#147)

- Zoom while recording in D-Log2: the chip now grays (same 0.4 as interface
  lock) but stays hittable. Chip tap and pinch toast
  `Can't change color while recording — D-Log2 can't zoom` and do not send
  zoom or a color hop — the body will not change color while rolling. Color
  drum while recording uses the same lock. D-Log / Rec.709 / HLG still zoom
  while rolling. Idle D-Log2 still hops to D-Log off 1×. The control toast
  parks under the mounted top bar in DISP 1 and on the feed edge in DISP 2
  (follows the operator's DISP map if that bar is shown or hidden).
- Live WAVE / PARADE / HISTO / VECTOR tracked the picture at 15 Hz (10 Hz
  with three or more), so traces held about two SoftAP frames. Nominal tap
  is 25 Hz with 1–2 scopes; dense 3+ stays 10 Hz; thermal still ×3 / ×5.
  Downsample is 200-wide (213×120 on 720p). Android Vulkan walks the tap
  off the image thread so 25 Hz cannot stall the well.
- Gimbal stick pan matches the **live** picture. Invert pan on every
  rotate-180 (`FE 09`), latched when the 180 arrives (Mimo). Joystick yaw
  to 180 does not invert. Extra-mirror live HEVC when TT180 and Control
  Center Selfie Flip is off (`0x8E` pid `0x0038` `00`); Flip on skips
  extra-mirror so the monitor stays readable like Mimo. Invert latches at
  the end of the 180, not at the 90° midpoint. XOR the MIRROR chip.
  Reconnect at 180 seeds TT180 from attitude (a 0° stub does not lock
  front) and inverts without another triple-tap. Pid `0x38` GET is
  untracked on the live UDP ACK pump (~1 Hz) and does not complete
  audio / glamour `0x8E` waiters (a session Task plus a `.ready`-only
  write used to freeze Flip after a few seconds while video kept
  moving). Keepalive BLE Flip GET when UDP replies go stale (≥2 s).
  Window ACK group 1 echoes the latest pktType-`0x03`
  transport seq (Mimo). That window is every command reply (Flip
  GET, other `0x8E`, record/stop, zoom ACK), not Flip alone;
  repeating handshake `baseSeq` there filled it while HEVC and
  `0x01` HUD kept moving, so SET/GET went stale and a session-
  preserving UDP rebuild could not restore controls. Extra-mirror
  holds the last picture for three frames (~120 ms) before
  X-flipping so the current orientation is not mirrored in place.
- Disconnected library Auto LUT keeps the clip's D-Log / D-Log2 cube. Opening
  the LUT sheet no longer restamps Auto from a missing live SET (that showed
  “No matching look for this color / camera” on a log clip). Color is
  re-read when Full Resolution Caching finishes the original.
- iPad hides the system time / battery bar. The HUD status chips stay.
- Gimbal stick and zoom chip are one **gimbal cluster** in every orientation:
  zoom stacks above the stick in the trailing-bottom of the 16:9 well, not
  glued to the record button. On iPad landscape the cluster sits on the
  right edge above record (it used to slide left, and before that drop
  off-screen). Follow / speed / A·B·C will sit leading of the stick in
  that same cluster.
- Playback Share is the same chrome as the other transport actions while the
  original is still on camera (the sheet caches first). The portrait share
  card hugs its options instead of filling to the status bar.
- Next/prev clip with LUT still on rebakes the look without cycling the chip.
  The playback Metal host stays put. The first pull often ran before the new
  item had a pixel buffer, then display-link ticks would not resubmit, so the
  cube stayed armed in chrome until the chip was toggled. Force-pull until
  this item presents.
- Android playback drops Kyant. The transport plate is 82% DJI black so type
  reads; the top row is back + filename + star with no bar. Chrome lives in
  the same overlay as the video gestures so transport buttons receive taps.
  Clip playback prefers the LRF/XRF proxy even when the 4K original is already
  cached. LUT / FALSE / PEAK / ZEBRA update the GLES plan in place — they do
  not swap ExoPlayer's output surface.
- Android playback chrome and View Assist now sample the clip. Kyant cannot
  see a TextureView, so WAVE / HISTO tap a 480 px `TextureView.getBitmap`
  copy. LUT is not that overlay.
- Android share sheet is DJI black at 94% (not Kyant frost) with a denser
  scrim so type reads over a clip. It is a Dialog at the top of the screen so
  clip-nav popups cannot draw over it. Playback chrome is its own Popup so
  tap-to-play does not steal transport buttons.
- Android playback View Assist uses the Lucide monitor glyph. Assist overlays
  sit in a Popup above the TextureView so grid / guides / scopes actually
  paint.
- Opening an Android clip no longer native-crashes. Playback glass recorded
  the box that also owned `liveChromeGlass`, so Kyant recursed in HWUI
  `prepareTree`. The recorded well is now a sibling of the chrome.
- Live HEVC is held while Media / Settings cover the monitor. Portrait media
  header stacks the item count under the title. The library overlay is
  z-indexed above live chrome so the record button cannot be tapped through
  it.
- Android live FPS chip now counts presented Vulkan frames over wall time.
  It used to sample `lastPresentedAt` every 40 ms, so the readout could not
  exceed ~25 fps. Datalink no longer `Log.i`s every HEVC fragment. ImageReader
  AHB Vulkan imports are cached instead of `vkCreateImage` every frame.
- Android live identity path (assists off) blits the hardware HEVC AHB
  straight to the swapchain. Tools-off no longer runs two YCbCr copies, a
  1280×720 histogram, a grade pass, and a CPU readback every frame — that
  was ~25 fps on S25. Decoder prefers `c2.qti` / Exynos over `c2.android`.
- Live view no longer paces decode at 30 fps. Android MediaCodec stamps
  wall-clock PTS with low-latency / realtime hints (was `KEY_FRAME_RATE` 30
  and +33.3 ms), and iOS sample timing uses a 60 kHz clock plus
  `DisplayImmediately`, so a 4K 50p body can present 50 Hz 720p HEVC like Mimo.
- Clip export downloads and shares the original camera file (4K HEVC), not the
  720p LRF/XRF playback proxy. iOS LUT bake uses HEVC-highest at the source
  raster instead of `AVAssetExportPresetHighestQuality` (720p/1080p cap).
- Android portrait Fill center-crops the 16:9 live picture into the fill well
  (iOS `fillCrop` / `feed.height * 16/9`) instead of stretching it vertically.
- Android Pocket screen flip (vertical live raster) matches iOS: new VPS/SPS
  rebuilds MediaCodec, `EncoderPresentPath.isVertical` pillarboxes 9:16 in the
  cinema well, and a second `0x09/0xa8` is skipped when the AU already carries
  the IDR.
- Android live scopes overlay the full canvas (iOS `LiveScopeOverlays`) so they
  can sit outside the feed well; drag uses root-space translation so portrait
  layout changes do not leave the panel behind the finger.

- Android first picture no longer sends gallery `0x02/0x0c` before every
  `0x09/0xa8` (that left handshake+telemetry up and `videoPkts=0`). First-picture
  recover also keeps running after a SoftAP flap: scene-inactive during
  `holdsMonitor` no longer latches a forever skip, stray playback still enables
  this tick, and UDP rebuild waits before the next enable.
- First connect no longer sits on Waiting for live-view when HEVC freezes
  after a P-frame burst while status is still alive.
- Stick pan while a subject is tracked matches the free gimbal (left is left).
- A live-view enable that produces no video packets rebuilds UDP after 2 s
  instead of holding an 8 s IDR window (the 15 s black well after leaving a
  clip).
- LUT 50/50 stays pinned when the catalog scrolls, so landscape no longer hides
  it.
- AUDIO Channel, Wind, Dir, and Vocal stay on the value you pick instead of
  bouncing back to the previous DSP snapshot.

### Changed

- **Power and heat pass** (iOS measured on device, Android build-verified):
  the floating-chrome glass backdrop blurs with Metal Performance Shaders and
  draws as layers instead of per-panel CPU canvases; REC and scan pulses no longer
  hold ProMotion at 120 Hz (the REC tally pulses in Core Animation); observed
  state no longer re-renders SwiftUI on every frame or status packet; Face AF idles at
  10 Hz without a face; journal redaction, DUML scanning and NAL classification
  copy and scan less; paused playback stops redrawing on both platforms;
  Android scopes, GLES programs, status publication and 4K playback grading
  follow their budgets. Picture cadence and quality are unchanged. Method and
  device A/B results: `docs/audits/2026-09-23-automated-perf-pass.md`.
- FORMAT lists every `camcap_video_format` pair the body advertises, not only
  1080p / 4K 16:9. Catalog labels cover Nano 2.7K/4:3, Pocket 3 1:1/9:16/2.7K,
  Pocket 4 / 4 Pro 9:16 3K, Action 6 4K 1:1, and SlowMo 100/120/240. Unknown
  res/fps bytes still appear (hex tab) instead of being dropped. When the
  table has more than one aspect, FORMAT shows aspect chips then size tabs.
  Empty camcap still falls back to 1080 / 4K 16:9. Aspect is the resolution
  byte (`docs/osmo-recording-formats.md`). The sheet and chip stay on the
  tapped pair until `cam_video_param_v2` reports it — other HUD pushes no
  longer bounce the picker back to the previous size/aspect.

- Public copy names optional clip delivery **Frame.io upload** (Platform API v4).

- Idle D-Log2 zoom hops to D-Log (`0x02/0x42`) on the first step off 1×
  and holds every zoom `0xB8` until `cam_image_effect` is D-Log. The chip
  stays at live 1× until that hop lands (R2/L2, pinch, and the cycle
  chip). An optimistic color pin no longer lets the multiplier move
  while the body is still D-Log2. iOS and Android.

- Landing-page camera matrix: Pocket 4P and Pocket 4 working, Pocket 3 and
  Nano partial, Action 5 and 6 untested. Press cards for CineD and Gadget
  Pilipinas use each article's thumbnail. Operator quotes from Reddit and
  The Verge. Footer coffee link to buymeacoffee.com/eriksutton.

- Agent instructions are a thin [`AGENTS.md`](AGENTS.md) index. Operator-visible
  contract lives in [`docs/PARITY.md`](docs/PARITY.md); live UDP and decoder
  facts in [`docs/live-session.md`](docs/live-session.md); glossary in
  [`CONTEXT.md`](CONTEXT.md). [`ANDROID.md`](ANDROID.md) is build/JNI/I/O only.
  Live-path SLOs: [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md). Operator UX /
  FTUE: [`docs/UX.md`](docs/UX.md). Agent task graphs:
  [`docs/WORKFLOW.md`](docs/WORKFLOW.md). Runtime trust boundaries:
  [`SECURITY.md`](SECURITY.md). Git and version trains:
  [`docs/RELEASE.md`](docs/RELEASE.md).
- Public handbook at [openpocketcine.app/docs](https://openpocketcine.app/docs/)
  covers protocol, iOS and Android apps, and setup — not protocol only. Same-PR
  update rule: `handbook/src/content/docs/contribute/documentation.md`.

- Android live scopes match iOS `ScopeMiniChrome` / `WaveformMovablePanel`:
  DJI-black 72% plates (`LiveDesign.scopePlate`). WAVE / PARADE / VECTOR /
  HISTO paint fill and traces in one Compose Canvas (iOS `plusLighter` on
  `compositingGroup`) — no plot hole, no second 0.72 plate over the
  traces, no Vulkan overlay. WAVE / PARADE / VECTOR bake the 0.72 plate
  and additive traces into one full-panel bitmap (nearest-neighbor blit)
  so gutters match the plot and ticks are not bilinear-boxed. WAVE /
  PARADE / VECTOR traces blit into the live plot rect (iOS
  `WaveformAxis.plotRect` gutters stay 26/6 dp) so L-scale cannot push
  IRE 100 off the guide. The baked image is plot-sized and transparent
  aside from ticks (Plus onto one plate) so the plot is not a second
  0.72 square. Scope
  chrome matches iOS `ScopeMiniChrome` (shadow outside, one clip, overlay
  hairline) so `shadow`+clip+Offscreen+border no longer stacks a thick
  inner edge. WAVE /
  PARADE accumulate off the UI thread at 250×153; VECTOR at 190×190.
  Compose only blits. The 1280×720→213×120 tap blit runs on the 10–15 Hz
  sample tick, not every HEVC frame. Last touched or moved panel stacks
  on top. Scopes sit above the feed and the focus / tracking box, under
  the top deck, View Assist bar, and camera-value strip. Hold 0.3 s then
  drag. Hold timeout is Compose `AwaitPointerEventScope.withTimeoutOrNull`
  (kotlinx `withTimeout` cancelled the pointerInput so move/scale never
  started). Drag uses `positionChange` so a moving offset does not jitter.
  L-corner hit well is 90 dp with 40 dp outside the clip. HISTO is Compose
  Canvas like iOS `HistogramScopePlot`. The pinch well stays under the
  panels.
- Android WAVE / PARADE traces use iOS additive `plusLighter` blending (not
  src-alpha), luma hot ticks, HISTO a shared RGBL peak plus luma stroke, and
  the WAVE IRE plot gutter so 0 / 100 sit on the same edges as iOS.
- Android AF-C face box size eases with a 0.70 s time constant so detector
  jitter does not resize the bracket every tick. Pinch hops D-Log2 → D-Log on
  any step off 1× before `0xB8` (iOS `dropDLog2ForZoom`), not only on the
  first magnification=1 begin event.
- Android AF-C face brackets drop after 0.22 s without a hit (iOS
  `FaceTrackHold.missTimeout`) instead of hanging on empty glass. Live pinch
  uses `ScaleGestureDetector` on a full-canvas well over the Vulkan SurfaceView
  (iOS `MagnifyGesture`), cumulative 1…12×, 20 Hz slider.
- Android ActiveTrack cancel (x) sits on the tracking box's top-right corner
  (iOS `LiveTrackingChrome.cancelRect`), not offset in mixed dp/px.
- Android live pinch-zoom uses an iOS-style hit well over the Vulkan
  SurfaceView and pipelines `0xB8` sliders at 20 Hz. Face AF runs on the live
  picture (AF-C after first frame) so brackets appear and a tap starts
  ActiveTrack, matching iOS Vision face tracking.
- Android live camera SETs match iOS `fireCamera`: latest-wins mailbox, 300 ms
  retransmit, 2 s settle, no `"Color timed out"` (or any SET timeout) toast, no
  HUD revert on a missed ACK. Color `0x02/0x42` hops Native ISO immediately
  (D-Log 400 ↔ D-Log2 1600) instead of waiting on the color ACK. GET / audio /
  tap-focus round-trips match iOS `requestCamera` (`announce: false`).
- Android landscape FORMAT and COLOR hang 8 dp under the top-deck chips at 340 dp
  (iOS `LiveTopPickerHost`) instead of filling down to the assist bar. Color SET
  is optimistic with a 2 s pin; D-Log2 still drops to D-Log on the zoom cycle.
- Android live zoom matches iOS `CamFov`: chip 1×/3×/6×/12×, pinch slider per
  lens tick, hybrid readout (12287 is 1×), D-Log2 hop off 1×.
- Android feed tracking matches iOS ActiveTrack: hold-drag search box, tap a
  face bracket to lock, `0xA6` SET / `0xA5` poll / `0x89` subject push, green
  cancel, focus reset.

- Android SHUTTER sheet speed / angle / EV / Face Priority logic matches iOS:
  the wheel is the camera `camcap_shutter` list, the angle ladder is calculated
  5.6°–360° and mapped to a legal 1/N at live fps, Auto expo turns the tile
  into EV third-stops (−3.0…+3.0), Face Priority greys the drum and restores
  EV when turned off, and the sheet reseats on cap-list / fps / expo mode —
  not every live 1/N tick. Shutter SET stays `u16 denom | 0x8000`.
- Android first-picture no longer holds a UDP rebuild for 8 s just because
  status/0x03 is fresh. That left WAITING FOR LIVE VIEW with `videoPkts=0`
  (the same healthy-telemetry / dead-HEVC bind iOS already rebuilds).
- Android live picker / assist / capture popups use the same `liveChromeGlass`
  ND plate as the HUD (not an opaque black slab), the circular glass close,
  centered LUT caption, and the LUT 50/50 circle at 16 dp. Every View Assist
  options sheet uses the LUT chrome: 27 dp close, 12 dp pad / 8 dp gap, and a
  well from a 12 dp top margin down to the assist bar (short menus hug; LUT
  still fills so the drum can grow, 0.12 / 0.88 fade, 50/50 pinned). Assist
  option rows stack in a column (PEAK / FALSE / ZEBRA no longer paint on top
  of each other). Capture ISO / shutter / WB / format / color drums use the
  same 27 dp close, pad, fade, and fill-the-well drum so neighbours peek.
  Drum faces 27/20 pt, and 50/50 is ~20% smaller than the iOS 34 / 30 / 14
  tokens so the compact S25 card matches the baseline photo.
  Picker / assist cards keep HUD glass plus a 0.20 black ND so the catalog is
  a tad less see-through than the bars, and sample the scene backdrop so
  liquid glass blurs chrome under the sheet (not only the live well).
- In-app Disconnect on iOS now matches Android teardown: `DatalinkDriver.close()`
  is terminal (callbacks dropped, UDP generation bumped), VideoToolbox is
  invalidated and the display layer flushed, and a cancelled `open()` cannot
  publish LIVE after the operator already left. Process death used to be the
  only reliable reconnect; leftover UDP receive was why Waiting for live view
  stuck until the app was killed.
- Android live view paints LUT, peaking, false colour, and zebra on the
  HEVC picture through GLES (`GL_TEXTURE_EXTERNAL_OES` to `FeedEffectsGlProgram`),
  including 50/50 log-vs-LUT when that comparison is armed.
- Android live stall recovery uses a **stateful** Swift `FeedWatchdog`
  handle over JNI instead of a fresh idle tick every second.
- Android SoftAP `onLost` no longer unbinds the process (or reports the
  path ready) until reassociation grace ends, so UDP rebuild cannot leak
  onto home Wi-Fi. Failed datagram sends now flag `needsRebuild`. ISO
  Auto / EV / AF-S chips match iOS; live assist state is shared with
  Operator Setup.
- Privacy and Terms on iOS and Android open the live website pages
  (`openpocketcine.app/privacy/`, `/terms/`) instead of in-app stubs.
  Licenses and NOTICE stay in-app.
- Android Operator Setup and media library use solid panel frost instead of
  Kyant liquid glass. Liquid glass stays on the live HUD, where it can
  sample the feed.
- Android on-feed gimbal stick follows the same compact chrome scale as the
  record rail (0.935 on S25-class 360 dp) instead of staying 88 dp.
- Android view-assist chips match iOS `AssistToolChip` when on: accent-dim
  fill plus a 1 pt accent stroke.
- Android landscape view-assist bar grows into the leftover beside the
  camera-settings pill so the tools sit a 12 dp gutter from ISO rather than
  leaving an empty gap.
- Android live battery pills match iOS `LiveBatteryRow`: 26×15 outline, bolt
  glyph, and the percent scales/clips inside the cell instead of spilling
  past the stroke.
- Android no longer treats a SoftAP `onLost` a few seconds after join as a
  full disconnect. Like OpenZCine, it waits for the Network object to
  reassociate, rebinds UDP, and only drops the session if the camera AP is
  still gone after 8 s.
- Android datalink follows the handbook / iOS 9004 5-tuple: unbound UDP
  pinned to the SoftAP Network then `connect` to `192.168.2.1:9004`, and a
  40 Hz pktType-`0x04` window ACK that echoes the latest video transport
  seq (that is what keeps the camera's HEVC send window open). Handshake
  then register/subscribe/`0x09/0xa8` in one turn. SoftAP `onLost` waits
  for reassociation. Pre-join Wi-Fi scan waits at most 3 s then requests.
- Android live capture strip (ISO / shutter / mode / WB / focus / audio)
  uses a wider gap between cells.
- Android live HUD glass matches iOS `liveChromeGlass`: black ND tint over a
  DJI-black plate so the feed cannot bleach the pills. Titan gray as a glass
  tint desaturated refraction instead of darkening it.
- Android live-view enable and UDP ACK/keepalive no longer run on the
  main thread (StrictMode was dropping `0x09/0xa8`, so the camera never
  sent HEVC and the HUD stayed on Waiting for live view). UDP binds IPv4.
- Android uses the iOS landing faces the same way iOS `LiveType` does:
  Sora for titles / rounded startup copy, IBM Plex Sans for body and
  chrome. Pairing, Operator Setup, and the splash wordmark no longer fall
  through to the system default.
- Live HUD chrome scales with the shortest screen side: 1.0 on iPhone Pro
  Max / 6.8" class (424 dp+), down to 0.935 on compact phones (S25 360 dp).
  Buttons, type, and gaps shrink together; the 16:9 well still fills the
  height. Compact landscape yields 8 dp past the rail so record clears
  the picture without parking the well in the lock lane.
- Android live HUD glass samples the picture: HEVC still decodes into a
  `TextureView`, and FULL glass blits each frame into a Compose Canvas
  inside the Kyant recorded well so the pills frost the feed instead of a
  black plate.
- Android live feed uses OpenZCine's island-lane inset: landscape leading is
  floored at 59 dp so the 16:9 well sits right of lock/battery the way iOS
  does, even when a punch-hole reports no cutout. Compact 16:9 phones
  (S25-class 780×360) then slide the well left only enough that the record
  rail clears the picture. Portrait keeps a 30 dp bottom floor so the system
  rail
  clears the gesture area in sticky-immersive.
- Android live-feed recovery matches iOS: one UDP rebuild, then a SoftAP-kept
  datalink rejoin — not a 5 s rebuild loop — and keepalive will not tear the
  socket during first picture or a GOP-reset gap.
- Android hides the system bars (status, back, home, recents) like OpenZCine:
  a swipe in from the edge reveals them for three seconds and chrome shifts
  off the overlay, then they hide again.
- Tapping Connect on a saved camera shows **Connecting** and **Cancel** on
  Android the way iOS does — GATT starts in `CONNECTING` immediately, and the
  intro card tracks session phase instead of a stale `isBusy` getter.
- Saved-cameras home is titled **Operator Setup** on iOS and Android (the
  header no longer repeats the intro card's "Your cameras."). Android's
  startup glow is Sky Blue at 6% with a 608 pt radius (20% quieter and
  tighter than the prior OLED dim), fading to DJI black rather than a
  full-width cyan wash.
- Android operator chrome now uses the same Kyant liquid-glass pipeline as
  OpenZCine (`glass` / `overlayGlass` / `chipGlass`) with Pocket iOS DJI-black
  and Sky Blue tokens, and only on the same surfaces iOS glasses: live HUD,
  settings row cards / tab rail / close, media category/filter/layout chrome,
  and playback/delivery buttons. Portrait info bar, rec-options menu, media
  list rows, filter/sort pills, and help popovers stay solid fills like iOS.
- Pull-request CI reports one suite instead of duplicating every job from the
  branch push. Gitleaks runs inside Meta checks. **CI gate** remains the only
  required check.
- Public CI: path filter fetches `main` with a slash-safe refspec so
  `docs/**` (and other slash) branch pushes do not fail Detect changes; Android
  installs the official Swift Android SDK without nested unpinned actions; live
  feed orientation tests read spatial edges and Metal rows instead of luma
  after false colour.
- Android CI follows the GitHub Ubuntu Swift toolchain symlink so
  `llvm-objcopy` is found beside the real `swift` binary.
- Public-launch GitHub settings: CI re-enabled with **CI gate** required on
  `main`, force-push off, Actions SHA pinning, and a `scripts/go-public.sh`
  walkthrough for the remaining visibility flip.
- Traffic Lights crush/clip compensation defaults to 0 stops (was ¼).
- Replace the app mark across iOS, Android, and the landing page with the
  production-monitor icon.
- First picture and persisted LUT start together: VideoToolbox opens at the
  first parameter sets instead of waiting and GOP-resetting for a look.
- Handshake returns as soon as the camera ACKs, and open retries cap instead of
  looping forever while SoftAP is up.
- Saved cameras persist the camera Wi-Fi so backgrounding does not drop the
  hotspot config. A live SoftAP drop re-handshakes UDP instead of a long BLE scan.
- Young status with a dead picture requests one live-view enable instead of
  sitting on a black well. Android no longer 1 Hz re-enables live view, and BLE
  or SoftAP loss leaves LIVE.
- Point bug reports, feature ideas, and questions at GitHub Issues and Discussions
  with working category slugs (`ideas`, `q-a`).
- Rewrite public protocol and capture docs so intercept cookbooks stay out of the
  tracked tree.

### Removed

- iOS live gimbal debug plate (TT180 / yaw / Flip / invert forces). Stick
  invert and extra-mirror follow `GimbalStickMapping` only, same as Android.
