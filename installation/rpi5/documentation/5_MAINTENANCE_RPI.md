# MOTUS_KIOSK_V7 — Raspberry Pi 5 maintenance and recovery

> Existing installations may still use the previous checkout directory. Run `systemctl show motus-shiny.service -p WorkingDirectory --value` to find the live checkout. Use that path in maintenance commands and the kiosk crontab until the installation is migrated.

**Runtime baseline v024/v025 development candidate — 28 December 2026.** This is the platform-specific operational reference for a successfully installed Pi. The new wrapper does not change the qualified runtime design. Use the [quick-start](2_INSTALLATION_QUICKSTART_RPI.md) and [master installation guide v039](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) for fresh installation. Never rerun fresh-install phases to perform routine maintenance.

Use authorized admin SSH or the password-protected kiosk maintenance desktop. Keep both password-protected maintenance accounts protected. See the [shared maintenance guide](../../../documentation/5_TIPS_TRICKS_MAINTENANCE.md) and [shared kiosk security](../../../documentation/4_KIOSK_SECURITY.md) for cross-platform procedures.

## 1. Shiny start, stop, restart and desktop launchers

### Shiny server administration — stop, restart, and forced recovery

Run these commands in a terminal as the configured kiosk account (enter that account's sudo password) or as `admin`:

```bash
# Gracefully shut down the Shiny server; it remains stopped until explicitly started.
sudo systemctl stop motus-shiny.service

# Start the server after it has been stopped.
sudo systemctl start motus-shiny.service

# Gracefully stop and restart the service in one operation.
sudo systemctl restart motus-shiny.service

# Inspect the service and recent errors.
systemctl is-active motus-shiny.service
sudo systemctl status motus-shiny.service --no-pager -l
sudo journalctl -u motus-shiny.service -n 50 --no-pager
```

**Force-kill only for a stuck service:**

```bash
sudo systemctl kill --signal=SIGKILL motus-shiny.service
```

`Restart=always` in the service unit means systemd will normally launch the service again following an unexpected kill. **Force-kill is not the way to leave the server shut down**; use `systemctl stop` for that. Force-killing can interrupt cache writes and Shiny sessions. Restarting or stopping Shiny interrupts active kiosk sessions. The v023 supervisor detects a changed Shiny invocation or persistent HTTP failure and relaunches OpenKiosk after HTTP readiness returns.

### Desktop launchers — Stop Server and Restart Server

The desktop installer creates two shortcuts on **both** the configured kiosk account and `admin` desktops:

- **MOTUS_KIOSK_V7 Stop Server** — gracefully stops `motus-shiny.service` and leaves it stopped
- **MOTUS_KIOSK_V7 Restart Server** — restarts the service and waits for the application to respond on port 8081

Each account has a helper at `~/.local/bin/Rpi5-ShinyControl.sh`. The shortcuts open a visible terminal and use the current account's normal **sudo authentication** (cached credentials may avoid a second prompt), report success or failure, and keep the window open until Enter is pressed. An existing shortcut is backed up once with `.pre-motus.bak`. The existing RStudio desktop shortcut remains unchanged. After Restart Server succeeds, it verifies the service is active and displays **“The service has restarted. You may need to refresh your browser.”** It then checks for an HTTP response on port 8081. If Firefox has not reconnected, refresh it manually; a stale Shiny session can remain grey after the server returns. Supervised OpenKiosk detects service changes or sustained HTTP failure and recovers automatically; a brief outage may still require the normal inactivity reset or manual refresh.

The launchers control **only the Shiny server**; if OpenKiosk is running under the supervisor, it responds independently to the service change. To shut down the entire Pi use `sudo poweroff` from a terminal instead.

## 2. Logging and application/installer updates

The system script creates `/etc/systemd/journald.conf.d/90-motus-logging.conf` with:

```ini
[Journal]
Storage=persistent
Compress=yes
SystemMaxUse=100M
SystemMaxFileSize=10M
MaxRetentionSec=30day
```

```bash
systemd-analyze cat-config systemd/journald.conf
systemctl is-active systemd-journald
sudo journalctl --disk-usage
sudo journalctl -u motus-shiny.service -n 100 --no-pager
sudo journalctl --list-boots
```

Confirm the drop-in appears in `cat-config`, logs are stored beneath `/var/log/journal`, and log history remains after later boots (subject to retention). The 100 MB limit is a ceiling, not an expected used amount. No R application logging redesign or custom log rotation is included.

To inspect/restart Shiny:

```bash
sudo systemctl status motus-shiny.service --no-pager -l
sudo journalctl -u motus-shiny.service -n 100 --no-pager
sudo systemctl restart motus-shiny.service
```

For routine application updates after qualification, first ensure any local changes are backed up or committed; run Git as the project owner. Reload account variables if this is a new terminal. Use fast-forward-only pulls; review changes before restarting Shiny. Do not pull during an installation.

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config && \
sudo -H -u "$KIOSK_USER" git -C "$APP_DIR" pull --ff-only && \
sudo systemctl restart motus-shiny.service
```

A Git pull updates the kiosk application checkout. For system configuration, use the relevant maintenance procedure below. The installed `motus-install` launcher is for fresh installation and recorded status.

**Backups/recovery:** The system script saves selected original configuration files as `.pre-motus.bak`. The desktop script preserves `/usr/lib/OpenKiosk/openkiosk.cfg.original`, `/etc/lightdm/lightdm.conf.backup`, the Labwc autostart `.bak` and PCManFM `.pre-motus.bak` (when their originals existed). Before restoring, inspect the specific file and do not blindly overwrite later user edits.

<a id="runtime-supervisor"></a>
## 3. Startup supervisor and browser recovery

The kiosk account starts Labwc without PCManFM desktop icons or the wf-panel-pi taskbar; other accounts retain their normal desktop. System autostart retains kanshi and XDG startup. Three validated 1920 × 1080 PNGs are installed under `/usr/local/lib/motus-kiosk/splash/` (root:root, mode 644). The root-owned executable supervisor is installed at `/usr/local/lib/motus-kiosk/Rpi5-KioskAutostart.sh` (mode 755). The kiosk's Labwc autostart contains only the managed launcher wrapper invoking that supervisor in the background. The prepare phase installs swaybg; no Python image library is required at runtime. The initial splash remains behind the browser. A short black interval during rendering is possible.

The supervisor waits for a successful HTTP 200 from `http://127.0.0.1:8081/` before launching OpenKiosk, including after abnormal browser termination. It checks only local Shiny, not Motus.org. It continues retrying indefinitely, using elapsed time and changing splash only when needed. During browser operation, 15 consecutive HTTP failures or a change in the Shiny service InvocationID initiate automatic browser recovery. A runtime flock prevents duplicate supervisors. It logs transitions to journald (`motus-openkiosk`). A successful HTTP response is readiness evidence, not a full application health check.

### Administrator timing configuration

The desktop installer creates root-owned `/etc/motus-kiosk/startup.conf` (mode 644) if absent; existing administrator settings are retained. Edit using `sudoedit /etc/motus-kiosk/startup.conf` and reboot deliberately to apply. Numeric values are integers 1–3600, without spaces or leading zeros; the failure count is a count rather than seconds. MonitorShinyInvocationID accepts true or false. Unknown keys are ignored; invalid recognized values are logged and retain their default (or earlier valid entry). Missing file uses defaults; conflicting message thresholds reset both to defaults. Keep extended threshold below out-of-service threshold.

| Setting | Production default | Development test |
|--------------------------------------|---------------:|---------------:|
| HttpCheckIntervalSec | 3 | 2 |
| HttpTimeoutSec | 3 | 2 |
| ExtendedLoadingThresholdSec | 30 | 10 |
| OutOfServiceThresholdSec | 120 | 40 |
| BrowserRestartDelaySec | 5 | 5 |
| ConsecutiveHttpFailures | 15 | 15 |
| MonitorShinyInvocationID | true | true |
| BrowserTerminationTimeoutSec | 10 | 10 |

The 15-failure threshold tolerates transient busy Shiny requests; a complete local stop triggered recovery after 47 seconds in the controlled test. Timed-out requests can take longer (roughly 45–90 seconds total). The check interval is the sleep between failed requests; request duration can add to it. A successful HTTP check takes precedence over a splash threshold. The display starts with `MotusKioskLoading.png` (Loading...), changes to `MotusKioskConnecting.png` (Attempting to connect...), and finally `MotusKioskUnavailable.png` (Temporarily out of service; notify staff; automatic connection attempts continuing). The last screen persists until local readiness. No service restart or reboot is triggered by the supervisor.

Fresh installation only: the desktop installer accepts stock system autostart and an empty/simple direct-launch kiosk autostart or its own unchanged configuration. It refuses unexpected custom kiosk autostart configurations; it installs the validated root-owned runtime and artwork from the trusted checkout. Original backups use `autostart.pre-motus-v020` (the existing desktop suppression mechanism is retained). On failure do not reboot until reviewed; installation is not transactional.

### Qualification and recovery checks

After boot, verify the splash and normal application, with no desktop icons or panel. From admin SSH:

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
sudo journalctl -b -t motus-openkiosk --no-pager
pgrep -a -u "$KIOSK_USER" -x swaybg
pgrep -a -u "$KIOSK_USER" -x OpenKiosk
systemctl show motus-shiny.service -p MainPID -p ActiveState -p NRestarts
```

On a controlled test kiosk, use the development values above and reboot with Shiny disabled (`sudo systemctl disable --now motus-shiny.service`). Observe all three screens. Restore normal boot and start Shiny with `sudo systemctl enable --now motus-shiny.service`; verify HTTP 200 precedes automatic browser launch. Confirm `systemctl is-enabled motus-shiny.service` returns enabled. Identify the main browser PID and send `sudo kill -TERM PID`, then repeat with `sudo kill -KILL PID` using the new PID. Expect exit statuses 143 and 137, five-second delay, HTTP readiness check and automatic launch. Shiny PID should remain unchanged during browser-only tests; splash PID can change when the image changes. Verify F9 authenticated exit restores the desktop, removes the splash and does not relaunch the browser; verify admin desktop, security and manual relaunch. Test missing configuration and invalid values on a controlled kiosk; restore production values afterward.

For a runtime Shiny interruption, stop the service with `sudo systemctl stop motus-shiny.service` while the supervised kiosk is running, then start it with `sudo systemctl start motus-shiny.service`. Expect the connecting splash, browser termination, readiness wait and automatic browser relaunch. Firefox (manual diagnostics) is not supervised: it may show a grey page after Shiny stops, and requires manual refresh after restart. Existing systemd Restart=always / RestartSec=10 handles unexpected process exits, not deliberate stops or hangs. No separate recovery server, port 8082, redirect changes, proxy or automatic reboot is installed. The browser-native error page can still appear in exceptional cases.

For rollback, inspect the original `autostart.pre-motus-v020` backups in `/etc/xdg/labwc/` and the kiosk user's `.config/labwc/`; restore only reviewed backups with `sudo cp -a`. If no prior kiosk file existed, inspect and remove only the newly installed kiosk autostart or restore direct `/bin/OpenKiosk &`. Check shell syntax before rebooting. A zero exit indicates normal termination, not proof of authentication. Manually relaunched browsers are not supervised. HTTP unavailability triggers browser recovery but does not restart Shiny. A browser hang or application failure that still returns HTTP 200 is not independently detected. SSH remains the administrative recovery path.

<a id="wifi-recovery"></a>
## 4. Wi-Fi recovery and site relocation

The desktop installer applies the validated Wi-Fi power-saving policy and installs the recovery watchdog after desktop security. It disables Wi-Fi power saving by default for continuously AC-powered kiosks. NetworkManager applies the policy on the next activation or reboot. It is not necessary to disable IPv6, change DNS servers, pin a BSSID or restart NetworkManager.

If the Pi is connected by Wi-Fi during installation, the installer automatically selects the active wlan0 profile UUID, records it in the root-owned `/etc/motus-kiosk/wifi-recovery.conf` and enables the watchdog. For Ethernet-only installations the runtime is installed but the timer is not enabled. To configure Wi-Fi after installation, connect to the intended network and use the procedure below.

<a id="configure-the-watchdog-from-the-kiosk-checkout"></a>
### Configure the watchdog from the kiosk checkout

Run these commands from a local or SSH terminal as either maintenance account. List the saved profiles and confirm the UUID of the active Wi-Fi connection:

```bash
nmcli -f NAME,UUID,TYPE,AUTOCONNECT connection show
nmcli -g GENERAL.CON-UUID device show wlan0
```

Use the UUID of the intended saved Wi-Fi profile. The helper checks the profile type, interface binding and autoconnect setting. It uses the saved credentials for unattended reconnection.

Export the five required files from the kiosk account's committed checkout into a private admin-owned directory. The systemd service, timer and watchdog will run with root privileges, so review all five exported files against the approved GitHub revision before running the configuration script.

```bash
(
    set -e
    source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
    motus_load_config
    # Read the live checkout path so this also works on older installations.
    checkout=$(systemctl show motus-shiny.service -p WorkingDirectory --value)
    test -n "$checkout"
    prefix=installation/rpi5
    stage=$(mktemp -d "$HOME/motus-wifi.XXXXXXXX")
    mkdir "$stage/scripts" "$stage/resources"

    revision=$(sudo -H -u "$KIOSK_USER" git -C "$checkout" rev-parse --verify HEAD)
    for file in scripts/Rpi5-ConfigureWifiRecovery.sh scripts/MotusWifiRecovery.sh \
        resources/motus-wifi-recovery.service resources/motus-wifi-recovery.timer \
        resources/99-motus-wifi-powersave.conf; do
        sudo -H -u "$KIOSK_USER" git -C "$checkout" show "$revision:$prefix/$file" \
            > "$stage/$file"
    done
    printf 'Review revision %s and files in %s\n' "$revision" "$stage"
)
```

After review, substitute the printed directory and the confirmed profile UUID and run:

```bash
WIFI_STAGE='/home/admin/motus-wifi.REPLACE_ME'
WIFI_UUID='REPLACE_WITH_PROFILE_UUID'
sudo bash "$WIFI_STAGE/scripts/Rpi5-ConfigureWifiRecovery.sh" --profile "$WIFI_UUID"
```

Expect `PASS: Wi-Fi recovery configured`. The helper installs the recovery components, records the selected UUID and enables and starts the timer. The admin-owned staging directory is temporary and can be removed after verification.

The watchdog is a root-owned oneshot service, `motus-wifi-recovery.service`, run by `motus-wifi-recovery.timer` 60 seconds after boot and 30 seconds after each completion. It retries the saved profile with a 30-second connection timeout only when wlan0 is disconnected (state 30), NetworkManager is active, the radio is enabled, and device/profile autoconnect is enabled. It leaves healthy or connecting interfaces alone and respects administrative disconnection. It does not change routing, DNS, profiles or Shiny. It does not detect a link that remains associated but has broken DNS or upstream connectivity.

After reboot, verify on a Wi-Fi installation:

```bash
iw dev wlan0 get power_save
nmcli device status
systemctl is-enabled motus-wifi-recovery.timer
systemctl is-active motus-wifi-recovery.timer
systemctl list-timers --all motus-wifi-recovery.timer
sudo journalctl -b -t motus-wifi-recovery --no-pager
systemctl --failed
```

Expect power save off, connected WLAN, enabled/active timer, and no failed units. Healthy checks are silent. For a controlled recovery test, use an Ethernet SSH session or local admin terminal; confirm the timer is active and the Wi-Fi profile UUID is correct. Run `sudo nmcli connection down uuid UUID` (substitute the actual UUID). Wait up to 70 seconds and check the journal and link. Expect reconnection without touching the kiosk UI. Do not use `nmcli device disconnect` for this test: it disables device autoconnect and the watchdog intentionally respects that choice. Confirm actual Motus data and local UI recovery as well.

To suspend recovery for maintenance, use `sudo systemctl stop motus-wifi-recovery.timer motus-wifi-recovery.service`; resume with `sudo systemctl start motus-wifi-recovery.timer`. To disable permanently use `sudo systemctl disable --now motus-wifi-recovery.timer` and stop the oneshot service if active. Do not stop NetworkManager. For intentional radio-off operation the watchdog is harmless. Review the final soak record for the known DNS limitation.

### Moving a configured kiosk to another Wi-Fi network

A kiosk can be fully installed and tested using the installer's home or office Wi-Fi, then moved to a different facility without reinstalling Raspberry Pi OS, MOTUS_KIOSK_V7 or OpenKiosk. NetworkManager stores the wireless connection profiles and credentials. The MOTUS Wi-Fi recovery watchdog remembers one profile UUID in `/etc/motus-kiosk/wifi-recovery.conf`. It will not automatically change that UUID when a different SSID is selected.

At a new location, connect to the intended network and reconfigure the watchdog. Use a local terminal logged in as `admin`, or an SSH session over temporary Ethernet, rather than SSH over the Wi-Fi connection being changed. Exit OpenKiosk through its authorized administrative exit as needed.

#### 1. Pause recovery during the network change

```bash
sudo systemctl stop motus-wifi-recovery.timer motus-wifi-recovery.service
```

This prevents the watchdog from trying to restore the old Wi-Fi profile during the move. It does not stop NetworkManager or Shiny.

#### 2. Connect to the destination Wi-Fi

For a typical password-protected personal Wi-Fi network, replace NEW_SSID with the destination network name. Keep the quotation marks, particularly if the SSID contains spaces.

```bash
sudo nmcli radio wifi on
sudo nmcli --ask device wifi connect "NEW_SSID" ifname wlan0
nmcli device status
iw dev wlan0 link
```

If the radio was just enabled, wait for wlan0 to become available before retrying the connection command. Enter the password when prompted; do not put it in a command or save it in kiosk configuration files. Expect wlan0 to be connected to the destination SSID. For enterprise Wi-Fi, captive portals or other special authentication, obtain the site's network administrator's instructions. Configure a saved, system-available profile with credentials that support unattended reconnection. Do not continue if this connection step fails.

#### 3. Enable unattended connection and rebind the watchdog

Confirm the active wireless profile UUID:

```bash
WIFI_UUID=$(nmcli -g GENERAL.CON-UUID device show wlan0)
echo "$WIFI_UUID"
```

The result must be a nonempty UUID, not '--'. After confirming it belongs to the destination network, run:

```bash
sudo nmcli connection modify uuid "$WIFI_UUID" \
    connection.autoconnect yes \
    connection.autoconnect-retries 0
```

Follow [Configure the watchdog from the kiosk checkout](#configure-the-watchdog-from-the-kiosk-checkout) using the confirmed destination UUID. Expect `PASS: Wi-Fi recovery configured`.

The original Wi-Fi profile can remain saved for future use. If it should no longer be used, review the saved profiles and disable autoconnect for that specific old profile after the new connection has been verified. Before handing a kiosk to another organization, remove private credentials from the installer network using the appropriate NetworkManager or Netplan configuration procedure; do not remove the new profile.

#### 4. Verify after reboot

```bash
sudo reboot
```

After the kiosk has automatically started, use a local admin terminal or reconnect by SSH using its new address or hostname.

```bash
nmcli device status
iw dev wlan0 link
iw dev wlan0 get power_save
nmcli -g GENERAL.CON-UUID device show wlan0
cat /etc/motus-kiosk/wifi-recovery.conf
systemctl is-enabled motus-wifi-recovery.timer
systemctl is-active motus-wifi-recovery.timer
systemctl --failed
```

Acceptance criteria:

- wlan0 connects to the intended destination network without asking for the Wi-Fi password.
- Power save is off; the current profile UUID matches WIFI_PROFILE_UUID in the recovery configuration.
- The watchdog timer is enabled and active; there are no failed services.
- MOTUS_KIOSK_V7 starts automatically and displays data from motus.org when the remote service is available.

For a controlled disconnection/recovery test, follow the test in Section 4 from a local admin terminal or Ethernet session. Do not disconnect the interface with 'nmcli device disconnect', which intentionally disables device autoconnect.

If the new connection cannot be established, keep recovery suspended while diagnosing the network. Do not restart the old watchdog configuration unintentionally. If deploying permanently on Ethernet instead, run `sudo systemctl disable --now motus-wifi-recovery.timer` followed by `sudo systemctl stop motus-wifi-recovery.service`; the wired connection does not require this Wi-Fi watchdog.

**Qualification note:** This procedure uses the existing v023 helper and its explicit-profile selection path, which passed local fixture tests. A physical relocation between two different SSIDs remains to be verified. No installer script changes are required.

## 5. Avahi hostname discovery

The prepare phase backs up `/etc/avahi/avahi-daemon.conf` once as `.pre-motus.bak`, sets these options in their respective sections, and restarts Avahi:

```ini
[server]
use-ipv4=yes
use-ipv6=no
[publish]
publish-aaaa-on-ipv4=no
```

Both Ethernet and Wi-Fi remain enabled; normal OS IPv6 is not disabled. On motus4, the previous configuration advertised `motus4-2.local` after a boot-time conflict while network addresses were changing. The modified configuration restored `motus4.local` and passed subsequent reboot checks. The precise cause is not proven. Before and after reboot, check from the Mac (`HOSTNAME` is a placeholder):

```bash
ping -c 4 HOSTNAME.local
ssh admin@HOSTNAME.local
```

On the Pi:

```bash
systemctl status avahi-daemon --no-pager
sudo journalctl -u avahi-daemon -b --no-pager
grep -E '^(use-ipv4|use-ipv6|publish-aaaa-on-ipv4)=' /etc/avahi/avahi-daemon.conf
ip -br addr
```

Repeat with both interfaces, Ethernet only and Wi-Fi only as practical, using a local terminal when disconnecting the SSH interface. If hostname resolution fails, use the IPv4 address and inspect the journal. No automatic hostname recovery service is installed.

## 6. Shiny identity and kiosk ownership

Shiny starts at boot as the configured kiosk user and actual primary group with HOME set to its resolved home; the root-managed service still binds only to 127.0.0.1:8081. The shared R library is accessible for both trusted maintenance users through motus-r; run R package management as an unprivileged account. Run manual R/Shiny tests as the configured kiosk account too. The initial prepare/activate workflow validates the configured kiosk name and administrator contact; after successful installation, the operator can import whole or partial kiosks as the configured kiosk account and edit `startup.cfg` to select another kiosk or a different accessible directory. Files and all parent directories must be accessible to the configured kiosk account; writable cache directories are required. A mounted filesystem may impose its own permissions. Do not run routine Shiny or kiosk imports as root/admin. Admin retains the existing home ACLs for maintenance, and can use sudo where imported permissions limit those ACLs. Avoid broad chmod or chown of the entire home.

For a fresh-card installation, no legacy ownership migration is expected. On an existing deployment only, stop Shiny, inspect admin-owned cache files, and transfer ownership of confirmed legacy application files before running the service under the new identity. Example for the default kiosk root (review paths first):

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
sudo systemctl stop motus-shiny.service
sudo find "$KIOSKS_DIR" -user admin -ls
# Only after confirming these files should belong to the configured kiosk account:
sudo find "$KIOSKS_DIR" -user admin \
    -exec chown -h "$KIOSK_USER:$KIOSK_GROUP" {} +
```

This is a migration example, not an automatic installer action. For an existing deployment, also update the unit's User, Group and HOME, reload systemd, and start the service; do not rerun prepare just to migrate an existing installation.

## 7. Optional background jobs

<a id="buildcache-wrapper"></a>
### BuildCache wrapper (v1.3)

The installer does not create a cron job. Run the job as the kiosk project owner, not admin or root. Nine consecutive unattended runs passed 19–27 December 2026.

Run the Git-tracked wrapper from the kiosk-owned application checkout as the configured kiosk account. It derives the project root three directories above its own location and invokes the unchanged `code/modules/BuildCache.R`. As admin (load account variables in this terminal):

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
sudo -H -u "$KIOSK_USER" bash "$APP_DIR/installation/rpi5/scripts/Rpi5-BuildCache.sh"
journalctl -t motus-buildcache --no-pager
```

It uses the shared R library, logs via systemd-cat, and prevents overlapping wrapper instances (not independent Shiny cache operations). No schedule is installed. Update existing scheduled commands to the new path explicitly.

### Optional soak test diagnostics (qualification only)

As `admin` from the trusted admin Git installer directory:

```bash
cd "$HOME/Projects/MOTUS_KIOSK_V7/installation/rpi5/scripts" && \
bash soaktest/Rpi5-InstallSoakTest.sh
```

This installs a fixed root-owned, no-argument diagnostic helper and a narrow sudoers entry; it validates sudoers and tests with cached credentials invalidated. Cache measurements execute as the configured kiosk account rather than root. Reports remain under `/home/admin/soaktest/`. No cron job is enabled by installation. Verify that all diagnostic sections appear and that privileged collection reports PASS. To begin a new qualification test, use `crontab -e` as admin and add exactly one entry:

```cron
0 17 * * * /home/admin/soaktest/Rpi5-SoakTest.sh >> /home/admin/soaktest/motus-soak-cron.log 2>&1
```

Test a near-term run after logout and `sudo -K`, restore 17:00, and inspect the report for failures. Remove that entry at test completion, preserving unrelated entries. The snapshot exit code reflects privileged collection and report-writing status, not every health check: inspect HTTP/service state and other results independently.

## 8. Desktop security and physical maintenance


The desktop installer invokes `Rpi5-SecureKioskDesktop.sh --apply` before reboot. The activate phase masks sleep, suspend, hibernate, hybrid-sleep and suspend-then-hibernate targets. Do not apply GNOME policies to Labwc. Keep the Pi and power/USB ports in a locked, ventilated cabinet; only the touchscreen is available to visitors. Use password-protected admin exit and SSH for authorized maintenance. The script preserves v002 system-wide keyboard restrictions, removes the kiosk account's netman panel plugin, and sets unlimited automatic retries on autoconnect-enabled Wi-Fi profiles. It preserves the administrator panel, Ethernet settings, existing credentials and disabled autoconnect profiles. It does not automatically reboot or restart NetworkManager. The baseline backup directory is `/var/backups/motus-kiosk-security/v001`; review individual backups rather than blindly restoring them.

Run security administration from the trusted admin-owned Git installer directory:

```bash
cd "$HOME/Projects/MOTUS_KIOSK_V7/installation/rpi5/scripts"
sudo bash Rpi5-SecureKioskDesktop.sh --audit
sudo bash Rpi5-SecureKioskDesktop.sh --status
```

If changes are needed, verify Ethernet or SSH recovery, run `sudo bash Rpi5-SecureKioskDesktop.sh --apply`, and deliberately reboot. Confirm second application makes no configuration changes. For new Wi-Fi profiles rerun the configuration. Unlimited retries do not guarantee recovery from all authentication failures.

See the master [acceptance checklist](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-acceptance) and [shared security](../../../documentation/4_KIOSK_SECURITY.md) before public deployment.
