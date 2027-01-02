#!/bin/bash
# Fresh-card coordinator with an installed resume entry point.
set +x
set -Eeuo pipefail
DIR=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
INSTALLED=/usr/local/lib/motus-kiosk/installer/scripts
BASE=/var/lib/motus-install
die(){ printf '\nERROR: %s\n' "$*" >&2; exit 1; }
[[ $(id -u) != 0 ]] || die 'Run without sudo; the installer prompts for authorization.'
[[ $(uname -m) == aarch64 && -r /proc/device-tree/model &&
   $(tr -d '\0' </proc/device-tree/model) == Raspberry\ Pi\ 5* ]] || die 'Expected ARM64 Raspberry Pi 5.'
[[ $(. /etc/os-release; printf '%s' "${VERSION_CODENAME:-}") == trixie ]] || die 'Expected Trixie.'
(( $# <= 1 )) || die 'Usage: bash Rpi5-Install.sh [--resume|--status]'
mode=${1:-start}
case "$mode" in start|--resume|--status) ;; *) die 'Usage: bash Rpi5-Install.sh [--resume|--status]' ;; esac
source "$DIR/Rpi5-InstallCommon.sh"
if [[ $DIR == "$INSTALLED" ]]; then
    [[ $mode != start ]] || die 'Use motus-install --resume or --status.'
    motus_load_config || exit 1
    caller=$(id -un)
    [[ $caller == admin || $caller == "$KIOSK_USER" ]] || die 'Use the admin or configured kiosk account.'
else
    [[ $(id -un) == admin ]] || die 'Start bootstrap as admin.'
    [[ $(git -C "$DIR" remote get-url origin) == https://github.com/rschramm9/MOTUS_KIOSK_V7.git ]] || die 'Unexpected installer origin.'
    [[ $(git -C "$DIR" status --porcelain --untracked-files=all) == '' ]] || die 'Installer checkout is not clean.'
fi
revision=$(motus_installer_revision "$DIR") || exit 1
[[ $revision =~ ^[0-9a-f]{40}$ ]] || die 'Invalid approved revision.'
sudo -v
state(){ sudo python3 "$DIR/Rpi5-InstallState.py" "$1" "$revision" "${@:2}"; }
boot(){ cat /proc/sys/kernel/random/boot_id; }
get_state(){
    local row
    row=$(state get) || die 'Cannot read verified progress. See master guide v039 A7. Wrapper recovery.'
    read -r phase status bound_user bound_uid recorded_boot result <<<"$row"
}
resume_hint(){
    if [[ $phase == ACCOUNT ]]; then
        printf '\nAs admin, resume from the bootstrap directory:\n  cd "%s"\n  bash Rpi5-Install.sh --resume\n' "$DIR"
    else
        printf '\nAs admin or the configured kiosk user, run:\n  motus-install --resume\n'
    fi
}
guide(){
    # Stable section identifiers correspond to v039 master guide anchors.
    case "$1" in
      ACCOUNT) ref='2.2 ACCOUNT — Kiosk account and identity (#phase-account); 2.3 Application checkout verification (#account-checkout)'; trouble='A2. Repository reported missing / permission denied (#trouble-repository)';;
      UPDATE) ref='2.4 UPDATE — System update and EEPROM (#phase-update)'; trouble='2.4 UPDATE — System update and EEPROM (#phase-update)';;
      UPDATE-REBOOT) ref='2.5 UPDATE-REBOOT — Verify update and reboot (#phase-update-reboot)'; trouble='2.4 UPDATE — System update and EEPROM (#phase-update)';;
      PREPARE) ref='3. PREPARE — System preparation (#phase-prepare)'; trouble='3. PREPARE — System preparation (#phase-prepare); A2. Repository reported missing / permission denied (#trouble-repository)';;
      SHINY-CHECK) ref='4. SHINY-CHECK — Manual Shiny and Firefox verification (#phase-shiny-check)'; trouble='A3. Shiny not HTTP-ready (#trouble-shiny)';;
      ACTIVATE) ref='5. ACTIVATE — System activation (#phase-activate)'; trouble='A3. Shiny not HTTP-ready (#trouble-shiny); A4. LightDM still logs into admin or verification fails (#trouble-lightdm); A6. OpenKiosk package reports GNOME warnings (#trouble-gnome)';;
      DESKTOP) ref='6. DESKTOP — Desktop and OpenKiosk configuration (#phase-desktop); 6.1 Wi-Fi recovery (#wifi-install)'; trouble='A4. LightDM still logs into admin or verification fails (#trouble-lightdm); A5. OpenKiosk still shows first-time setup (#trouble-browser)';;
      FINAL-REBOOT) ref='7.1 FINAL-REBOOT — First windowed kiosk startup (#phase-final-reboot)'; trouble='A3. Shiny not HTTP-ready (#trouble-shiny); A5. OpenKiosk still shows first-time setup (#trouble-browser)';;
      PROFILE-PATCH) ref='7.2 PROFILE-PATCH — OpenKiosk status-panel patch (#phase-profile-patch)'; trouble='7.2 PROFILE-PATCH — OpenKiosk status-panel patch (#phase-profile-patch)';;
      FULLSCREEN-REBOOT) ref='7.2.1 FULLSCREEN-REBOOT — Verify public startup (#phase-fullscreen-reboot)'; trouble='A5. OpenKiosk still shows first-time setup (#trouble-browser)';;
      ACCEPTANCE) ref='7.3 ACCEPTANCE — Final installation checks (#phase-acceptance)'; trouble='A7. Wrapper recovery (#trouble-wrapper)';;
      DONE) ref='7.3 ACCEPTANCE — Final installation checks (#phase-acceptance)'; trouble='8. Maintenance and configuration (#maintenance)';;
      *) die 'Unknown phase reference.';;
    esac
    printf 'Reference: Master Installation Guide v039 — %s\nGuide: installation/rpi5/documentation/MOTUS_KIOSK_RPi5_Installation_Guide_v039.md (Word edition also available)\nTroubleshooting: %s\nWrapper recovery: A7. Wrapper recovery (#trouble-wrapper)\n' "$ref" "$trouble"
}
heading(){
    printf '\n============================================================\n PHASE %s — %s\n============================================================\n' "$phase" "$1"
    guide "$phase"
    printf 'Started: %s\n' "$(date -Is)"
}
confirm(){
    local answer
    motus_prompt_separator
    IFS= read -r -p "$1 [Yes/No]: " answer || return 1
    case "${answer,,}" in yes|y) return 0;; *) return 1;; esac
}
wait_here(){ printf '\nCheckpoint not complete. No later phase will run.\n'; guide "$phase"; resume_hint; exit 0; }
verify_account(){
    [[ $(motus_installer_revision "$DIR") == "$revision" ]] &&
    motus_load_config && motus_require_kiosk_identity &&
    motus_check_install_revision "$DIR" &&
    motus_verify_credentials "$DIR" "$revision" &&
    [[ -r "$APP_DIR/global.R" && -x "$APP_DIR" ]] &&
    sudo -H -u "$KIOSK_USER" test -r "$APP_DIR/kiosks/DEFAULT/kiosk.cfg"
}
verify_handoff(){
    verify_account &&
    [[ $(motus_installer_revision "$INSTALLED") == "$revision" ]] &&
    [[ $(readlink -f /usr/local/bin/motus-install) == "$INSTALLED/Rpi5-Install.sh" ]] &&
    [[ -x /usr/local/bin/motus-install ]]
}
verify_binding(){
    verify_account || die 'Account, credential or revision check failed.'
    [[ $bound_user == "$KIOSK_USER" && $bound_uid == "$(id -u "$KIOSK_USER")" ]] ||
        die 'Recorded account UID/name differs; stop for review.'
}
port_free(){
    local listeners
    listeners=$(sudo ss -H -ltnp '( sport = :8081 )') && [[ -z $listeners ]]
}
verify_prepare(){
    [[ -f "$APP_DIR/startup.cfg" ]] &&
    sudo -H -u "$KIOSK_USER" test -r "$KIOSKS_DIR/$KIOSK_NAME/kiosk.cfg" &&
    sudo -H -u "$KIOSK_USER" test -w "$KIOSKS_DIR/$KIOSK_NAME/data/cache" &&
    sudo -H -u "$KIOSK_USER" test -w /opt/motus/R-library &&
    sudo -H -u admin test -w /opt/motus/R-library &&
    command -v Rscript >/dev/null && command -v rstudio >/dev/null &&
    { command -v firefox >/dev/null || command -v firefox-esr >/dev/null; }
}
verify_update(){
    sudo test -s "$BASE/system-update-boot-id" &&
    [[ $(sudo cat "$BASE/system-update-boot-id") == "$(boot)" ]]
}
verify_activate(){
    local pid uid http
    systemctl is-enabled --quiet motus-shiny.service &&
    systemctl is-active --quiet motus-shiny.service &&
    [[ $(systemctl show motus-shiny.service -p User --value) == "$KIOSK_USER" ]] &&
    pid=$(systemctl show motus-shiny.service -p MainPID --value) &&
    uid=$(ps -p "$pid" -o uid= | tr -d '[:space:]') &&
    [[ "$uid" == "$(id -u "$KIOSK_USER")" ]] &&
    http=$(curl -fsS --noproxy '*' --max-time 15 -o /dev/null -w '%{http_code}' http://127.0.0.1:8081/) &&
    [[ $http == 200 ]] &&
    motus_verify_lightdm "$KIOSK_USER"
}
verify_openkiosk_config(){
    local config="$DIR/../resources/Rpi5-OpenKiosk.cfg"
    if [[ $1 == windowed ]]; then
        motus_windowed_openkiosk_config "$config" | sudo cmp -s - /usr/lib/OpenKiosk/openkiosk.cfg
    else
        sudo cmp -s "$config" /usr/lib/OpenKiosk/openkiosk.cfg
    fi
}
verify_desktop(){
    verify_activate &&
    verify_openkiosk_config "${1:-fullscreen}" &&
    sudo cmp -s "$DIR/Rpi5-KioskAutostart.sh" /usr/local/lib/motus-kiosk/Rpi5-KioskAutostart.sh &&
    sudo test -f /etc/motus-kiosk/startup.conf &&
    sudo grep -q 'BEGIN MOTUS v020 desktop suppression' /etc/xdg/labwc/autostart
}
verify_windowed_desktop(){ verify_desktop windowed; }
verify_xdg(){
    local account home folder
    for account in admin "$KIOSK_USER"; do
        home=$(getent passwd "$account" | cut -d: -f6) || return 1
        [[ -n $home ]] || return 1
        for folder in Music Templates Pictures Videos Public; do
            if sudo -H -u "$account" test -e "$home/$folder" || sudo -H -u "$account" test -L "$home/$folder"; then
                printf 'Unexpected remaining folder: %s/%s\n' "$account" "$folder" >&2
                return 1
            fi
        done
        for folder in Desktop Documents Downloads Projects; do
            sudo -H -u "$account" test -d "$home/$folder" || {
                printf 'Expected directory missing: %s/%s\n' "$account" "$folder" >&2; return 1; }
        done
    done
}
offer_bootstrap_cleanup(){
    local admin_home checkout
    admin_home=$(getent passwd admin | cut -d: -f6) || return 0
    [[ $admin_home == /* && $admin_home != / ]] || return 0
    checkout=$admin_home/Projects/MOTUS_KIOSK_V7
    sudo -H -u admin test -d "$checkout" || return 0

    printf '\nOptional cleanup: %s\n' "$checkout"
    confirm 'Move the admin bootstrap checkout to Trash (default No)?' || return 0
    if ! sudo -H -u admin bash -s -- "$checkout" <<'CLEANUP'
set -euo pipefail
checkout=$1
skip(){ printf 'Cleanup skipped: %s\n' "$*"; exit 1; }
cd -- "$HOME"
[[ "$checkout" == "$HOME/Projects/MOTUS_KIOSK_V7" && -O "$checkout" &&
   ! -L "$HOME/Projects" && ! -L "$checkout" &&
   -d "$checkout/.git" && ! -L "$checkout/.git" ]] ||
    skip 'the checkout path or ownership could not be confirmed.'
[[ $(git -C "$checkout" rev-parse --show-toplevel) == "$checkout" &&
   $(git -C "$checkout" config --bool --get core.sparseCheckout) == true &&
   $(git -C "$checkout" sparse-checkout list) == installation/rpi5 &&
   $(git -C "$checkout" remote get-url origin) == https://github.com/rschramm9/MOTUS_KIOSK_V7.git ]] ||
    skip 'the directory does not match the expected sparse bootstrap checkout.'
changes=$(git -C "$checkout" status --porcelain --untracked-files=all --ignored) ||
    skip 'Git status could not be checked.'
[[ -z $changes ]] || skip 'the checkout contains changes, untracked files or ignored files.'
local_commits=$(git -C "$checkout" rev-list HEAD --all --not refs/remotes/origin/main) ||
    skip 'commits could not be compared with the saved origin/main.'
[[ -z $local_commits ]] || skip 'the checkout contains commits outside the saved origin/main.'
command -v gio >/dev/null || skip 'gio Trash support is unavailable.'
env -u XDG_DATA_HOME gio trash -- "$checkout" || skip 'the checkout could not be moved to Trash.'
printf 'Moved to admin Trash: %s\n' "$checkout"
CLEANUP
    then
        echo 'Installation is complete. See Master Installation Guide §7.4 for manual cleanup.'
    fi
}

# A successful child exit alone is insufficient; validate phase postconditions.
run_phase(){
    local check=$1 start_time rc
    shift
    start_time=$SECONDS
    state begin
    if MOTUS_INSTALL_COORDINATED=1 "$@" 9<&-; then
        if "$check"; then
            if [[ $phase == ACCOUNT ]]; then
                state advance "$KIOSK_USER" "$(id -u "$KIOSK_USER")"
            else
                state advance
            fi
            printf '\n%s complete at %s (%s seconds).\n' "$phase" "$(date -Is)" "$((SECONDS-start_time))"
        else
            state result 1
            guide "$phase"
            die 'Phase returned success but a required postcondition failed; review before proceeding.'
        fi
    else
        rc=$?
        state result "$rc"
        printf '\n%s stopped at %s (%s seconds; exit %s).\n' "$phase" "$(date -Is)" "$((SECONDS-start_time))" "$rc" >&2
        guide "$phase"
        if ((rc == 10)); then resume_hint; else echo 'Inspect original error. No automatic retry of a partially executed phase.' >&2; fi
        exit "$rc"
    fi
}
if [[ $mode == --status ]]; then
    get_state
    printf 'Approved revision: %s\nRecorded phase: %s\nRecorded status: %s\nLast result: %s\n' "$revision" "$phase" "$status" "$result"
    guide "$phase"
    if [[ $status != COMPLETE ]]; then resume_hint; fi
    exit 0
fi
[[ -t 0 ]] || die 'Use an interactive terminal.'
command -v flock >/dev/null || die "flock is required."
state lock-init
# Read-only descriptor on root-owned lock; exclusive flock held for this invocation.
exec 9<"$BASE/installer.lock"
flock -n 9 || die 'Another installer invocation is running.'
if [[ $mode == start ]]; then
    if sudo test -e "$BASE/install-progress.json" || sudo test -L "$BASE/install-progress.json"; then
        echo 'Progress already exists. Use --status and --resume, not a new installation.'
        resume_hint; exit 1
    fi
    for path in /etc/motus-kiosk/install.conf /etc/systemd/system/motus-shiny.service "$BASE/system-update-boot-id" "$BASE/credentials.json" /opt/motus/R-library; do
        if sudo test -e "$path" || sudo test -L "$path"; then die "Existing installation artifact: $path. Fresh SD only."; fi
    done
    echo 'Fresh dedicated SD card only.'
    confirm 'Have you backed up any needed files on this SD card?' || exit 10
    state init
fi
while :; do
    get_state
    if [[ $status == COMPLETE ]]; then
        echo 'Installation completion previously recorded. No installation actions performed.'
        exit 0
    fi
    if [[ $DIR == "$INSTALLED" ]]; then
        [[ $phase != ACCOUNT ]] || die 'Account handoff is incomplete. Review progress from the bootstrap directory.'
        verify_binding
    elif [[ $phase != ACCOUNT ]]; then
        resume_hint
        exit 0
    fi
    case "$status" in
      RUNNING|FAILED) guide "$phase"; die "Recorded phase $phase is $status. Inspect original output and master guide; no blind retry. For this development version use a fresh SD if phase completion cannot be established.";;
      CANCELLED) confirm "Previous $phase was cancelled. Retry the phase?" || exit 10;;
    esac
    case "$phase" in
      ACCOUNT)
        heading 'Kiosk account and identity'
        run_phase verify_handoff bash "$DIR/Rpi5-SetupKioskAccount.sh"
        get_state
        echo 'Account handoff complete. The admin sparse checkout can now be retired.'
        resume_hint
        exit 0;;
      UPDATE)
        heading 'System update and EEPROM'
        run_phase verify_update bash "$DIR/Rpi5-InstallSystem.sh" update
        echo 'Reboot deliberately after resolving any warnings: sudo reboot'
        resume_hint; exit 0;;
      UPDATE-REBOOT)
        heading 'Verify system update and reboot'
        [[ $recorded_boot != "$(boot)" ]] || { echo 'Run sudo reboot first.'; wait_here; }
        [[ $(sudo cat "$BASE/system-update-boot-id") == "$recorded_boot" ]] || die "System update marker differs from recorded boot."
        uname -a
        sudo rpi-eeprom-update
        systemctl --failed
        apt list --upgradable
        confirm 'Have you verified the updates, EEPROM, failed units and on-screen keyboard/input behavior on the admin desktop?' || wait_here
        state advance;;
      PREPARE)
        heading 'System preparation'
        echo 'Estimated duration: about 18 minutes (actual time varies).'
        run_phase verify_prepare bash "$DIR/Rpi5-InstallSystem.sh" prepare
        echo 'Perform the manual Shiny and Firefox checks in the master guide v039 §4 SHINY-CHECK.'
        resume_hint; exit 0;;
      SHINY-CHECK)
        heading 'Manual Shiny and Firefox verification'
        verify_prepare || die 'Prepared system prerequisites no longer pass.'
        confirm 'Did the actual kiosk UI load in Firefox, have you tested navigation, recorded any remote-data limitations, and stopped manual Shiny?' || wait_here
        port_free || { echo 'Port 8081 is occupied or cannot be checked; stop manual Shiny first.'; wait_here; }
        state advance;;
      ACTIVATE)
        heading 'System activation'
        run_phase verify_activate bash "$DIR/Rpi5-InstallSystem.sh" activate;;
      DESKTOP)
        heading 'Desktop and OpenKiosk configuration'
        [[ $recorded_boot == "$(boot)" ]] || die 'Unexpected reboot after activation; inspect current graphical/service state before continuing.'
        echo 'Warning: fresh-card cleanup removes five unused home directories and contents for both accounts.'
        confirm 'Proceed with desktop configuration and directory cleanup?' || { resume_hint; exit 10; }
        run_phase verify_windowed_desktop bash "$DIR/Rpi5-InstallDesktop.sh"
        echo 'Reboot deliberately: sudo reboot'
        resume_hint; exit 0;;
      FINAL-REBOOT)
        heading 'Verify first windowed kiosk startup'
        [[ $recorded_boot != "$(boot)" ]] || { echo 'Run sudo reboot first.'; wait_here; }
        verify_desktop windowed || die 'Post-reboot desktop or service verification failed.'
        confirm 'Did OpenKiosk start in a window, load the kiosk, and leave the desktop panel accessible?' || wait_here
        state advance
        echo 'Use the authorized browser exit, change factory browser password before public deployment, and run the status-panel patch as the kiosk account.'
        printf '  cd ~/Projects/MOTUS_KIOSK_V7\n  bash installation/rpi5/scripts/Rpi5-PatchOpenKioskStatusPanel.sh\n'
        echo 'Relaunch OpenKiosk and verify the overlay is gone.'
        resume_hint; exit 0;;
      PROFILE-PATCH)
        heading 'OpenKiosk profile patch and relaunch'
        if ! verify_desktop windowed && ! verify_desktop; then die 'Service or desktop prerequisite failed.'; fi
        confirm 'Did you run the patch as the configured kiosk account after authenticated exit, relaunch OpenKiosk and visually verify the overlay is hidden?' || wait_here
        # This non-privileged verification uses the revision-checked kiosk checkout.
        sudo -H -u "$KIOSK_USER" bash "$APP_DIR/installation/rpi5/scripts/Rpi5-PatchOpenKioskStatusPanel.sh" --verify || wait_here
        motus_install_openkiosk_config "$DIR/../resources/Rpi5-OpenKiosk.cfg" fullscreen || die 'Could not install fullscreen preferences.'
        verify_openkiosk_config fullscreen || die 'Fullscreen preferences verification failed.'
        state advance
        echo 'Fullscreen is now configured. Run sudo reboot, observe public startup, then exit OpenKiosk with Shift+F9 and run motus-install --resume.'
        exit 0;;
      FULLSCREEN-REBOOT)
        heading 'Verify public fullscreen startup'
        [[ $recorded_boot != "$(boot)" ]] || { echo 'Run sudo reboot first.'; wait_here; }
        verify_desktop || die 'Fullscreen configuration or service verification failed.'
        confirm 'Did you observe the startup splash, fullscreen kiosk without a desktop flash, and a successful authenticated exit?' || wait_here
        state advance;;
      ACCEPTANCE)
        heading 'Final installation checks'
        verify_desktop && verify_prepare && verify_xdg || die 'Final automatic check failed; consult master guide.'
        systemctl --failed
        confirm 'Have you completed the master guide acceptance checklist (both accounts, Firefox/RStudio, sudo, XDG, security, inactivity, network/watchdog and administrative recovery), and recorded any outstanding coverage?' || wait_here
        state advance
        echo 'Installation checklist complete. Optional cleanup is in Master Installation Guide §7.4.'
        offer_bootstrap_cleanup
        exit 0;;
      *) die 'Unexpected phase.';;
    esac
done
