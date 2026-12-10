#!/system/bin/sh
# === CarOS Permissions Manager ===
# Ensures critical apps have the permissions and background freedom they need in the car.
# Started once per boot by service.sh (after boot_completed).

MODDIR=${0%/*}
DATADIR=/data/adb/caros
LOGFILE=$DATADIR/log.txt
CONFFILE=$DATADIR/config.env
USERCONF=/sdcard/CarOS/config.env

# Source configuration (defaults + safe loader; config files are never sourced)
[ -f "$MODDIR/caros_config.sh" ] && . "$MODDIR/caros_config.sh"
load_config "$CONFFILE"
load_config "$USERCONF"
pin_trusted_config "$CONFFILE"
apply_defaults 2>/dev/null || true

# Check if permission management is enabled
if [ "$AUTO_GRANT_PERMISSIONS" != "1" ]; then
  exit 0
fi

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [PERMS] $*" >> "$LOGFILE"; }

# Space-separated package lists (no bash arrays: this must run under Android's mksh)
# Android Auto, Google Maps, Waze, Nova Launcher, Google Play Services, Spotify
NOTIFICATION_APPS="com.google.android.projection.gearhead com.google.android.apps.maps com.waze com.teslacoilsw.launcher com.google.android.gms com.spotify.music"
LOCATION_APPS="com.google.android.apps.maps com.waze com.google.android.projection.gearhead"
# Never let Doze / background restrictions kill these when the phone is unattended
KEEP_ALIVE_APPS="com.google.android.projection.gearhead com.google.android.apps.maps com.waze"

PACKAGES="$(pm list packages 2>/dev/null)"
is_installed() { echo "$PACKAGES" | grep -q "^package:$1$"; }

# Components currently allowed as notification listeners (colon-separated, flattened)
listeners_enabled() { settings get secure enabled_notification_listeners 2>/dev/null; }

# True when the component is already an enabled notification listener
listener_allowed() {
  case ":$(listeners_enabled):" in
    *":$1:"*) return 0 ;;
  esac
  return 1
}

# Grant notification access to an app (idempotent: nothing is touched when already granted)
grant_notification_permission() {
  package="$1"
  is_installed "$package" || return 0

  # Runtime permission (Android 13+); pm grant is a no-op when already granted
  pm grant "$package" android.permission.POST_NOTIFICATIONS 2>/dev/null

  # Notification listener access needs full component names (package/Class), not a bare package
  comps="$(cmd package query-services --user 0 --brief -a android.service.notification.NotificationListenerService 2>/dev/null | sed 's/^[[:space:]]*//' | grep "^$package/")"
  [ -n "$comps" ] || comps="$(cmd package query-services --brief -a android.service.notification.NotificationListenerService 2>/dev/null | sed 's/^[[:space:]]*//' | grep "^$package/")"
  if [ -z "$comps" ]; then
    log "No notification listener service found for $package"
    return 0
  fi
  for comp in $comps; do
    # query-services may print the short form (pkg/.Class); settings stores pkg/pkg.Class
    full="$comp"
    case "${comp#*/}" in .*) full="$package/$package${comp#*/}" ;; esac
    if listener_allowed "$full"; then
      continue
    fi
    log "Allowing notification listener $full"
    cmd notification allow_listener "$full" 2>/dev/null
    if ! listener_allowed "$full"; then
      log "[WARN] $full still not in enabled_notification_listeners after allow_listener"
    fi
  done
}

# Grant location permissions to an app
grant_location_permission() {
  package="$1"
  is_installed "$package" || return 0

  pm grant "$package" android.permission.ACCESS_FINE_LOCATION 2>/dev/null
  pm grant "$package" android.permission.ACCESS_COARSE_LOCATION 2>/dev/null
  pm grant "$package" android.permission.ACCESS_BACKGROUND_LOCATION 2>/dev/null

  appops set "$package" COARSE_LOCATION allow 2>/dev/null
  appops set "$package" FINE_LOCATION allow 2>/dev/null
}

# Exempt an app from battery optimisation / background restrictions
grant_keep_alive() {
  package="$1"
  is_installed "$package" || return 0
  cmd deviceidle whitelist "+$package" >/dev/null 2>&1
  cmd appops set "$package" RUN_ANY_IN_BACKGROUND allow 2>/dev/null
  cmd appops set "$package" RUN_IN_BACKGROUND allow 2>/dev/null
}

# Grant Bluetooth permissions for audio sink functionality
grant_bluetooth_audio_permissions() {
  [ "$ENABLE_BT_AUDIO_SINK" = "1" ] || return 0
  log "Granting Bluetooth audio permissions for A2DP sink mode"

  pm grant com.android.bluetooth android.permission.BLUETOOTH_CONNECT 2>/dev/null
  pm grant com.android.bluetooth android.permission.BLUETOOTH_SCAN 2>/dev/null
  pm grant com.android.bluetooth android.permission.BLUETOOTH_ADVERTISE 2>/dev/null
  pm grant com.android.bluetooth android.permission.RECORD_AUDIO 2>/dev/null

  appops set com.android.bluetooth BLUETOOTH_SCAN allow 2>/dev/null
  appops set com.android.bluetooth BLUETOOTH_CONNECT allow 2>/dev/null
  appops set com.android.bluetooth BLUETOOTH_ADVERTISE allow 2>/dev/null
}

log "Starting permission grants..."
for app in $NOTIFICATION_APPS; do grant_notification_permission "$app"; done
for app in $LOCATION_APPS; do grant_location_permission "$app"; done
for app in $KEEP_ALIVE_APPS; do grant_keep_alive "$app"; done
# The media app to resume in the car must not be frozen/killed while the car is off
case "$RESUME_MEDIA_PKG" in
  ''|*[!A-Za-z0-9._]*) ;;
  *) grant_keep_alive "$RESUME_MEDIA_PKG" ;;
esac

# Dashcam app: everything it asks for on first launch, so nothing needs a tap in the car.
# Covers runtime permissions, overlay, all-files access, Doze/background, and the system
# "remove permissions / pause app activity if unused" behaviours. Failures are harmless
# (a permission the app does not declare, or an Android version without that command).
grant_dashcam() {
  [ "$ENABLE_DASHCAM" = "1" ] || return 0
  case "$DASHCAM_PKG" in ''|*[!A-Za-z0-9._]*) return 0 ;; esac
  package="$DASHCAM_PKG"
  is_installed "$package" || { log "Dashcam: $package is not installed"; return 0; }
  log "Granting dashcam permissions to $package"
  for perm in CAMERA RECORD_AUDIO ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION ACCESS_BACKGROUND_LOCATION \
              POST_NOTIFICATIONS BLUETOOTH_CONNECT BLUETOOTH_SCAN READ_MEDIA_VIDEO READ_MEDIA_IMAGES \
              READ_EXTERNAL_STORAGE WRITE_EXTERNAL_STORAGE; do
    pm grant "$package" "android.permission.$perm" 2>/dev/null
  done
  # Draw over other apps (keeps background recording stable), all-files access (no folder picker)
  cmd appops set "$package" SYSTEM_ALERT_WINDOW allow 2>/dev/null
  cmd appops set "$package" MANAGE_EXTERNAL_STORAGE allow 2>/dev/null
  cmd appops set "$package" CAMERA allow 2>/dev/null
  cmd appops set "$package" RECORD_AUDIO allow 2>/dev/null
  # Never revoke permissions, delete temp files or hibernate the app when "unused"
  cmd appops set "$package" AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore 2>/dev/null
  cmd app_hibernation set-state "$package" false 2>/dev/null
  # Doze / background restrictions
  grant_keep_alive "$package"
  cmd appops set "$package" START_FOREGROUND allow 2>/dev/null
}

grant_bluetooth_audio_permissions
grant_dashcam
log "Permission grants completed (location=$(cmd location is-location-enabled 2>/dev/null | tail -n 1), enabled listeners: $(listeners_enabled))"
