# Motus Kiosk system architecture | Design

This document is for maintainers who need to understand how the application, display browser, host operating system and Motus data service fit together. The diagram comes from the original kiosk design documentation.

![KioskArchitectureRev2](./md_images/BUILDING_KioskArchitectureRev2.png)

## Components

| Component | Responsibility |
| --- | --- |
| R and Shiny | Run the dashboard, build the UI, fetch Motus data and maintain the local cache. RStudio supports development and manual testing. |
| OpenKiosk | Displays the local Shiny URL in a controlled full-screen session. |
| Host operating system | Starts Shiny at boot and starts the display session when the kiosk user logs in. |
| Motus | Supplies the public summary-level detections used by the app. See the [Motus Collaboration Policy](https://motus.org/policy/). |
| Site configuration and assets | Select the active kiosk via `startup.cfg`. Individual `kiosk.cfg` files, HTML and images live under the selected kiosk directory. |

## Startup across platforms

| Responsibility | Windows | Debian / Raspberry Pi 5 |
| --- | --- | --- |
| Start Shiny at boot | Windows Task Scheduler and the startup batch file | systemd and `motus-shiny.service` |
| Launch OpenKiosk | Windows autologin and kiosk shell configured by PowerShell | LightDM autologin, Labwc wrapper, v023 supervisor |
| Diagnose server startup | Scheduled task result and site logs | systemd service status and journal; motus-openkiosk journal tag |

The public-display connection is local. Shiny makes the data requests to Motus and uses the active kiosk’s cache to reduce repeated retrievals. Cache freshness, Motus timeout and availability checks are application settings. See [configuration](2_CONFIGURATION_GUIDE_SHARED.md) and [shared maintenance](5_MAINTENANCE_SHARED.md).

See the repository’s `DEVELOPERS_README.md` for work on the application itself and [Start here](1_START_HERE_SHARED.md) for installation.

### Raspberry Pi 5 startup/recovery design (v023)

LightDM → Labwc wrapper → root-installed supervisor → local Shiny HTTP readiness → OpenKiosk. The supervisor monitors persistent local HTTP failures, Shiny InvocationID and browser exit; displays root-owned artwork; relaunches only the browser when ready; and restores the maintenance desktop on normal exit. Systemd separately restarts Shiny after an unexpected termination. It does not restart a deliberately stopped service. Motus.org availability is handled by R code, not the local readiness monitor. No extra recovery HTTP service is installed. Shared R packages are maintained unprivileged in /opt/motus/R-library by both trusted accounts. AMD64 implementation remains a separate development task.

Wi-Fi power saving is disabled for AC-powered kiosks. The optional Wi-Fi-profile-bound recovery timer detects disconnected wlan0 and retries without restarting NetworkManager. See [RPi maintenance — Wi-Fi recovery](5_MAINTENANCE_RPI.md#wifi-recovery) and [RPi5 cache maintenance](5_MAINTENANCE_RPI.md#buildcache-wrapper).

The v025 installer coordinates setup and deliberate reboot checkpoints only; it does not introduce another runtime service. See [master guide v039](../docs/MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) for installation and [RPi maintenance](5_MAINTENANCE_RPI.md) for operations.
