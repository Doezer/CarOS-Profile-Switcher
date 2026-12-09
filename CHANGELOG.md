# Changelog

All notable changes to CarOS Profile Switcher will be documented in this file.

## [Unreleased]

### Added
- Dashcam mode: `ENABLE_DASHCAM` / `DASHCAM_PKG` / `DASHCAM_DELAY` launch any dashcam app when the WIRED profile starts and relaunch it if it dies; `grant_permissions.sh` grants its permissions, overlay and all-files access, and disables auto-revoke and hibernation

### Security
- `AUTO_GRANT_PERMISSIONS`, `RESUME_MEDIA_PKG`, `ENABLE_DASHCAM`, `DASHCAM_PKG`, `ENABLE_A11Y_SERVICES` and `NTFY_URL` are now only honoured from the root-owned `/data/adb/caros/config.env`, not from `/sdcard/CarOS/config.env`, which any app can write

## [0.2.7] - 2026-11-30

### Changed
- Author metadata (`module.prop`, README, LICENSE) now uses the Doezer handle

## [0.2.6] - 2026-11-30

### Added
- README banner (`assets/banner.svg`) and a placeholder for a screenshot/GIF
- GitHub Pages site: Jekyll config (`_config.yml`, Cayman theme) using the README as home page
- `RESUME_MEDIA_PKG` / `RESUME_MEDIA_DELAY`: relaunch a media app (e.g. Plezy) and send play when the WIRED profile starts; the app is also exempted from Doze

### Fixed
- Notification-listener grants never matched any service (Android indents the `query-services` output)
- Car detection matched any "audio" line as "Audi"; on recent Android it now reads the per-device link state, which also makes `AUDI_BT_MAC` match the masked addresses

## [0.2.5] - 2026-11-29

### Fixed
- No GPS in Waze/Maps: parking mode switched location off in the IDLE profile (re-applied every 5 min). Location is now kept on by default; `PARKING_DISABLE_LOCATION=1` restores the old behaviour. A 30 s watchdog re-enables location if anything switches it off outside that case
- Battery saver restricted GPS in the IDLE profile: it is now only used on battery, never while charging (`IDLE_BATTERY_SAVER=0` disables it)
- Notification-listener grants are idempotent (skipped when already enabled, components normalized) and re-checked at most hourly when entering a car profile

### Added
- Touchless carbox options: `ENABLE_A11Y_SERVICES` (enable accessibility services at boot without touching the screen), `AA_WATCHDOG` / `AA_WATCHDOG_SECS` (relaunch Android Auto when the USB accessory link is up but AA is not running), `NTFY_URL` (ntfy push notifications on boot, profile changes, watchdog actions and low-battery shutdown)
- Kill switch: `/sdcard/CarOS/disable` or `/data/adb/caros/disable` pauses all profile changes until removed
- `[SNAP]` log lines (state, location, low_power, battery, USB, Android Auto, Bluetooth) at start-up, after each profile change and every 5 minutes

## [0.2.4] - 2026-11-14

### Added
- Carbox options: `ENABLE_WIRELESS_PROFILE` (0 for wired-only), `PARKING_MODE` (cut scans/location, force Doze while idle), `AUTO_SHUTDOWN_PCT` (shut down when idle, unplugged and low), `DISABLE_LOCKSCREEN`, `KEEP_BT_IN_IDLE`
- `grant_permissions.sh` exempts Android Auto, Maps and Waze from Doze/background limits
- The current profile is re-applied every 5 minutes, and the config is re-read live

### Changed
- Config moved to `/data/adb/caros/config.env` (root only); `/sdcard/CarOS/config.env` is still read as an optional override. Config files are parsed (whitelisted keys, never sourced), so an app can no longer run commands as root through the config
- Logs and state moved to `/data/adb/caros/`
- `post-fs-data.sh` is minimal; everything runs in `service.sh` after `sys.boot_completed`
- Wired detection uses USB accessory mode; Bluetooth detection no longer matches "disconnected"
- Charge limit only reduces current (never suspends charging) and restores original values
- Bluetooth/Wi-Fi/data use `svc` and `cmd wifi`; battery saver uses `cmd power set-mode`
- CPU limit is per cpufreq policy; screen off uses KEYCODE_SLEEP; Nova set through the HOME role
- Polling every 10 s (instead of 3 s) while idle
- The hotspot password is generated randomly when the config is created

### Fixed
- Idle profile ignored `DATA_OFF_OUTSIDE`
- Nova fallback overwrote the default keyboard
- Notification-listener list grew with invalid entries at every permission run
- Wi-Fi hotspot used an invalid security type
- Removed non-functional A2DP-sink system properties (feature is experimental and needs ROM support)


### Added
- **🎵 Audio Streaming Feature**: Stream audio from another device to car speakers via two methods:
  - **Bluetooth A2DP Sink** (`ENABLE_BT_AUDIO_SINK`): Receive audio via Bluetooth
    - May not work if Bluetooth is used for car audio even in wired mode
    - Device becomes discoverable for pairing
    - Automatic A2DP sink mode configuration
  - **WiFi Hotspot** (`ENABLE_WIFI_AUDIO_HOTSPOT`): Create WiFi hotspot for audio streaming
    - Recommended alternative when Bluetooth is occupied by car
    - Works in WIRED mode when WiFi is not used by car
    - Configurable SSID and password
    - Requires audio streaming app on emitting device (SoundWire, AudioRelay, etc.)
  - Both methods only work in WIRED mode (USB connection)
  - Automatically disable in IDLE mode to save battery
  - Comprehensive documentation in README.md, EXAMPLES.md, and FAQ.md

### Planned
- Improved error handling in service.sh

## [0.2.3] - 2025-11-05

### Added
- **🔔 Automatic Permission Management**: New `grant_permissions.sh` script that automatically grants:
  - Notification permissions to Android Auto, Waze, Google Maps, Nova Launcher, Spotify
  - Location permissions (foreground + background) to Google Maps, Waze, Android Auto
  - Configurable via `AUTO_GRANT_PERMISSIONS` setting
  - Runs on boot and periodically every 30 minutes to ensure permissions persist
- Comprehensive documentation suite:
  - `README.md` with installation, configuration, and deployment guides
  - `EXAMPLES.md` with car-specific configurations (Audi, VW, BMW, Mercedes, etc.)
  - `FAQ.md` with frequently asked questions and troubleshooting
  - `LICENSE` (MIT License)
  - `CONTRIBUTING.md` with detailed developer guidelines
  - `.github/copilot-instructions.md` for AI-assisted development
- GitHub Actions workflows:
  - Automated release building and publishing
  - Pull request validation and version consistency checking
- Build automation:
  - `build.ps1` for PowerShell
  - `build.sh` for Bash/Linux
  - 
### Changed
- **🌍 Full English Translation**: All code, comments, and log messages translated from French to English
- Updated to modern GitHub Actions (upload-artifact@v4, action-gh-release@v2)
- Enhanced error handling and logging throughout all scripts

### Fixed
- Fixed duplicate `generate_user_config` call in `post-fs-data.sh`
- Fixed version mismatch between `module.prop` and `service.sh` log message
- Fixed duplicate `env` section in release workflow

---

## [0.2.2] - Previous Release

### Added
- WiFi smart management with configurable keep-on options
- VW Polo 6 compatibility (WiFi in wired mode)
- `KEEP_WIFI_IN_WIRED` configuration option
- `KEEP_WIFI_IN_IDLE` configuration option

### Fixed
- Configuration file creation issues
- WiFi state management in different profiles

## [0.2.2] - Previous Release

### Added
- Nova Launcher as default launcher feature
- `SET_NOVA_DEFAULT` configuration option

### Changed
- Improved launcher detection and setting

## [0.2.1] - Previous Release

### Fixed
- Configuration file handling
- Permission issues on some devices

## [0.2.0] - Initial Release

### Added
- Automatic profile switching (WIRED/WIRELESS/IDLE)
- Android Auto detection
- Bluetooth connection monitoring
- USB connection detection
- WiFi management
- Mobile data control
- CPU throttling for idle mode
- Battery saver integration
- Charge limiting in wired mode
- Configurable settings via `/sdcard/CarOS/config.env`
- Support for multiple car Bluetooth names (regex)
- MAC address matching
- Verbose logging
- Periodic health checks
- State persistence

### Features
- **WIRED Profile**: USB + Android Auto active
  - Configurable WiFi, Bluetooth, and data
  - CPU at max performance
  - Battery saver off
  - Optional charge limiting

- **WIRELESS Profile**: Bluetooth + Android Auto active
  - All radios on
  - CPU at max performance
  - Battery saver off
  - Normal charging

- **IDLE Profile**: Outside car
  - Configurable WiFi
  - Optional data disable
  - CPU throttling
  - Battery saver on

---

## Release Notes Format

Each release should include:
- Version number (semantic versioning)
- Date
- Categories: Added, Changed, Deprecated, Removed, Fixed, Security
- Brief description of each change

## Version Numbering

Format: MAJOR.MINOR.PATCH

- **MAJOR**: Incompatible API changes or major feature overhaul
- **MINOR**: New features, backward compatible
- **PATCH**: Bug fixes, backward compatible
