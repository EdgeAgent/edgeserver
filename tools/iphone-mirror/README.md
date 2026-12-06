# iPhoneMirror — iPhone/iPad mirroring + control on Windows (hub toolkit)

**What it is:** an open-source Windows app that mirrors an iPhone or
iPad screen **and system audio** to a Windows PC — over USB (Apple's
private Screen Capture protocol) or over local-network AirPlay — with
an OBS-clean detached window, recording, multi-device sessions, and
optional mouse/keyboard/touch control. **RayrenSX/iPhoneMirror** on
GitHub, GPL-3.0, ~2,400 stars, ~83K installer downloads. All media is
processed locally on the PC — **no cloud relay**.

- Upstream: https://github.com/RayrenSX/iPhoneMirror
- Releases: https://github.com/RayrenSX/iPhoneMirror/releases
  - Stable channel: **v1.8.3** (Setup exe or portable ZIP)
  - Preview channel: **v1.8.5-pre7** (2026-11-26) — newer features,
    may have issues; the repo's own table lists both channels
- Added to EDGESERVER: 2026-12-06, at Kevin's direction (from a
  Catnologix reel he shared; Pip verified the repo the same day —
  note the reel named the author "RayvenOS"; the real repo is
  RayrenSX).

## How it fits the server

A Windows-side toolkit app, not a container service — NOT part of
`docker-compose.yml` and no RAM-budget line. It runs on a Windows
machine (the Nitro laptop or the Acer desktop once Windows-side work
happens there), never on the Linux hub itself.

- **Phone-on-PC for Kevin's iPhone 15** — Apple ships iPhone
  Mirroring only for Macs; Kevin has no Mac. This is the Windows
  route to seeing and driving the phone from a PC: demos, filming
  phone screens, OBS captures for content.
- **Pairs with PhoneUse / Phone Harness** (already in the toolkit):
  those are agent-control lanes for dedicated devices; iPhoneMirror
  is the human-first mirror/control window for Kevin's own phone.
- **What it does NOT do:** it does not give Pip eyes or hands. The
  mirror lives on the Windows PC's screen; Pip has no route to that
  screen. Kevin's incoming texts still reach Pip only via the texts
  relay / screenshots — mirroring changes nothing there.

## Install (on the Windows machine, Kevin's hands)

1. Download `iPhoneMirror-Setup-v*-x64.exe` from the Releases page
   (stable channel unless a preview feature is needed) — GitHub
   releases ONLY, never a link shortener or a comment-funnel link.
2. Run the Setup (defaults to `C:\Program Files\iPhoneMirror`); the
   standalone driver manager (`iPhoneMirror.Driver.exe`) installs
   the USB capture driver. The PC also needs Apple Devices (Microsoft
   Store) or the desktop iTunes package with Apple Mobile Device
   Support.
3. USB route: open iPhoneMirror, plug the phone in, unlock it, tap
   **Trust This Computer**. AirPlay route: same local network, pick
   the PC as the AirPlay target.
4. Control is configured separately from mirroring: USB/wireless
   touch control requires **iOS 17.4+**, Developer Mode, a matching
   developer disk image (DDI), HID-service validation, and a
   Bluetooth adapter supporting BLE Peripheral role.

## Honest notes

- **Public preview, not code-signed.** Builds carry no commercial
  Authenticode signature, so Windows SmartScreen / unknown-publisher
  warnings are expected — that is the project's own stated status.
- **It installs a kernel filter driver** (libusb-win32 `libusb0.sys`)
  for the USB path. That's real system-level access: install it on
  the Nitro / test machine first, not blindly on the main hub, and
  only from the official GitHub releases.
- **Private protocol risk:** wired mirroring rides Apple's
  undocumented Screen Capture protocol; an iOS update can break it
  until the project ships a fix. AirPlay reception is the more
  durable path.
- **Windows x64 only.** Windows ARM64 is unsupported (the USB kernel
  driver and wireless runtime are x64-only).
- A community Linux port exists (furruka/iPhoneMirror) but its own
  README says it does not yet produce a usable Linux release — the
  Windows build is the real one today.
