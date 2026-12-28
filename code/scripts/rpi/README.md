# MOTUS_KIOSK Raspberry Pi 5 — v025 development candidate

**28 December 2026.** D01–D05 integrated for review and experimental fresh-card testing; no new hardware acceptance or release tag. Preserve the accepted working v023 card and v024 baseline. This is not a migration or application update tool.

## Installation documentation

1. [Raspberry Pi OS preparation](../../../documents/3_SETUP_FOR_RPI5.md) — Raspberry Pi Imager, admin, network and SSH.
2. [Installation quick-start](../../../documents/4_INSTALLATION_RPI.md) — primary installation sequence; use the wrapper and deliberate checkpoints.
3. [Master installation guide v039 (Markdown)](../../../docs/MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) or [Word](../../../docs/MOTUS_KIOSK_RPi5_Installation_Guide_v039.docx) — detailed checks and troubleshooting.

These files are in the full repository/ZIP, not the admin sparse checkout. Open them on the installer's workstation. The wrapper prints stable phase labels, matching master section titles and troubleshooting references.

## Main commands

GitHub main at a reviewed revision is the installation source. After completing and reviewing the standalone bootstrap as admin, enter the trusted installer directory:

~~~bash
cd "$HOME/Projects/MOTUS_KIOSK/code/scripts/rpi"
bash Rpi5-Install.sh
~~~

When instructed, perform the manual check or deliberate reboot, reconnect as admin and run:

~~~bash
cd "$HOME/Projects/MOTUS_KIOSK/code/scripts/rpi"
bash Rpi5-Install.sh --resume
~~~

Recorded progress: bash Rpi5-Install.sh --status. Do not use direct phase commands in addition to the wrapper. Cancelled pre-modification phases can be explicitly retried; failed/interrupted phases require review, not automatic replay. See [Appendix A7](../../../docs/MOTUS_KIOSK_RPi5_Installation_Guide_v039.md#trouble-wrapper).

## Source responsibilities

| File | Responsibility |
| --- | --- |
| Rpi5-Bootstrap.sh | Reviewed entry point; admin-owned sparse checkout. |
| Rpi5-Install.sh, Rpi5-InstallState.py | Admin coordinator and root-protected progress/credential records. |
| Rpi5-SetupKioskAccount.sh | Username, password, kiosk name/email, account and full application checkout. |
| Rpi5-InstallCommon.sh | Account config/verification and prompt helpers. |
| Rpi5-InstallSystem.sh (update, prepare, activate) | OS upgrades, system/R packages, named kiosk clone, OpenKiosk and Shiny service / LightDM. |
| Rpi5-InstallDesktop.sh | Desktop, global browser settings, supervisor, Wi-Fi recovery and XDG cleanup. |
| Rpi5-PatchOpenKioskStatusPanel.sh | Kiosk-user profile patch; read-only --verify. |
| Rpi5-KioskAutostart.sh, Rpi5-LabwcAutostart.sh | Installed runtime supervisor and session launcher. |
| Rpi5-SecureKioskDesktop.sh, Rpi5-ConfigureWifiRecovery.sh, MotusWifiRecovery.sh | Desktop security and limited saved-profile recovery. |

The runtime components, defaults and XDG cleanup remain as in v024. Do not run privileged scripts from the kiosk-owned checkout. Optional Rpi5-BuildCache.sh and soaktest tooling are separate; no cron jobs are created by the installer.

## Maintenance and qualification

- [Pi maintenance and recovery](../../../documents/5_MAINTENANCE_RPI.md), [shared security](../../../documents/6_KIOSK_SECURITY_SHARED.md), [configuration](../../../documents/2_CONFIGURATION_GUIDE_SHARED.md).
- [v025 integration/source instructions](../../../docs/SOURCE_UPDATE_v025.md) and [changelog](../../../docs/CHANGELOG_v025.md).
- [v025 validation results](VALIDATION_RESULTS_v025.txt), [D01/D05 fixture record](VALIDATION_RESULTS_D01_D05_v025.txt).
- [v023 acceptance / v024 gate](../../../docs/FINAL_ACCEPTANCE_2026-12-28.md), [final soak evidence](../../../docs/FINAL_SOAK_RESULTS_2026-12-27.md).

Local fixtures are not Pi hardware acceptance. Before release perform targeted v024 verification or explicitly document that gate, a full fresh-card v025 qualification, runtime regression checks and separate user release approval. The archived v038 and earlier guides remain historical reference; do not follow their older manual phase sequences for v025.
