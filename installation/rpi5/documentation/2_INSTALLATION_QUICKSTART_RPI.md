# MOTUS_KIOSK_V7 Raspberry Pi 5 — installation quick-start

> [!WARNING]
>
> This procedure is for fresh-card installation only - not for an existing kiosk upgrade. 

Complete all steps of 1_RPI_START_HERE.md before proceeding.

Have the [master installation guide v039](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) available on the Pi or another device. Each phase below matches the guide pointer displayed by the installer. If a script reports a failure, stop and read its reference; do not blindly rerun.

## A. Prepare and bootstrap

1. Complete 1_RPI_START_HERE.md
2.  Log in as admin and verify the local desktop and test SSH if a second computer is available.
3. On the Pi as admin, download, inspect, then run the trusted bootstrap as shown below. If curl is absent, install it as described in [§2.1 BOOTSTRAP](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-bootstrap). of the master_installation_ guide

~~~bash
cd "$HOME"
curl -fL -o Rpi5-Bootstrap.sh \
  https://raw.githubusercontent.com/rschramm9/MOTUS_KIOSK_V7/main/installation/rpi5/scripts/Rpi5-Bootstrap.sh
~~~

Stop if download fails - else run:

~~~bash
bash "$HOME/Rpi5-Bootstrap.sh"
~~~

Expected: BOOTSTRAP SUCCESS and the full Git revision. Compare with the reviewed commit before proceeding.

## B. Start installer — ACCOUNT, UPDATE

~~~bash
cd "$HOME/Projects/MOTUS_KIOSK_V7/installation/rpi5/scripts"
bash Rpi5-Install.sh
~~~

Confirm fresh-card/backup eligibility. Enter the Linux kiosk username (default MOTUS_USER), hidden password twice, kiosk name (4–12 ASCII letters, digits, dash or underscore) and administrator email twice. This Linux password is now set here, not during prepare. See [§2.2 ACCOUNT](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-account) and [§2.3 checkout verification](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#account-checkout).

After ACCOUNT completes, log in as either account and run `motus-install --resume` to start UPDATE. The kiosk account has permanent password-protected sudo. If testing from a fresh kiosk login, run `sudo -k` and `sudo -v` to confirm it asks for the kiosk password.

Review the system upgrade preview and decide whether to stage the available EEPROM update. Address any on-screen keyboard warning before rebooting. See [§2.4 UPDATE](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-update).

After UPDATE completes successfully, reboot deliberately:

~~~bash
sudo reboot
~~~

## C. Resume — UPDATE-REBOOT, PREPARE

Reconnect as admin or the configured kiosk user:

~~~bash
motus-install --resume
~~~

Inspect the displayed update/EEPROM and failed-unit results. At the physical admin desktop, confirm keyboard/touch operation and that the on-screen keyboard no longer opens. Confirm only when checked. See [§2.5 UPDATE-REBOOT](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-update-reboot).

PREPARE installs the tools, R, shared library, RStudio, Firefox and required R packages (roughly 18 minutes after updates; varies). Approve the phase. Expect all 26 required packages to be available and PREPARE COMPLETED. See [§3 PREPARE](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-prepare).

## D. Manual checkpoint — SHINY-CHECK

Before resuming, test the actual kiosk UI at the physical Pi using Firefox. Use the following in an admin terminal:

~~~bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config && cd "$APP_DIR" && \
sudo -H -u "$KIOSK_USER" /usr/bin/Rscript -e "shiny::runApp('.', host='127.0.0.1', port=8081, launch.browser=FALSE)"
~~~

In another terminal, check:

~~~bash
curl -I http://127.0.0.1:8081
~~~

Expect HTTP 200. Open Firefox to that URL and verify the selected kiosk and navigation. Record any remote-data limitation instead of assuming full UI health from HTTP alone.

Close Firefox and press Ctrl+C in the first terminal to stop the manual Shiny process. Verify the port is free:

~~~bash
sudo ss -ltnp '( sport = :8081 )'
~~~

Expected: header only, no LISTEN row. See [§4 SHINY-CHECK](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-shiny-check).

## E. Resume — ACTIVATE, DESKTOP

~~~bash
motus-install --resume
~~~

Confirm the manual test. Approve activation. Expect active Shiny, HTTP readiness and verified LightDM autologin. Approve desktop setup only after preserving any needed files: Music, Templates, Pictures, Videos and Public (including contents) are removed from both accounts on a fresh card. **Do not reboot between activation and desktop configuration.** See [§5 ACTIVATE](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-activate) and [§6 DESKTOP](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-desktop).

After DESKTOP succeeds, run `sudo reboot`. OpenKiosk starts **windowed on purpose**. The desktop panel stays available so you can open a terminal and finish setup on the Pi itself.

## F. Resume — FINAL-REBOOT, PROFILE-PATCH

1. In the kiosk desktop session, verify that OpenKiosk starts automatically in a window and loads the kiosk. Open a terminal from the panel and run `motus-install --resume`. See [§7.1 FINAL-REBOOT](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-final-reboot).
2. Change the OpenKiosk administrative password using **Shift+F1**, then use **Shift+F9** and the password to exit OpenKiosk. Keep that password available for the final verification.
3. Run the patch from the kiosk account's terminal. See [§7.2 PROFILE-PATCH](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-profile-patch).

~~~bash
cd "$HOME/Projects/MOTUS_KIOSK_V7"
bash installation/rpi5/scripts/Rpi5-PatchOpenKioskStatusPanel.sh
~~~

Relaunch OpenKiosk from the desktop or by running `/bin/OpenKiosk` in a second graphical terminal. Verify that the status overlay is gone. Run `motus-install --resume` to confirm the patch and enable fullscreen for the next boot.

## G. Reboot and verify — FULLSCREEN-REBOOT

Run `sudo reboot`. Watch for the Loading splash and the fullscreen kiosk, with no desktop flash. Use **Shift+F9** and the OpenKiosk password to return to the desktop. Open a terminal and run `motus-install --resume`. See [§7.2.1 FULLSCREEN-REBOOT](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-fullscreen-reboot).

## H. Resume — ACCEPTANCE

From either account, run the same resume command and confirm the profile and final checks. Complete the full [§7.3 ACCEPTANCE checklist](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-acceptance), including both accounts, persistent XDG directory cleanup, Firefox/RStudio, sudo, authorized access, security, inactivity, appropriate network/watchdog and kiosk UI. Record unresolved checks separately, including SSH if a second computer is unavailable. Expect installation checklist complete, not automatic release approval.

To see recorded progress (not a live health audit):

~~~bash
motus-install --status
~~~

If a phase was cancelled before irreversible changes, resume can ask to retry. If a phase is marked FAILED or RUNNING after interruption, stop; this candidate does not provide an automatic retry/skip/reset. See [Appendix A7 — Wrapper recovery](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#trouble-wrapper).

## After installation

- [Optional bootstrap checkout cleanup](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#post-install-cleanup).

- Configure site content using the [shared configuration guide](../../../documentation/2_CONFIGURATION_GUIDE.md) and [Start Here — customize your kiosk](../../../documentation/1_START_HERE.md). Keep site files outside Git.
- Review [shared security](../../../documentation/4_KIOSK_SECURITY.md) and the [RPi deployment checks](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#phase-acceptance).
- For runtime administration, Wi-Fi relocation, logs and updates see [Raspberry Pi maintenance](5_MAINTENANCE_RPI.md). [RPi5 cache maintenance](5_MAINTENANCE_RPI.md#buildcache-wrapper) and soak testing are optional, separate tasks.
- [Master guide v039 (Word)](MOTUS_KIOSK_RPi5_Installation_Guide_v039.docx) provides the same detailed content as Markdown.
