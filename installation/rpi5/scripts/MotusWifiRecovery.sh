#!/bin/bash
# MOTUS_KIOSK_V7 Wi-Fi Recovery Watchdog v001

set -eu

export LC_ALL=C
export PATH=/usr/sbin:/usr/bin:/sbin:/bin

VERBOSE=false

if [ "${1:-}" = "--verbose" ]; then
    VERBOSE=true
fi

log()
{
    printf '%s\n' "$*"
}

skip()
{
    if [ "$VERBOSE" = true ]; then
        log "$*"
    fi
    exit 0
}

# Validate configuration.

if [[ -z "${WIFI_DEVICE:-}" ||
      -z "${WIFI_PROFILE_UUID:-}" ]]; then
    log "ERROR: Missing Wi-Fi recovery configuration"
    exit 1
fi

if [[ ! "${WIFI_CONNECT_TIMEOUT:-}" =~ ^([1-9]|[1-5][0-9]|60)$ ]]; then
    log "ERROR: Invalid connection timeout"
    exit 1
fi

# Do not start or restart NetworkManager.

systemctl is-active --quiet NetworkManager.service ||
    skip "NetworkManager is not active"

# Respect the Wi-Fi radio setting.

RADIO=$(nmcli radio wifi) ||
    skip "Unable to determine Wi-Fi radio state"

[ "$RADIO" = "enabled" ] ||
    skip "Wi-Fi radio disabled"

# Confirm that the configured interface exists.

DEVICE_TYPE=$(nmcli -g GENERAL.TYPE device show "$WIFI_DEVICE") ||
    skip "Wireless interface unavailable"

[ "$DEVICE_TYPE" = "wifi" ] ||
    skip "Configured interface is not a Wi-Fi device"

# Respect administrative device management.

MANAGED=$(nmcli -g GENERAL.NM-MANAGED device show "$WIFI_DEVICE") ||
    skip "Unable to determine device management state"

[ "$MANAGED" = "yes" ] ||
    skip "Wireless interface is unmanaged"

# Respect intentional administrative disconnection.

DEVICE_AUTO=$(nmcli -g GENERAL.AUTOCONNECT device show "$WIFI_DEVICE") ||
    skip "Unable to determine device autoconnect state"

[ "$DEVICE_AUTO" = "yes" ] ||
    skip "Device autoconnect disabled"

# Confirm that the configured profile permits autoconnection.

PROFILE_AUTO=$(nmcli -g connection.autoconnect \
    connection show uuid "$WIFI_PROFILE_UUID") ||
    skip "Configured Wi-Fi profile unavailable"

[ "$PROFILE_AUTO" = "yes" ] ||
    skip "Profile autoconnect disabled"

# Only act when the wireless device is disconnected.
# NetworkManager state 30 = disconnected.

STATE=$(nmcli -g GENERAL.STATE device show "$WIFI_DEVICE") ||
    skip "Unable to determine wireless interface state"

STATE_CODE=${STATE%% *}

[ "$STATE_CODE" = "30" ] ||
    skip "No recovery required; device state: $STATE"

# Attempt recovery using the existing saved profile.

log "Wi-Fi disconnected; attempting recovery on $WIFI_DEVICE"

if nmcli --wait "$WIFI_CONNECT_TIMEOUT" \
    connection up uuid "$WIFI_PROFILE_UUID" \
    ifname "$WIFI_DEVICE"
then
    log "Wi-Fi recovery successful"
else
    log "Wi-Fi recovery unsuccessful; will retry on next check"
fi

exit 0
