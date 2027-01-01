#!/bin/bash
# v023 — install the validated Wi-Fi recovery runtime from the reviewed installer files.
set -Eeuo pipefail
export LC_ALL=C
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
DEVICE=wlan0
CONF=/etc/motus-kiosk/wifi-recovery.conf
die(){ echo "ERROR: $*" >&2; exit 1; }
[[ $EUID == 0 ]] || die 'Run with sudo from the reviewed installer files.'
[[ $# == 0 || ( $# == 2 && $1 == --profile ) ]] || die 'Usage: sudo bash Rpi5-ConfigureWifiRecovery.sh [--profile UUID]'
UUID=${2:-}
for f in MotusWifiRecovery.sh ../resources/motus-wifi-recovery.service ../resources/motus-wifi-recovery.timer ../resources/99-motus-wifi-powersave.conf; do
    [[ -f $DIR/$f && ! -L $DIR/$f ]] || die "Missing or unsafe installer asset: $f"
done
systemctl is-active --quiet NetworkManager.service || die 'NetworkManager is not running.'
# Choose only the actual connected wireless profile, never an arbitrary saved SSID.
if [[ -z $UUID ]]; then
    UUID=$(nmcli -g GENERAL.CON-UUID device show "$DEVICE" 2>/dev/null || true)
    [[ $UUID != -- ]] || UUID=
fi
# An explicitly configured installation may be maintained without a live Wi-Fi link.
if [[ -z $UUID && -e $CONF ]]; then
    [[ -f $CONF && ! -L $CONF && $(stat -c '%u:%a' "$CONF") == 0:644 ]] || die 'Unsafe existing Wi-Fi recovery config.'
    UUID=$(sed -n 's/^WIFI_PROFILE_UUID=//p' "$CONF")
    [[ -n $UUID ]] || die 'Existing recovery configuration is incomplete.'
fi
if [[ -n $UUID ]]; then
    [[ $UUID =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] || die 'Invalid profile UUID.'
    [[ $(nmcli -g GENERAL.TYPE device show "$DEVICE") == wifi ]] || die 'wlan0 is not a Wi-Fi device.'
    [[ $(nmcli -g GENERAL.NM-MANAGED device show "$DEVICE") == yes ]] || die 'wlan0 is unmanaged.'
    [[ $(nmcli -g connection.type connection show uuid "$UUID") == 802-11-wireless ]] || die 'Selected profile is not Wi-Fi.'
    binding=$(nmcli -g connection.interface-name connection show uuid "$UUID")
    [[ -z $binding || $binding == -- || $binding == "$DEVICE" ]] || die 'Profile is bound to another interface.'
    [[ $(nmcli -g connection.autoconnect connection show uuid "$UUID") == yes ]] || die 'Profile autoconnect is disabled.'
fi
install -d -o root -g root -m 755 /etc/motus-kiosk /etc/NetworkManager/conf.d /usr/local/lib/motus-kiosk
install -o root -g root -m 644 "$DIR/../resources/99-motus-wifi-powersave.conf" /etc/NetworkManager/conf.d/99-motus-wifi-powersave.conf
install -o root -g root -m 755 "$DIR/MotusWifiRecovery.sh" /usr/local/lib/motus-kiosk/MotusWifiRecovery.sh
for suffix in service timer; do
    install -o root -g root -m 644 "$DIR/../resources/motus-wifi-recovery.$suffix" "/etc/systemd/system/motus-wifi-recovery.$suffix"
done
systemd-analyze verify /etc/systemd/system/motus-wifi-recovery.service /etc/systemd/system/motus-wifi-recovery.timer
systemctl daemon-reload
if [[ -z $UUID ]]; then
    echo 'Wi-Fi recovery not enabled: no active or previously configured Wi-Fi profile.'
    echo 'After connecting Wi-Fi, rerun this script as admin with sudo; Ethernet-only kiosks need no watchdog.'
    exit 0
fi
# Do not race an existing timer while updating its selected profile.
systemctl stop motus-wifi-recovery.timer motus-wifi-recovery.service
tmp=$(mktemp /etc/motus-kiosk/.wifi-recovery.XXXXXX)
trap 'rm -f -- "$tmp"' EXIT
printf '# MOTUS_KIOSK_V7 Wi-Fi Recovery Configuration\nWIFI_DEVICE=%s\nWIFI_PROFILE_UUID=%s\nWIFI_CONNECT_TIMEOUT=30\n' "$DEVICE" "$UUID" > "$tmp"
chown root:root "$tmp"
chmod 644 "$tmp"
mv -T -- "$tmp" "$CONF"
systemctl enable --now motus-wifi-recovery.timer
systemctl is-enabled --quiet motus-wifi-recovery.timer
systemctl is-active --quiet motus-wifi-recovery.timer
echo "PASS: Wi-Fi recovery configured for $DEVICE, profile $UUID."
echo 'Power saving policy takes effect on next Wi-Fi activation or reboot; NetworkManager not restarted.'
