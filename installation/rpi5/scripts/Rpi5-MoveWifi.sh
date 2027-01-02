#!/bin/bash
# Move an installed kiosk to a visible personal Wi-Fi network.
set -euo pipefail
export LC_ALL=C

device=wlan0
timer=motus-wifi-recovery.timer
helper=/usr/local/lib/motus-kiosk/installer/scripts/Rpi5-ConfigureWifiRecovery.sh

die(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
[[ $# == 0 && -t 0 && $EUID != 0 ]] || die 'Run without arguments or sudo in a local desktop terminal on the Pi.'
[[ -r $helper ]] || die 'Installed Wi-Fi helper is missing. Use the manual procedure in the Raspberry Pi maintenance guide.'
sudo -v
systemctl is-active --quiet NetworkManager.service || die 'NetworkManager is not running.'
[[ $(nmcli -g GENERAL.TYPE device show "$device") == wifi ]] || die "$device is not a Wi-Fi device."
sudo nmcli radio wifi on

echo 'Available Wi-Fi networks'
sudo nmcli -f IN-USE,SSID,SIGNAL,SECURITY device wifi list ifname "$device" --rescan yes
IFS= read -r -p 'Enter the destination SSID exactly as shown (Enter cancels): ' ssid || exit 1
[[ -n $ssid ]] || exit 0

# Tell the operator how to resume if the switch fails or is interrupted.
on_exit(){
    local result=$?
    if (( result != 0 )); then
        printf '%s\n' 'Wi-Fi relocation did not complete. Check the active connection and watchdog status from the Pi before rebooting. You can rerun this script.' >&2
    fi
}
trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
sudo systemctl stop "$timer" motus-wifi-recovery.service
sudo nmcli --ask --wait 60 device wifi connect "$ssid" ifname "$device" ||
    die 'Connection failed. Wi-Fi recovery remains paused.'
uuid=$(nmcli -g GENERAL.CON-UUID device show "$device")
[[ $uuid =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]] ||
    die "No valid active Wi-Fi profile UUID on $device."
active_ssid=$(nmcli -t --escape no -f IN-USE,SSID device wifi list ifname "$device" --rescan no |
    sed -n 's/^\*://p')
[[ $active_ssid == "$ssid" ]] || die "The active Wi-Fi network did not match the requested SSID."
sudo nmcli connection modify uuid "$uuid" connection.autoconnect yes connection.autoconnect-retries 0
sudo bash "$helper" --profile "$uuid"

[[ $(nmcli -g GENERAL.CON-UUID device show "$device") == "$uuid" ]] ||
    die 'The active connection changed during setup.'
systemctl is-enabled --quiet "$timer" && systemctl is-active --quiet "$timer" ||
    die 'Wi-Fi recovery timer is not enabled and active.'
nmcli -f GENERAL.STATE,GENERAL.CONNECTION,IP4.ADDRESS,IP6.ADDRESS device show "$device"
printf '\nConnected to %s. Wi-Fi recovery is enabled for profile %s.\n' "$ssid" "$uuid"
if ! curl --fail --silent --show-error --noproxy '*' --max-time 10 --output /dev/null http://127.0.0.1:8081/; then
    echo 'Wi-Fi is configured, but the local Shiny health check failed. Check motus-shiny.service.' >&2
    exit 1
fi
echo 'Local Shiny responds. Reboot when ready, then verify automatic Wi-Fi reconnection and that Motus data loads.'
