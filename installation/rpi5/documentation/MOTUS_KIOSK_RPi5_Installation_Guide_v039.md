# MOTUS_KIOSK_V7 — Raspberry Pi 5 Master Installation Guide v039

**Installer v025 development candidate, 28 December 2026**

Raspberry Pi OS 64-bit (Debian 13 / Trixie), ARM64, Labwc/Wayland.

Use this guide for fresh-card installation and troubleshooting. The [quick-start](2_INSTALLATION_QUICKSTART_RPI.md) is the primary command sequence; this guide explains each step and its acceptance checks. Begin with [Raspberry Pi OS preparation](1_RPI_START_HERE.md). Keep the accepted working SD card and evidence physically separate. Do not run these phases on a production kiosk.

**Qualification status:** v023 fresh-card acceptance and the nine-day runtime soak passed with qualifications. v024 integrated the manually verified XDG cleanup fix; the targeted v024 fresh-card verification has not been reported here. v025 changes the installation workflow (D01/D05) and documentation (D02–D04); runtime defaults are preserved. Local fixture results are not physical v025 qualification. Review OpenKiosk 115.20.0 lifecycle/security before public deployment. No release tag is authorized by this guide.

## Navigation

| Installer phase | Master guide section |
| --- | --- |
| BOOTSTRAP | [2.1 — Trusted installer checkout](#phase-bootstrap) |
| ACCOUNT | [2.2 — Kiosk account and identity](#phase-account), [2.3 — Application checkout](#account-checkout) |
| UPDATE | [2.4 — System update and EEPROM](#phase-update) |
| UPDATE-REBOOT | [2.5 — Verify update and reboot](#phase-update-reboot) |
| PREPARE | [3 — System preparation](#phase-prepare) |
| SHINY-CHECK | [4 — Manual Shiny and Firefox verification](#phase-shiny-check) |
| ACTIVATE | [5 — System activation](#phase-activate) |
| DESKTOP | [6 — Desktop and OpenKiosk configuration](#phase-desktop) |
| FINAL-REBOOT | [7.1 — First windowed kiosk startup](#phase-final-reboot) |
| PROFILE-PATCH | [7.2 — OpenKiosk status-panel patch](#phase-profile-patch) |
| FULLSCREEN-REBOOT | [7.2.1 — Verify public startup](#phase-fullscreen-reboot) |
| ACCEPTANCE | [7.3 — Final installation checks](#phase-acceptance) |

[Troubleshooting and wrapper recovery](#trouble-wrapper) · [Maintenance](#maintenance) · [Qualification records](#qualification-records)

## 1. Architecture and installation components

| Component | Configuration |
|---|---|
| Installer account | `admin` (password and sudo privileges) |
| Dedicated graphical kiosk account | Configured account (default `MOTUS_USER`; case-sensitive) |
| Trusted installer checkout | `~/Projects/MOTUS_KIOSK_V7/installation/rpi5/scripts/` as `admin` (sparse Git checkout) |
| Project checkout | `$APP_DIR` (full Git checkout as configured kiosk account) |
| Editable kiosk | `$KIOSKS_DIR/$KIOSK_NAME` |
| Startup config | `$APP_DIR/startup.cfg` |
| Shared R library | `/opt/motus/R-library`, root:motus-r, mode 2775; both maintenance accounts have write access |
| RStudio | Installed system-wide; desktop launchers for both accounts |
| Startup supervisor | `/usr/local/lib/motus-kiosk/Rpi5-KioskAutostart.sh`; root-owned splash images in `/usr/local/lib/motus-kiosk/splash/` |
| Startup timing | `/etc/motus-kiosk/startup.conf` |
| Wi-Fi recovery | `motus-wifi-recovery.timer`, `motus-wifi-recovery.service`, `/etc/motus-kiosk/wifi-recovery.conf` (Wi-Fi only) |
| Shiny service | `motus-shiny.service`, running as the configured kiosk account, binding `127.0.0.1:8081` |
| Desktop | LightDM autologin as the configured kiosk account into `rpd-labwc` |
| Browser | OpenKiosk 115.20.0, launched from Labwc autostart; Firefox for manual diagnostics only |
| Global browser preferences | `/usr/lib/OpenKiosk/openkiosk.cfg` from `Rpi5-OpenKiosk.cfg` |

**Installer source:** [MOTUS_KIOSK_V7 GitHub repository](https://github.com/rschramm9/MOTUS_KIOSK_V7), main, installation/rpi5/scripts/. The versioned archive is for source integration and tracking; do not install from the extracted ZIP. After ACCOUNT, privileged phases run from the protected installed files. The kiosk-owned checkout is used for the application and non-privileged profile/BuildCache tasks.

The Shiny service, Labwc browser supervisor and optional Wi-Fi watchdog remain independent. The wrapper runs only during installation; it does not become a service. Systemd restarts unexpected Shiny exits, the supervisor handles browser readiness and browser recovery, and NetworkManager/watchdog handles association. Local HTTP 200 does not prove remote data availability or a functioning Shiny session. See [shared architecture](7_SYSTEM_ARCHITECTURE_DESIGN.md) and [RPi runtime maintenance](5_MAINTENANCE_RPI.md).

## 2. Bootstrap and initial configuration

Use an interactive terminal as admin, not root. After bootstrap, the wrapper runs account setup and update, then stops for deliberate reboot; it resumes through the other phases with human checkpoints. It does not automatically pull Git, reboot, or run a failed phase again.

<a id="phase-bootstrap"></a>
### 2.1 BOOTSTRAP — Trusted installer checkout

Use a fresh Raspberry Pi OS desktop installation and log in as `admin`, not root. GitHub is the installation source; commit the reviewed v025 source and v039 documentation to `main` before starting. The bootstrap is the only script downloaded separately. If `curl` is unavailable, install it with `sudo apt-get -o APT::Update::Error-Mode=any update && sudo apt-get install -y curl` and stop if that fails.

```bash
cd "$HOME"
curl -fL -o Rpi5-Bootstrap.sh \
  https://raw.githubusercontent.com/rschramm9/MOTUS_KIOSK_V7/main/installation/rpi5/scripts/Rpi5-Bootstrap.sh
```

Do not run the script if the download fails. Review the downloaded script before execution (for example, `less Rpi5-Bootstrap.sh`). Then run:

```bash
bash "$HOME/Rpi5-Bootstrap.sh"
```

The bootstrap verifies the account, Pi 5, ARM64 and Trixie, and refuses an existing checkout. After explicit approval it refreshes APT with strict error handling, installs and verifies Git, curl, ACL and Avahi, and checks Avahi is enabled and active. It creates the protected admin-owned sparse checkout, checks mode 700, required files, origin, branch, sparse paths, clean Git status and full commit ID, and compares the downloaded bootstrap to the checked-out copy. It reports elapsed time and the next command only on success. Record the commit ID and review the checkout before granting sudo access to subsequent scripts.

On failure, read the stage-specific ERROR and original command output. Do not proceed. For APT locks, allow active package transactions to finish; inspect `systemctl status packagekit.service` and stop PackageKit temporarily only if idle. Never delete lock files or kill an active package manager. APT messages about available upgrades are normal; full upgrades occur later. For Avahi errors, inspect `systemctl status avahi-daemon` and `sudo journalctl -u avahi-daemon`. For clone failures check network, GitHub access and disk space. Any partial checkout is preserved; inspect it manually before retrying, and never delete existing work blindly. A revision mismatch requires review of both checkouts, not an automatic pull. No Motus.org access is required for bootstrap.

Record and compare the approved full Git revision. Keep the kiosk checkout at the approved revision until installation is complete. See [Appendix A1](#trouble-hostname) and [A2](#trouble-repository) for problems.

<a id="phase-account"></a>
### 2.2 ACCOUNT — Kiosk account and identity

From the trusted admin installer directory, run the wrapper (do not separately run account setup when following the normal workflow):

~~~bash
cd "$HOME/Projects/MOTUS_KIOSK_V7/installation/rpi5/scripts"
bash Rpi5-Install.sh
~~~

The wrapper refuses production installation artifacts and requires confirmation that the working card and needed files are preserved. The ACCOUNT phase runs Rpi5-SetupKioskAccount.sh.

Inputs are visually separated. Choose the dedicated Linux username (press Enter for MOTUS_USER; an alternate name such as FIELD_KIOSK is useful in qualification). Enter its password twice using hidden input, then the independent kiosk name, then the administrator email twice. The password is established during this phase, not during PREPARE. Choose unique credentials, not the hostname or the independent OpenKiosk password.

Kiosk names are 4–12 ASCII characters, A–Z, a–z, 0–9, hyphen or underscore; case is preserved, no spaces and no default. Motus.org requires the contact email for communication about the kiosk. Common unquoted ASCII email addresses are accepted with exact case-sensitive confirmation; unusual quoted or internationalized addresses are not supported. Format checking is not delivery verification.

The script creates the dedicated account, sets its Linux password through stdin, verifies password status and permanent, password-protected sudo group membership, and records credential setup with the account UID and approved revision. Never print, record or publish the password. Login and sudo access must be verified with a fresh session after installation. An untracked existing account is refused; do not silently repurpose an existing account or reset its password.

The three identity fields KIOSK_USER, KIOSK_NAME and KIOSK_ADMIN_EMAIL are stored in root-owned /etc/motus-kiosk/install.conf, locally readable. Keep the real contact and credentials out of public logs and Git. The root-owned installation helper is /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh. Legacy maintenance config remains readable; this is not a migration tool.

In any new admin terminal, obtain the selected account paths with:

~~~bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config && printf 'User=%s\nHome=%s\nProject=%s\nKiosk=%s\n' \
    "$KIOSK_USER" "$KIOSK_HOME" "$APP_DIR" "$KIOSK_NAME"
~~~

ACCOUNT stops at the handoff. The launcher and phase files are installed under /usr/local/lib/motus-kiosk/installer. Run motus-install --resume as either account to start UPDATE. Use a fresh login for the kiosk account so its permanent sudo membership takes effect.

<a id="account-checkout"></a>
### 2.3 Application checkout verification

ACCOUNT clones the full application as the selected kiosk user, verifies required files, clean Git status, ownership and matching admin/kiosk revision, then grants admin traversal and read ACLs. No manual clone or script staging is needed. A partial clone is preserved on failure. Do not delete or pull over it, and do not reinitialize a partial account. See [A2](#trouble-repository) and [A7](#trouble-wrapper).

After handoff, use the installed launcher if diagnosis is needed:

~~~bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus-install --status
~~~

Expect the same full Git hash recorded at bootstrap. Use the installed motus-install launcher for privileged installation phases. Either account authenticates to sudo with its own password. Use the installed helper to restore account variables in new terminals. After installation, the kiosk user's copy may be used for non-privileged tasks such as the profile patch and BuildCache.

<a id="phase-update"></a>
### 2.4 UPDATE — System update and EEPROM

The UPDATE phase checks Raspberry Pi 5, ARM64 and Trixie; refreshes APT; previews a full upgrade; requests approval; and installs updates using `apt-get dist-upgrade`. Review any removals and preserve local configuration files unless deliberately replacing them. It checks EEPROM and asks separately whether to stage the update from the configured channel. Maintain power through the firmware update and reboot. Do not use `rpi-update` or automatically run `apt autoremove`.

Before the scheduled reboot, `update` attempts to disable Squeekboard (on-screen keyboard) using the locally installed `raspi-config` menu's **Always Off** setting. On the previously tested local menu, S3 was Always Off and S2 was Autodetect; the script checks the actual installed menu rather than assuming a number. The script backs up affected system autostart files and verifies the Squeekboard desktop autostart file is absent. If it prints a warning, run `sudo raspi-config`, locate the On-screen Keyboard option (menu labels may vary), and select Always Off/Disabled manually. Do not guess a menu number or remove keyboard packages. If the option is not present, check the desktop display settings. Physical USB keyboard and touchscreen/mouse must remain functional.

Expected: `Update phase complete` followed by the reboot instruction. Confirm there are no unresolved update or firmware errors. On successful completion, reboot manually and reconnect:

```bash
sudo reboot
```

The wrapper stops after UPDATE and prints the resume command. Resolve warnings before rebooting. Do not execute PREPARE directly.

<a id="phase-update-reboot"></a>
### 2.5 UPDATE-REBOOT — Verify update and reboot

Reconnect after the deliberate reboot as admin:

~~~bash
motus-install --resume
~~~

The wrapper verifies that the boot ID changed and matches the recorded update marker; it prints the kernel, EEPROM status, failed units and upgradable packages. Inspect the results and resolve unexpected failures.

At the physical admin desktop, open a terminal or focus a text field. Verify no on-screen keyboard opens, and that the physical keyboard and touch/mouse work. If not, follow §2.4 and retest. Confirm the checkpoint only when actual checks pass; repeat input verification after final kiosk login. If a selected EEPROM update remains incomplete, stop and investigate before continuing.

The update marker is /var/lib/motus-install/system-update-boot-id. Prepare and activate require a completed update followed by a reboot. APT messages about available upgrades are not inherently failures. No automatic reboot is performed.

<a id="phase-prepare"></a>
## 3. PREPARE — System preparation

The PREPARE phase runs after the UPDATE-REBOOT confirmation. It asks: **“The prepare phase takes approximately 18 minutes after system updates (actual time varies). Continue?? Yes/No:”**. `No` exits without modifications. On completion it reports the elapsed time: **“Finished. It took X.X minutes to run.”** Actual execution time depends on the network and package compilation.

This phase installs system tools, R and system development dependencies (including `libuv1-dev`, geospatial dependencies and Avahi), RStudio Desktop, the shared R library and all 26 required R packages. It installs Firefox (or Firefox ESR when the regular package has no APT candidate), prints its version, and creates executable `Firefox.desktop` shortcuts owned by both `admin` and the configured kiosk account, with `quick_exec=1`. Existing shortcuts/configuration are backed up once. Firefox is not autostarted and does not replace OpenKiosk. It also prepares an `admin` RStudio launcher and the PCManFM executable-shortcut preference. It copies the repository's `DEFAULT` kiosk to `$KIOSKS_DIR/$KIOSK_NAME`, replaces the single `AdminContact="your_email@your_email.com"` line in the new kiosk's `kiosk.cfg` with the supplied email, and creates `startup.cfg` selecting the supplied name. New kiosks are staged before publication. The DEFAULT template is preserved. Existing kiosk and startup files are never overwritten; prepare and activate verify that the saved name, path and contact match the actual files and stop on a conflict. Inspect any conflict manually instead of deleting existing work.

### Shared R library and RStudio

The installer creates the `motus-r` group, adds admin and the selected kiosk user, and configures group write, setgid directories and default ACLs for the shared R library. Package installation runs as admin, **not root**. The system R environment sets the shared library first and disables the separate default user library. Both accounts may maintain packages; both are trusted maintenance users. Do not run R with sudo/root against a user-writable R library. Stop Shiny before changing packages and restart afterwards. A newly added group membership does not update existing sessions: log out and back in or reboot before testing RStudio. The fresh-card installation is not a migration utility.

Verify as admin after prepare (or again after final reboot):

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
getent group motus-r
getfacl -p /opt/motus/R-library
for account in admin "$KIOSK_USER"; do
    sudo -H -u "$account" id
    sudo -H -u "$account" Rscript -e '
      print(.libPaths())
      stopifnot(.libPaths()[1] == "/opt/motus/R-library",
                file.access("/opt/motus/R-library", 2) == 0)
      library(shiny)'
done
```

Both accounts must resolve the shared library first and be able to write it. On the maintenance desktop, open RStudio separately under each account, run `system("id")`, `.libPaths()`, `file.access("/opt/motus/R-library", 2) == 0`, `library(shiny)` and `plot(1:10)`. A false write-access result requires checking group membership and restarting the login session, not widening permissions to everyone. Confirm a temporary locally built test package can be installed by one account, updated/loaded/removed by the other, and repeat in reverse.

Example for the default account and a kiosk named `FINLEY` (the installer writes the actual resolved path and selected name):

```ini
KiosksPath="/home/MOTUS_USER/Documents/kiosks"
StartKiosk="FINLEY"
KioskCfgFile="kiosk.cfg"
```

For an example address of `admin@example.org`, the newly cloned `FINLEY/kiosk.cfg` contains `AdminContact="admin@example.org"`. Verify both files as the kiosk account; use your actual values instead of these examples. Do not expose the administrator's real email in a public log. No manual renaming or initial contact edit is required. The credential marker and sudo membership must already be valid; no password is requested here. The script grants `admin` full ACL access across `$KIOSK_HOME`, with inherited ACLs for newly created files. This leaves ownership unchanged and does not grant access to unrelated users. It also verifies the configured kiosk account can write to the initial kiosk cache.

**Expected success:** Firefox version output, valid desktop launchers, `All 26 required R packages are available.`, and `PREPARE COMPLETED. MANUAL CHECKPOINT BEFORE ACTIVATE:`. Do not proceed if a required package, launcher, or cache check fails. If a package fails, inspect the first actual compilation/configure error; the `fs` dependency requires `libuv1-dev`. Verify script output rather than assuming all builds succeeded.

The wrapper stops after successful PREPARE. Complete the independent manual test in §4 before invoking resume.

<a id="phase-shiny-check"></a>
## 4. SHINY-CHECK — Manual Shiny and Firefox verification

Test RStudio if desired (on the `admin` graphical desktop):

```bash
RSTUDIO_CHROMIUM_ARGUMENTS="--disable-gpu" rstudio
```

In the RStudio Console, `mean(1:100)` should return `50.5`, and `plot(1:100, (1:100)^2)` should display a plot. Nonfatal DRI2/libva/VA-API messages can appear under Labwc/Wayland.

From an `admin` terminal **1** (each new terminal needs its own configuration):

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config && cd "$APP_DIR" && \
sudo -H -u "$KIOSK_USER" /usr/bin/Rscript -e "shiny::runApp('.', host='127.0.0.1', port=8081, launch.browser=FALSE)"
```

From a separate `admin` terminal **2**:

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config && curl -I http://127.0.0.1:8081
```

**Expected:** `HTTP/1.1 200 OK`. On the physical Pi desktop, double-click the Firefox shortcut and navigate to `http://127.0.0.1:8081`. Confirm the selected kiosk loads and navigate the application. Close Firefox when done. If the icon does not open, try `firefox http://127.0.0.1:8081` (or `firefox-esr` if ESR was installed) in a graphical terminal. Check the version and executable shortcut if it fails. Do not skip the browser test: HTTP 200 alone does not establish correct UI behavior. If the external Motus site is unavailable but the local UI loads and shows its offline banner, record the external-dependent tests as pending rather than changing the kiosk configuration.

> **Stop the manually running Shiny process with Ctrl+C in terminal 1 before activation.** Otherwise it occupies TCP port 8081, preventing the systemd service from binding. Do not skip the check below.

```bash
sudo ss -ltnp '( sport = :8081 )'
```

**Expected:** only the header/no `LISTEN` row. If a process is listening, stop it and repeat the check.

When the port is free, run the installed launcher as either account:

~~~bash
motus-install --resume
~~~

Confirm that the manual UI worked and record any remote-data limitations. Do not confirm based on HTTP status alone.

<a id="phase-activate"></a>
## 5. ACTIVATE — System activation

After the SHINY-CHECK confirmation, the wrapper invokes ACTIVATE. Do not run the underlying script separately. The activation phase prompts for Yes/No and reports elapsed runtime. It checks the kiosk project and ACL permissions, refuses to continue if port 8081 is occupied, installs the ARM64 OpenKiosk 115.20.0 package, verifies its version, normalizes the installation and launcher/icon ownership to root:root, rejects unexpected group/world writable entries, masks the five system sleep targets, creates/enables `motus-shiny.service`, retries HTTP GET until Shiny responds, configures journald persistence/rotation and sets LightDM graphical autologin to the configured kiosk account.

**Do not reboot yet.** The merged workflow now runs desktop configuration as `admin` before the first reboot. If activation reports an error, investigate before continuing. The OpenKiosk `.deb` may emit `No such schema “org.gnome.shell”` or taskbar icon warnings on Labwc; these are nonfatal if package installation and OpenKiosk startup work.

Verify:

```bash
systemctl is-active motus-shiny.service
systemctl show motus-shiny.service -p User -p Group -p Environment -p MainPID -p NRestarts
curl -I http://127.0.0.1:8081
sudo lightdm --show-config 2>&1 | \
  sed -nE 's/^[[:space:]]*[A-Z][[:space:]]+(autologin-user|autologin-session|autologin-user-timeout)=(.*)$/\1=\2/p'
```

**Expected:** `active`; `HTTP/1.1 200 OK`; effective `autologin-user` matching the selected account, `autologin-user-timeout=0`, and `autologin-session=rpd-labwc`. Shiny may require initialization time; initial `curl: (7)` connection failures during the readiness retry are expected if a later attempt succeeds (the v016 qualification succeeded on attempt 3). Expect `LightDM effective autologin verified` and `Activation complete` before proceeding. Both installers now use a shared verifier capturing stderr and stdout and checking the username, timeout and session. If verification fails, inspect the effective configuration and do not reboot. Do not blindly rerun activate when the service already occupies port 8081; see Appendix A4.

<a id="phase-desktop"></a>
## 6. DESKTOP — Desktop and OpenKiosk configuration

**Fresh-card warning:** Desktop setup removes Music, Templates, Pictures, Videos and Public (including contents) from both admin and the configured kiosk account, if those directories exist. Preserve needed files before proceeding. Other home directories are retained; the cleanup runs as each account owner and skips symlinks or non-directory entries. The installer initializes missing per-account XDG directory settings and maps MUSIC, TEMPLATES, PICTURES, VIDEOS and PUBLICSHARE to the home directory before deletion, preventing first-login recreation while retaining other XDG assignments. After reboot, verify both accounts still lack the five unwanted directories.

The wrapper continues directly to DESKTOP once activation is verified, without rebooting. Read the cleanup warning and approve only on a dedicated fresh card. This runs Rpi5-InstallDesktop.sh from the protected installed files; either account can authenticate to sudo.

The script checks the service and browser installation, installs the global `Rpi5-OpenKiosk.cfg` as `/usr/lib/OpenKiosk/openkiosk.cfg` with a one-time `.original` backup, configures LightDM and configures the system and kiosk Labwc autostart for desktop suppression, three validated splash images and continuous runtime HTTP/browser recovery. It **also retains the previous desktop script's PCManFM `quick_exec=1` preference** and preserves a backup of an existing PCManFM file. The script creates an RStudio desktop launcher for the configured kiosk account and Shiny service-control launchers (Stop Server and Restart Server) for both the configured kiosk account and `admin`, without altering the separate `admin` RStudio launcher or application/profile archives.

**RStudio desktop launcher for the configured kiosk account:** The desktop installer creates `$KIOSK_HOME/Desktop/RStudio.desktop` with the configured kiosk account ownership and executable permissions. It uses the tested `RSTUDIO_CHROMIUM_ARGUMENTS=--disable-gpu` setting, validates the `.desktop` file, and saves any prior shortcut once as `RStudio.desktop.pre-motus.bak`. After reboot, exit OpenKiosk to the desktop if needed and double-click the RStudio icon. The existing `admin` launcher is unchanged.

OpenKiosk is **not run for initial setup** during this installation; its 24 preferences are provided through the global config. The required first line of the config is:

```text
// *IMPORTANT* DO NOT REMOVE THIS LINE
```

The preferences include homepage `localhost:8081`, `firstTimeRun=false`, homepage override suppression, the staged windowed/fullscreen setting, no tabs, the navigation/settings keyboard shortcuts, password-protected quit, and the five-minute inactivity reset with ten-second countdown. The existing OpenKiosk administrative password is preserved (the factory default is `admin` if unchanged). The installer is responsible for changing the factory default password before deployment. Use a different password from the Debian kiosk account password; no password change is automated by this script.

The desktop installer also applies v003 keyboard and Wi-Fi security and installs Wi-Fi recovery (Section 6.1) before the final reboot. Preserve SSH access and review its output.

Expected final message (example name FINLEY):

```text
SUCCESS: Desktop setup is complete, including kiosk account RStudio and both accounts Shiny management launchers.
Reboot the Raspberry Pi and test that MOTUS_KIOSK_V7 automatically starts.
Verify that OpenKiosk displays the FINLEY application on port 8081.
```

Expected: `LightDM effective autologin verified` and `SUCCESS: Desktop setup is complete`. If it fails, do not rerun it automatically; inspect the phase and follow [A7](#trouble-wrapper). The script does not reboot automatically. GNOME icon warnings from the OpenKiosk package are nonfatal when the package is installed and the browser works. The v017 Shiny launcher category is `System;` to avoid the duplicate main-category hint.

On successful DESKTOP completion the wrapper stops and requests the second deliberate reboot.

<a id="wifi-install"></a>
### 6.1 Wi-Fi recovery

On an installation connected by Wi-Fi, DESKTOP selects the active wlan0 profile UUID and enables the recovery timer. Ethernet-only installs receive the runtime but leave the timer disabled. The watchdog does not override administrator disconnection, modify profiles, restart NetworkManager, or detect a DNS failure while Wi-Fi remains associated. For detailed post-reboot commands, watchdog timing, controlled recovery, and moving to a different SSID, see [RPi maintenance §4](5_MAINTENANCE_RPI.md#wifi-recovery). Verify the appropriate behavior in §7.3. No extra Wi-Fi service is needed for Ethernet-only operation.

## 7. Reboot and acceptance testing

<a id="phase-final-reboot"></a>
### 7.1 FINAL-REBOOT — First windowed kiosk startup

After DESKTOP completes successfully and the wrapper stops, reboot as `admin`:

```bash
sudo reboot
```

The Pi should automatically log into Labwc as the configured kiosk account. OpenKiosk starts in a window and loads the selected kiosk at port 8081 without a first-run wizard. This is intentional. The desktop panel stays accessible so you can open a terminal, set the OpenKiosk password and patch the browser using only the Pi. Splash and fullscreen startup are tested on the next reboot.

From a terminal on the Pi, or an SSH session if available, verify:

```bash
systemctl is-enabled motus-shiny.service
systemctl is-active motus-shiny.service
systemctl show motus-shiny.service -p User -p Group -p Environment -p MainPID -p NRestarts
curl -I http://127.0.0.1:8081
ps -eo user,pid,args | grep '[O]penKiosk'
sudo lightdm --show-config 2>&1 | \
  sed -nE 's/^[[:space:]]*[A-Z][[:space:]]+(autologin-user|autologin-session|autologin-user-timeout)=(.*)$/\1=\2/p'
```

If a second computer is available, verify SSH. Otherwise record remote access as untested. Confirm windowed startup and that you can open a terminal from the desktop panel, then run `motus-install --resume`. The wrapper verifies the new boot and service configuration and records your visual confirmation.

<a id="phase-profile-patch"></a>
### 7.2 PROFILE-PATCH — OpenKiosk status-panel patch

After the first successful launch, exit OpenKiosk using its password-protected administrative exit. Log in as the configured kiosk account, not root. From the kiosk account terminal, enter its full Git checkout and run:

```bash
cd "$HOME/Projects/MOTUS_KIOSK_V7" && \
bash installation/rpi5/scripts/Rpi5-PatchOpenKioskStatusPanel.sh
```

The patch discovers registered OpenKiosk profiles under the account's home, refuses unsafe paths and live browser processes, backs up existing files, hides the status panel via managed CSS, and enables legacy profile stylesheets. Restart OpenKiosk and verify the URL overlay is gone. No explicit profile arguments are needed. Do not patch Firefox profiles.

Set the separate OpenKiosk administrative password with **Shift+F1** before exiting to patch. Keep that password available for the final fullscreen check. After the patch, relaunch OpenKiosk from the desktop or run `/bin/OpenKiosk` in a second graphical terminal. Verify the overlay is gone, then run `motus-install --resume` from either account. The installer verifies the profile files and enables fullscreen for the next boot.

<a id="phase-fullscreen-reboot"></a>
#### 7.2.1 FULLSCREEN-REBOOT — Verify public startup

Run `sudo reboot` to load the fullscreen configuration. Watch for the Loading splash followed by the fullscreen kiosk without a desktop flash. Confirm the kiosk loads and responds to touch. Use **Shift+F9** and the OpenKiosk password to exit to the desktop. Open a terminal and run `motus-install --resume` to confirm the test and proceed to acceptance. The browser can stay closed while you answer the installer prompts. Relaunch from a graphical terminal with `/usr/local/lib/motus-kiosk/Rpi5-LabwcAutostart.sh` or reboot when you are ready to return to public kiosk operation.

<a id="phase-acceptance"></a>
### 7.3 ACCEPTANCE — Final installation checks

Complete these checks on the experimental card. Enter Yes at the wrapper's final ACCEPTANCE confirmation only when required checks are completed; record external-dependent or deployment-coverage limitations separately. If a required check fails, stop for diagnosis. The wrapper's successful installation marker is not a release approval.

| Area | Required observed result |
| --- | --- |
| Identity / ownership | Correct username and kiosk name; the kiosk revision matches the approved installer revision; correct admin and kiosk ownership; cache writable as kiosk account. Confirm sudo after fresh kiosk login; no passwordless sudo introduced. |
| Application / UI | All 26 packages available; manual test passed; port 8081 free before activate; correct Home/map/receiver, languages and actual detections when remote data is available. |
| Service / recovery | Enabled active motus-shiny.service, actual process UID equals kiosk user, HTTP 200, normal splash/browser and correct inactivity behavior. |
| Desktop / maintenance | Firefox and RStudio on both accounts, Stop/Restart Server launchers, authorized browser exit and SSH, appropriate local controls. Test default language/opening page/receiver reset. |
| Persistent XDG | Both accounts still lack Music, Templates, Pictures, Videos and Public after first graphical login and reboot; retained Desktop, Documents, Downloads and Projects. Review ownership and XDG assignments without deleting other files. |
| Network | Intended profile and internet access, correct Wi-Fi power save/recovery or timer disabled for Ethernet-only; do not cut the sole SSH link. Test hostname after reboot. Record SSID relocation and Ethernet-only verification independently. |
| Security | Authorized controls only; locked ventilated enclosure and touchscreen-only public access; independent OpenKiosk password changed; verify keyboard/gesture restrictions. Record SSH recovery as untested when no SSH client is available. |
| Storage / diagnostics | Expected journal limits, disk usage, no unexpected failed units, retain logs and recorded package versions. |

Run these additional checks as admin (use actual kiosk user resolved from configuration):

~~~bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
for account in admin "$KIOSK_USER"; do
    sudo -H -u "$account" sh -c '
        echo "$(id -un)"
        ls -ld "$HOME"/Desktop "$HOME"/Documents \
            "$HOME"/Downloads "$HOME"/Projects
        for folder in Music Templates Pictures Videos Public; do
            if test -e "$HOME/$folder" || test -L "$HOME/$folder"; then
                echo "Unexpected: $folder"
            fi
        done
        cat "$HOME/.config/user-dirs.dirs"
    ' 
done
sudo find /usr/lib/OpenKiosk -xdev ! -user root -print
sudo find /usr/lib/OpenKiosk -xdev \( \
    -type f -o -type d \) -perm /022 -print
systemctl is-enabled sleep.target suspend.target hibernate.target \
  hybrid-sleep.target suspend-then-hibernate.target
systemctl show motus-shiny.service -p ActiveState -p NRestarts
sudo journalctl -b -t motus-openkiosk --no-pager
systemctl --failed
~~~

Expect root-owned OpenKiosk and no unexpected writable-file findings, masked sleep targets, correct XDG mapping, normal runtime, and no unexpected failed units. The find command is diagnostic; do not mass-change ownership without review. Check production journald settings per [RPi maintenance §2](5_MAINTENANCE_RPI.md). The production limits remain 100M total, 10M per file and 30 days retention. Temporary soak overrides are not automatically installed.

Verify STOP/RESTART from both accounts using the launchers and fresh password-authenticated sudo, and test keyboard restriction and applicable TS01–TS20 gestures with local recovery access. Verify 15-minute idle display and browser reset (5 minutes, 10-second warning); the application inactivity mechanism remains independent. Monitor reconnection and local recovery from service stop/start and abnormal browser exit are controlled qualification tasks, not ordinary public operation. Use [maintenance recovery checks](5_MAINTENANCE_RPI.md#runtime-supervisor) on a separate test setup, then restore production timing. Repeat RStudio library checks in §3, including package access by both users, and test imported kiosk/cache ownership and a non-default kiosk path as appropriate on the experimental system.

After acceptance checks, resume as either account:

~~~bash
motus-install --resume
~~~

Expect “Installation checklist complete. Optional cleanup is in Master Installation Guide §7.4.” Use --status to see the recorded completion. Optional BuildCache scheduling and soak diagnostics are not installed by the wrapper. Record actual commit, versions, date, card and observed results. Deployment requires the separate release gate in Appendix B.

<a id="post-install-cleanup"></a>
### 7.4 Optional post-installation cleanup

After final acceptance is recorded, the installer offers to move the **admin** sparse checkout to Trash. Answer Yes to proceed or press Enter to keep it. This works from either maintenance account. The installer skips cleanup if the checkout is missing, contains local work or ignored files, or cannot be moved to Trash. Acceptance stays complete either way.

If you skipped the prompt, sign in as `admin` and inspect the bootstrap checkout with:

~~~bash
git -C "$HOME/Projects/MOTUS_KIOSK_V7" status --short
git -C "$HOME/Projects/MOTUS_KIOSK_V7" log --oneline origin/main..HEAD
~~~

If both commands succeed with no output and you have saved any ignored files you need, move **admin's** `~/Projects/MOTUS_KIOSK_V7` to Trash from the admin desktop. You can also retire this checkout as soon as the account handoff has completed and `motus-install --status` shows UPDATE. The kiosk-owned checkout, installed resume files and progress record stay in place. The downloaded bootstrap script in admin's home can also be moved to Trash.

<a id="maintenance"></a>
## 8. Maintenance and configuration

For ongoing operations use the [RPi maintenance and recovery guide](5_MAINTENANCE_RPI.md), which retains the detailed service-control, recovery timing, Wi-Fi profile relocation, Avahi, logging, package ownership, updates and optional soak procedures from v038. Keep the [shared configuration](../../../documentation/2_CONFIGURATION_GUIDE.md), [Start Here — customize your kiosk](../../../documentation/1_START_HERE.md), [shared maintenance](../../../documentation/5_TIPS_TRICKS_MAINTENANCE.md) and [security](../../../documentation/4_KIOSK_SECURITY.md) authoritative for their topics.

The installation wrapper is not an update mechanism. Use the kiosk-owned checkout for ordinary application updates and follow the Raspberry Pi maintenance guide for privileged maintenance. Keep site-specific files outside the repository. Optional [RPi5 cache maintenance](5_MAINTENANCE_RPI.md#buildcache-wrapper) runs as the kiosk account and is separate from Shiny. No cron job is added automatically.

## Appendix A — Troubleshooting

<a id="trouble-hostname"></a>
### A1. Can't connect by hostname

If ping works by IP but not by `.local` name, inspect `systemctl status avahi-daemon` and `journalctl -u avahi-daemon -b --no-pager`. A hostname conflict may advertise `hostname-2.local`. Prepare configures IPv4-only Avahi (see RPi maintenance §5); verify the advertised name and inspect the journal before restarting Avahi. Do not disable `systemd-resolved` merely on suspicion.

<a id="trouble-repository"></a>
### A2. Repository reported missing / permission denied

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
sudo -u "$KIOSK_USER" test -d "$APP_DIR/.git" \
  && echo 'Repository present'
namei -l "$APP_DIR"
getfacl "$APP_DIR"
```

The system script establishes project and kiosk ACLs during `prepare` and verifies them again in `activate`. It intentionally grants `admin` full named-user ACL access to the dedicated kiosk account home, without making files world-readable.

If the installer rejects a mismatched Git revision, compare the approved revision shown by `motus-install --status` with `sudo -H -u "$KIOSK_USER" git -C "$APP_DIR" rev-parse HEAD` in the kiosk checkout. Inspect `git status --short` as the kiosk owner. Do not use `sudo git pull` or force-reset either working tree. If the installer rejects an unprotected admin checkout, confirm that it belongs to admin and restrict its top-level directory to mode 700. Keep the kiosk application as the full checkout.

<a id="trouble-shiny"></a>
### A3. Shiny not HTTP-ready

```bash
sudo systemctl status motus-shiny.service --no-pager -l
sudo journalctl -u motus-shiny.service -n 100 --no-pager
sudo ss -ltnp '( sport = :8081 )'
```

A one-off early curl failure does not establish a service failure; R package loading takes time. The installer retries HTTP GET requests. Confirm the manually run Rscript was stopped with Ctrl+C before activation.

<a id="trouble-lightdm"></a>
### A4. LightDM still logs into admin or verification fails

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
sudo lightdm --show-config 2>&1 | \
  sed -nE 's/^[[:space:]]*[A-Z][[:space:]]+(autologin-user|autologin-session|autologin-user-timeout)=(.*)$/\1=\2/p'
id "$KIOSK_USER"
ls /usr/share/wayland-sessions/rpd-labwc.desktop
```

The effective values must name the configured kiosk account exactly; usernames are case-sensitive. If the settings do not match, do not reboot until corrected. The desktop script reapplies and verifies them. In v016, LightDM wrote its effective configuration to stderr and both scripts incorrectly captured only stdout. v017 redirects stderr and tolerates leading whitespace. If an earlier partial activation left Shiny running, do not rerun activate without inspecting service state, port occupancy and all preceding steps. Verify with `systemctl is-active motus-shiny.service`, `curl -I http://127.0.0.1:8081`, and the command above. If any required step is incomplete, resolve it before a deliberate reboot; if reviewing a standalone manual recovery, explicitly inspect the service and port occupancy; the wrapper does not offer failed-phase adoption. Never bypass Git integrity checks or blindly reboot after a verification failure.

<a id="trouble-browser"></a>
### A5. OpenKiosk still shows first-time setup

Confirm `Rpi5-OpenKiosk.cfg` is adjacent to the desktop installer and its contents match `/usr/lib/OpenKiosk/openkiosk.cfg`. In particular check `browser.startup.homepage_override.mstone = "ignore"` and `openkiosk.preferences.firstTimeRun = false`. Do not edit browser archives; use the supplied profile patch only after OpenKiosk is closed. Check the Labwc autostart entry and whether OpenKiosk launches as the configured kiosk account after login.

<a id="trouble-gnome"></a>
### A6. OpenKiosk package reports GNOME warnings

`No such schema org.gnome.shell` and taskbar icon setup warnings relate to GNOME integration, not the Labwc kiosk. Confirm `dpkg-query -W openkiosk` and test actual OpenKiosk behavior. There is no need to install GNOME.

<a id="trouble-wrapper"></a>
### A7. Wrapper recovery

The coordinator maintains root-owned progress under /var/lib/motus-install/install-progress.json and a separate credential marker at credentials.json. These records bind progress to the machine, approved revision and (after setup) the configured account UID/name. They do not contain passwords, hashes or email. The update boot-ID marker and desktop checkpoint require deliberate new boots. A lock prevents concurrent wrapper invocations. Do not edit or remove these files to bypass a failure.

After handoff, use the following from either account to see recorded status:

~~~bash
motus-install --status
~~~

| Condition | Safe action |
| --- | --- |
| Manual checkpoint waiting | Complete the displayed checks and invoke --resume. If a check fails, do not confirm. |
| CANCELLED (exit 10) | For a child phase cancelled before irreversible changes, correct the reason and explicitly approve the retry on --resume. An unapproved desktop cleanup or manual gate stays pending. |
| RUNNING left by interruption, FAILED | Inspect original output and referenced section. This candidate stops; there is no generic failed-phase adoption, reset, skip, rollback or automatic rerun. Preserve evidence and use a separate fresh SD if safe completion cannot be established. |
| Revision or account mismatch | Inspect the approved revision, kiosk checkout and saved identity. Do not pull during installation, reset a checkout, alter state or reset an existing account. |
| Reboot missing / wrong time | Complete the expected deliberate reboot only after preceding success. An unexpected reboot between activation and desktop setup needs administrative review. |
| COMPLETE | Recorded installation checklist finished. Do not run fresh-install phases again. Use maintenance procedures for routine operations. |

Standalone phase scripts remain available to experienced administrators for explicitly reviewed diagnostics or recovery; running them does not automatically advance wrapper state. Never blindly repeat update, activation, desktop cleanup or account creation. For partial clone or uncertain credentials, preserve the account and files, inspect ownership and state, and require manual review rather than overwriting or silently resetting.

<a id="qualification-records"></a>
## Appendix B — Qualification records and release gate

Preserve v038 and all prior versioned guides, changelogs and engineering evidence. The v025 local fixture results are in [VALIDATION_RESULTS_D01_D05_v025.txt](VALIDATION_RESULTS_D01_D05_v025.txt) and the integrated [v025 validation record](VALIDATION_RESULTS_v025.txt). See v023/v024 acceptance, nine-day soak, and v038 archived guide. Historical v013–v024 procedures are not an alternate v025 sequence.

Before authorizing release: review and record actual Git revision; close or explicitly distinguish v024's outstanding first-login/reboot XDG verification; perform clean v025 fresh-card install with alternate username; test cancellation, reboot/resume, final checks and runtime regression; record hardware outcomes and assess soak need based on changes. Assess OpenKiosk lifecycle/security and public physical enclosure. SSID relocation and Ethernet-only qualification remain outstanding unless independently observed. The reported nine-day runtime soak does not establish new-wrapper correctness or end-to-end availability.

No release tag until user approves evidence. The assistant does not perform Git writes.

