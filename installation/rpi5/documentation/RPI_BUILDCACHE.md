# BuildCache Setup on Raspberry Pi 5

### 1.0 - Preliminaries

BuildCache setup is different between Microsoft Windows and Linux variants such as Raspberry Pi 5. 

**This document is specific to Raspberry Pi.** If you are installing on a different operating system, refer to the installation documentation for that operating system.

This document applies to MOTUS_KIOSK_V7. The standard installation assumes the kiosk username is `MOTUS_USER` and the project is installed in:

```text
/Users/MOTUS_USER/Projects/MOTUS_KIOSK_V7
```

If your username, project directory name, or installation location differs, substitute the actual installation path wherever the standard path is used in these instructions.

These instructions assume you have successfully installed and run the MOTUS_KIOSK_V7 application, installed the required R packages, and configured your kiosk.

### 2.0 - Introduction

The kiosk application utilizes a data cache to improve performance by storing the results of recent data requests in local files. When cached data exceeds the applicable age threshold configured in the kiosk.cfg file, fresh data is requested from motus.org when needed. Depending on the number of detections and how long birds remain at a receiver, some requests to motus.org can take 30–45 seconds or more to complete. This can make the user interface frustrating to use.

One approach to improving responsiveness is to prebuild the cache for a configurable subset of the most recently detected unique tag deployments at each receiver listed in your kiosk.cfg file, including their potentially time-consuming tag detection histories. The assumption is that these tags are among those most frequently accessed by kiosk visitors.

If you rebuild the cache nightly and configure the active cache maximum age to 24 hours, data successfully refreshed by BuildCache should normally be available for reuse during the following day. This depends on the nightly task completing successfully and motus.org returning usable data. Other data may still be fetched on demand. New detections may not appear for a cached receiver until its cache expires or is rebuilt. Similarly, changes to the kiosk's ignore.csv file may not be reflected in previously cached results until those results are refreshed.

A downside is that the cache-building process generates a burst of data requests to motus.org. Excessive automated requests may adversely affect the Motus servers.

The BuildCache.R script can be run nightly to refresh selected receiver and tag detection data. Parameters in kiosk.cfg control the number of recent unique tag deployments selected per receiver and introduce delays between specified data requests. These settings must be chosen carefully to balance kiosk responsiveness against the load on motus.org. Scheduling the task late at night helps keep this activity outside normal kiosk visiting hours.

***WARNING: Over-use of BuildCache may result in restrictions or a block placed on your kiosk's access to data.***



The RPi BuildCache is run by the linux service "cron"  The cron schedule below runs daily at 4:00 a.m. local time.  You can select other execution times.

## 1. Check the cron service

From an administrator terminal on the RPi, run:

```bash
systemctl status cron.service --no-pager
```

If the unit is missing, install cron with `sudo apt install cron`. If cron is inactive or disabled, run `sudo systemctl enable --now cron.service`.

## 2. Review the crontab file

Open a shell as the configured kiosk user. Substitute your kiosk username for MOTUS_USER if it differs.

```bash
sudo -iu MOTUS_USER
cd "$HOME/Projects/MOTUS_KIOSK_V7"
cat installation/rpi5/resources/Rpi5-BuildCache.crontab
crontab -l
```

The file in `resources` contains the nightly schedule. A “no crontab” message is normal on a fresh installation. Installing from a file replaces the kiosk user's entire crontab. If jobs already exist, copy the resource file to a site-specific file, carry over any unrelated entries, and use that file in the install command below. Keep only one BuildCache entry.

## 3. Install the schedule and run BuildCache once

In the same kiosk-user shell, run:

```bash
crontab installation/rpi5/resources/Rpi5-BuildCache.crontab
crontab -l
/bin/bash installation/rpi5/scripts/Rpi5-BuildCache.sh
```

Confirm the listing shows the 4:00 a.m. entry. The last command runs BuildCache immediately using the same wrapper cron will run. 

To review the output from an administrator terminal, run `sudo journalctl -t motus-buildcache -n 50 --no-pager`

