[![Build and Release](https://github.com/Doezer/CarOS-Profile-Switcher/actions/workflows/release.yml/badge.svg)](https://github.com/Doezer/CarOS-Profile-Switcher/actions/workflows/release.yml)

<p align="center"><img src="assets/banner.svg" alt="CarOS Profile Switcher: turn an old rooted phone into an Android Auto carbox" width="100%"></p>

# CarOS Profile Switcher

A Magisk module that switches an Android phone between profiles depending on Android Auto (wired or wireless) and manages its resources for in-car use. It also works as a **carbox**: an old rooted phone that stays plugged in the car and acts as a fixed Android Auto head.

<!-- TODO: add a screenshot or GIF of the carbox in the car here, e.g. ![Carbox in the car](assets/demo.gif) -->

## Profiles

| Profile | Trigger | WiFi | Bluetooth | Mobile data | CPU | Battery saver | Charging |
|---------|---------|------|-----------|-------------|-----|---------------|----------|
| **WIRED** | USB accessory link + Android Auto running | Configurable | Configurable | Configurable | Max | Off | Limited* |
| **WIRELESS** | Bluetooth connected to the car + Android Auto running | On | On | Configurable | Max | Off | Normal |
| **IDLE** | Neither of the above | Configurable | Configurable | Off* | Limited* | On (battery only) | Normal |

*\*Configurable in `config.env`.*

Other features: automatic notification/location permissions for Android Auto, Waze, Maps and Nova Launcher, optional Nova as default launcher, audio streaming from another phone (Bluetooth A2DP sink or WiFi hotspot, see [FAQ](FAQ.md)), and a carbox mode (below) with media resume, an optional dashcam app launcher and an Android Auto watchdog.

## Requirements

- Rooted Android phone with **Magisk** 20.4 or higher
- **Android Auto** installed
- *Optional*: Nova Launcher

## Installation

1. Download the latest ZIP from the [releases page](https://github.com/Doezer/CarOS-Profile-Switcher/releases).
2. In Magisk: **Modules** → **Install from storage** → select the ZIP.
3. Reboot.

To build the ZIP yourself, run `./build.ps1` (PowerShell) or `./build.sh` (see [CONTRIBUTING.md](CONTRIBUTING.md)).

## Configuration

The config is created at first boot in `/data/adb/caros/config.env` (root only). `/sdcard/CarOS/config.env` is optional: if present, the keys it contains override the main file. Only known `KEY=VALUE` keys are read and nothing is executed. Changes are picked up within a few minutes, no reboot needed.

```powershell
adb shell su -c "cat /data/adb/caros/config.env"
adb shell su -c "tail -n 50 /data/adb/caros/log.txt"
```

The most useful keys:

```bash
AUDI_BT_NAMES="Audi"        # car Bluetooth name(s), regex allowed: "Audi|VW"
AUDI_BT_MAC=""              # or match by MAC address
KEEP_WIFI_IN_WIRED=0        # 1 for cars that need WiFi (e.g. VW Polo 6)
KEEP_DATA_IN_CAR=1          # keep mobile data on in the car (Waze, Spotify)
DATA_OFF_OUTSIDE=1          # mobile data off when idle
IDLE_MAX_CPU_FREQ=""        # kHz, CPU cap when idle
LIMIT_QUICK_CHARGE_WIRED=1  # reduce charge current in wired mode
VERBOSE=1                   # detailed logs
```

All keys and their defaults are in [caros_config.sh](caros_config.sh). Ready-made configs for Audi, VW, BMW, Mercedes, generic head units and more are in **[EXAMPLES.md](EXAMPLES.md)**.

## Carbox setup

Suggested config for a phone that stays plugged in the car and only does wired Android Auto:

```bash
ENABLE_WIRELESS_PROFILE=0   # wired only
KEEP_BT_IN_IDLE=0           # keep 1 if you use a Bluetooth mouse/keyboard
DATA_OFF_OUTSIDE=1
KEEP_WIFI_IN_IDLE=0
PARKING_MODE=1              # no background scans, forced Doze while idle
AUTO_SHUTDOWN_PCT=10        # shut down when idle, unplugged and below 10 %
DISABLE_LOCKSCREEN=1        # only works with no PIN/pattern; security trade-off
IDLE_MAX_CPU_FREQ=1000000   # kHz, adapt to your SoC
```

Location stays on by default so Waze/Maps keep their GPS; `PARKING_DISABLE_LOCATION=1` turns it off while idle.

**Resume media.** Some media apps are not resumed by the car (Spotify is, Plezy is not). With `RESUME_MEDIA_PKG` the module launches the app and sends "play" when the WIRED profile starts:

```bash
RESUME_MEDIA_PKG=com.edde746.plezy
RESUME_MEDIA_DELAY=15       # seconds to wait after Android Auto starts
```

The app is also exempted from Doze so it survives while the car is off. If it was killed it restarts on its home screen and cannot restore a movie by itself.

**Dashcam.** Opt-in: the module launches a dashcam app of your choice when the WIRED profile starts, and relaunches it if it dies. The app does the recording (loop, impact detection, storage limit); the module grants its permissions (camera, microphone, location, notifications, Bluetooth, media, overlay, all-files access), exempts it from Doze and from the "unused app" permission removal and hibernation:

```bash
ENABLE_DASHCAM=1
DASHCAM_PKG=com.helge.droiddashcam   # any dashcam app
DASHCAM_DELAY=10                     # seconds after entering WIRED
```

`ENABLE_DASHCAM`, `DASHCAM_PKG`, `RESUME_MEDIA_PKG`, `ENABLE_A11Y_SERVICES`, `NTFY_URL` and `AUTO_GRANT_PERMISSIONS` are only read from `/data/adb/caros/config.env` (root-owned): `/sdcard/CarOS/config.env` is writable by any app, so it cannot decide which app gets root-granted permissions.

Settings inside the app (start recording on launch, wake lock, storage cap, destination folder) are not touched: set them once, with a mouse if needed.

**Touchless (no working touchscreen).**

```bash
ENABLE_A11Y_SERVICES="com.example.app/.MyAccessibilityService"  # enabled at boot, no tap needed
AA_WATCHDOG=1               # relaunch Android Auto if USB is up but AA is not running
AA_WATCHDOG_SECS=45
NTFY_URL="https://ntfy.sh/my-long-random-topic"  # push notifications; the topic acts as a password
```

**Kill switch.** Create an empty `/sdcard/CarOS/disable` (or `/data/adb/caros/disable`) and the module stops changing anything until you delete it.

**Limits of a shell module.**
- It cannot power the phone on when the car starts: whether it boots when USB power returns depends on the device. Test it.
- It never suspends charging. To cap the battery at 80 %, use [ACC](https://github.com/VR-25/acc).
- For internet without a SIM, save your main phone's hotspot and set `KEEP_WIFI_IN_WIRED=1`.

## Troubleshooting

```powershell
adb shell su -c "tail -n 50 /data/adb/caros/log.txt"   # logs
adb shell su -c "cat /data/adb/caros/state.json"       # current state
```

Set `VERBOSE=1` for more detail. If the car is not detected, try its MAC address instead of its name. More cases are in the **[FAQ](FAQ.md)**.

## Documentation

- [EXAMPLES.md](EXAMPLES.md): configurations per car and use case
- [FAQ.md](FAQ.md): questions, audio streaming, troubleshooting
- [CONTRIBUTING.md](CONTRIBUTING.md): developer guide and build
- [CHANGELOG.md](CHANGELOG.md): version history

## License and author

MIT, see [LICENSE](LICENSE). Author: [Doezer](https://github.com/Doezer).

**Note**: this module needs root and changes system behavior. Use it at your own risk.
