# Teleprompter

Open **Settings → Controls → Teleprompter** to manage a script. Choose
**Copied text**, a UTF-8 TXT or Markdown file, or a public direct HTTPS text link.
Review the preview, then choose **Use script** to replace the saved script.
Imports are limited to 256 KiB. Web pages, PDFs and sign-in pages are not scripts.
The accepted text stays on this device and is available offline. Linked scripts
keep their source for an explicit refresh; they do not refresh during a take.

## Over the live picture

With a live monitor open, **Use script** returns to that monitor with the reader
visible. Tap **PROMPT** in the existing View Assist palette to show or hide it;
press and hold **PROMPT** or tap the reader's **Settings** button beside Play and
Reset to open its quick controls. PROMPT follows the same usage ranking as the other tools.
Adjust text size, scroll speed, mirroring, background opacity and whether the live picture
shows behind the reader. With no saved script,
tapping PROMPT opens the script manager.

**Keep in clean view** keeps an enabled PROMPT visible in the minimal DISP view.
Turn it off to hide the reader in that view. The same option is available in
Display settings; it does not enable PROMPT by itself.

Use **Play**, **Pause** and **Reset** while reading, or scroll manually. **−** and **+**
beside Play change the speed in steps of 5 without pausing. Hiding
the reader or leaving the app pauses it. The reader uses the monitor's existing
picture and leaves camera recording controls accessible. Showing or hiding it,
changing opacity, and toggling its preview never start or stop a recording or
replace the camera connection. No speech recognition or word highlighting runs.

The script manager keeps imports, script details and formatting controls together.
Edit opens the separate text editor. Choose Read to check the actual text size
and scrolling speed; the reader starts paused, and Play starts scrolling. There
is no miniature settings preview.
Speed ranges from 10 to 300 display points per second; saved rates keep their
existing meaning.

Standalone Read fills the screen, keeping text and controls clear of the notch
and home indicator. The camera overlay uses the free screen area between status and camera controls,
including the space above and below a letterboxed picture in portrait. It stays
clear of visible controls and status badges, including when Show live picture is off.
Tap the reader's Settings button to return to the controls. The existing
keep-screen-awake preference applies to both presentations.

## Import and connection behavior

Import from inside the script manager. File and clipboard imports work without
internet. If a link fails, the saved script stays intact.

- On iOS, confirm the switch to an internet connection. The app rejoins the
  camera after the download.
- On Android, the app stays on camera Wi-Fi. If that network has no internet,
  importing or refreshing a link requires another connection, such as mobile
  data. Without one, use **Copied text** or **File**.

OpenCine owns import validation, persistence, playback and the native reader,
manager and palette controls. Each app retains one shared script owner and
provides it to Settings and the live monitor. App shells add no script parsing,
scrolling algorithm or recording callback.

## Acceptance checks

Use the same checks on iOS and Android, landscape first:

- Paste text, choose a TXT or Markdown file, and load a direct HTTPS script.
  Check each preview before Use script, then reopen the saved text offline.
- Cancel an import or reject an empty, oversized or unsupported response:
  the previous script and its source remain intact.
- From a live monitor, use a script and confirm the reader appears over the
  same picture, with recording controls still reachable.
- While the script scrolls, tap to focus and check that temporary controls and
  stream notices leave the text in place. Opening the zoom ruler should pause
  scrolling. Close it and press **Play** to resume from the same position.
- On Android, try a link on camera Wi-Fi with mobile data off and no other
  internet connection. Check the offline guidance and reopen the saved script.
- Tap PROMPT to hide/show, then hold it to adjust opacity and preview. Confirm
  the existing stream and camera connection remain active throughout.
- While the script scrolls, tap **−** and **+**: the speed changes and scrolling continues.
- Change text size and speed; play, pause, resume, reset, scroll manually and
  mirror the text. Controls must remain readable.
- Background during playback and return: scrolling remains paused. Reopening
  or relaunching restores the saved script and settings without autoplay.
- Inspect every edge, including the largest text setting and import preview,
  for clipping, keyboard overlap and system-inset clearance.
