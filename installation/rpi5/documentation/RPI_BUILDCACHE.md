## BuildCache Setup for Raspberry Pi 5

### Who do I talk to?

- Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com)

### 1.0 - Preliminaries

This document applies to MOTUS_KIOSK_V7 installed on Raspberry Pi 5 running Raspberry Pi OS (Debian 13 Trixie). It assumes you completed the Raspberry Pi installation and successfully ran the kiosk application.

See the [RPi5 Master Installation Guide v039](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) and [RPi5 maintenance guide](5_MAINTENANCE_RPI.md#buildcache-wrapper) for the standard installation, account configuration, and shared R library.

The V7 installer creates two separate Git checkouts:

- The admin-owned installer checkout, used for privileged installation and system maintenance.
- The kiosk-owned application checkout, used for Shiny and nonprivileged application tasks, including BuildCache.

Although the repository is named MOTUS_KIOSK_V7 on GitHub, the standard RPi5 installer uses the local project directory `MOTUS_KIOSK`. The standard kiosk-owned installation is:

```text
/home/<kiosk-user>/Projects/MOTUS_KIOSK
```

Replace `<kiosk-user>` with the actual configured Linux username. The installer supports nonstandard kiosk usernames; the commands below retrieve the installed account information rather than assuming a particular name.

**BuildCache scheduling is optional.** The RPi5 installer does not automatically create this cron job. Do not rerun the installer to enable it.

### 2.0 - Introduction

The kiosk application utilizes a data cache to improve performance by storing the results of recent data requests in local files. When cached data exceeds the applicable age threshold configured in the kiosk.cfg file, fresh data is requested from motus.org when needed. Depending on the number of detections and how long birds remain at a receiver, some requests to motus.org can take 30–45 seconds or more to complete. This can make the user interface frustrating to use.

One approach to improving responsiveness is to prebuild the cache for a configurable subset of the most recently detected unique tag deployments at each receiver listed in your kiosk.cfg file, including their potentially time-consuming tag detection histories. The assumption is that these tags are among those most frequently accessed by kiosk visitors.

If you rebuild the cache nightly and configure the active cache maximum age to 24 hours, data successfully refreshed by BuildCache should normally be available for reuse during the following day. This depends on the nightly task completing successfully and motus.org returning usable data. Other data may still be fetched on demand. New detections may not appear for a cached receiver until its cache expires or is rebuilt. Similarly, changes to the kiosk's ignore.csv file may not be reflected in previously cached results until those results are refreshed.

A downside is that the cache-building process generates a burst of data requests to motus.org. Excessive automated requests may adversely affect the Motus servers.

The BuildCache.R script can be run nightly to refresh selected receiver and tag detection data. Parameters in kiosk.cfg control the number of recent unique tag deployments selected per receiver and introduce delays between specified data requests. These settings must be chosen carefully to balance kiosk responsiveness against the load on motus.org. Scheduling the task late at night helps keep this activity outside normal kiosk visiting hours.

***WARNING: Over-use of BuildCache may result in restrictions or a block placed on your kiosk's access to data.***

### 3.0 - RPi5 BuildCache Setup

For Raspberry Pi, use the existing Git-tracked wrapper:

```text
installation/rpi5/scripts/Rpi5-BuildCache.sh
```

The wrapper invokes `code/modules/BuildCache.R` using `/usr/bin/Rscript` and establishes the correct working directory from its own location. It uses the shared R package library at `/opt/motus/R-library`, sends standard output and error messages to journald under the tag `motus-buildcache`, and uses a lock to prevent concurrent executions of the wrapper.

The wrapper must run as the configured kiosk account and project owner, never as root or the admin account. No changes to the wrapper or the R script are required for standard nightly scheduling.

**3.1** - Log in as the administrator.

Use an authorized admin SSH session or a terminal on the Raspberry Pi. Perform the administrative commands in the following steps as your administrator account, normally `admin`.

**3.2** - Identify the configured kiosk account and application path.

Load the account information saved by the V7 installer:

```bash
source /usr/local/lib/motus-kiosk/Rpi5-InstallCommon.sh
motus_load_config
```

If either command fails, stop and resolve the installation configuration before proceeding.

Display the values:

```bash
printf 'Kiosk user: %s\nProject: %s\nKiosk directory root: %s\nKiosk name: %s\n' \
    "$KIOSK_USER" "$APP_DIR" "$KIOSKS_DIR" "$KIOSK_NAME"
```

Confirm that `APP_DIR` refers to the kiosk-owned full application checkout, not the admin-owned sparse installer checkout. If you open a new admin terminal later, repeat the two account-loading commands before using these shell variables.

The installed `startup.cfg` determines the active kiosk at runtime. The kiosk name or directory recorded during installation may differ if you subsequently changed the configuration.

**3.3** - Verify the startup configuration, files, and R installation.

Check the actual `startup.cfg` in the application checkout:

```bash
sudo -H -u "$KIOSK_USER" cat "$APP_DIR/startup.cfg"
```

The relevant parameters are:

| Parameter | Required value |
| --- | --- |
| `KiosksPath` | Absolute path to your kiosk installations, normally `/home/<kiosk-user>/Documents/kiosks`. |
| `StartKiosk` | Name of the kiosk whose cache will be built. |
| `KioskCfgFile` | Name of the kiosk configuration file, normally `kiosk.cfg`. |

Verify that the selected kiosk directory, its configuration file, and the configured cache directory exist, and are accessible to the kiosk account. The standard cache directory is `data/cache` within the selected kiosk directory.

Check that the wrapper and R script are present and readable and that R is installed:

```bash
sudo -H -u "$KIOSK_USER" test -r "$APP_DIR/installation/rpi5/scripts/Rpi5-BuildCache.sh" && \
sudo -H -u "$KIOSK_USER" test -r "$APP_DIR/code/modules/BuildCache.R" && \
sudo -H -u "$KIOSK_USER" /usr/bin/Rscript --version
```

If any check fails, resolve it before scheduling the task. The R packages installed by the RPi5 installer must be accessible from the kiosk account. To check the shared library:

```bash
sudo -H -u "$KIOSK_USER" /usr/bin/Rscript -e '.libPaths(); stopifnot("/opt/motus/R-library" %in% .libPaths())'
```

**3.4** - Verify that cron is installed and running.

```bash
command -v crontab
systemctl is-active cron.service
systemctl is-enabled cron.service
```

Expect a path such as `/usr/bin/crontab`, followed by `active` and `enabled`.

If cron is not installed, install the Debian cron package:

```bash
sudo apt update
sudo apt install cron
```

If the service is not enabled or running, enable and start it:

```bash
sudo systemctl enable --now cron.service
```

Verify the service again. This is a system-wide scheduler; do not stop or disable it just to suspend BuildCache, because other jobs may depend on it.

**3.5** - Verify the local time and time zone.

```bash
date
timedatectl status
```

Confirm that the Pi is using the correct local time zone and its clock is correct. The example schedule in this guide runs at 4:00 AM local time. Choose a time outside the site's visiting hours.

**3.6** - Review the kiosk user's existing crontab.

```bash
sudo crontab -u "$KIOSK_USER" -l
```

A message that the user has no crontab is normal for a fresh installation. If entries already exist, preserve unrelated jobs. If an earlier BuildCache entry exists, update it rather than adding a duplicate. Do not schedule the same job in the admin or root crontab, or in a separate system cron file.

**3.7** - Open the kiosk user's crontab for editing.

```bash
sudo crontab -u "$KIOSK_USER" -e
```

If prompted to select an editor, choose nano or the editor you prefer. This command edits and installs the kiosk user's crontab file; it is not necessary to edit files under `/var/spool/cron/crontabs` directly.

**3.8** - Add the nightly schedule.

For a standard RPi5 installation, add the following two lines to the crontab:

```cron
# MOTUS_KIOSK - rebuild selected cache data every night at 4:00 AM
0 4 * * * /bin/bash "$HOME/Projects/MOTUS_KIOSK/installation/rpi5/scripts/Rpi5-BuildCache.sh"
```

Cron supplies the executing user's home directory as `HOME` by default. If your existing crontab overrides HOME, or the application is installed in a nonstandard location, use the actual absolute path to the wrapper instead. The following command prints the appropriate cron entry for the installed project:

```bash
printf '0 4 * * * /bin/bash "%s/installation/rpi5/scripts/Rpi5-BuildCache.sh"\n' "$APP_DIR"
```

Copy the printed entry into the crontab if needed. Do not add both forms.

The five schedule fields are:

| Minute | Hour | Day of month | Month | Day of week |
| --- | --- | --- | --- | --- |
| 0 | 4 | * | * | * |

This means every day at 4:00 AM. For example, change `0 4` to `30 3` to run at 3:30 AM.

Do not include a username field in this per-user crontab entry. Do not put sudo in the scheduled command. Cron executes it as the kiosk user even when that user is not logged in interactively.

**3.9** - Save and verify the crontab.

If using nano, press Ctrl+O, Enter, then Ctrl+X to save and exit. Cron installs the revised crontab automatically. No reboot or cron service restart is required.

Verify the installed entry:

```bash
sudo crontab -u "$KIOSK_USER" -l
systemctl is-active cron.service
```

Confirm that exactly one BuildCache schedule exists, the correct project path is used, and unrelated entries have been retained.

The Pi must be powered on at the scheduled time. Ordinary cron does not replay missed runs after the computer was powered off. This is intentional for nightly cache maintenance: an automatic daytime catch-up could produce unnecessary Motus server traffic during visiting hours.

**3.10** - Understand the wrapper's safeguards and logging.

The current RPi5-BuildCache.sh wrapper:

- Runs Rscript from the top level of the kiosk-owned project, regardless of the directory from which cron invokes it.
- Resolves the actual kiosk account's home directory and uses the shared R library.
- Uses the lock file `$HOME/.cache/motus/buildcache.lock` to prevent overlapping scheduled or manual wrapper executions.
- Logs execution start, completion, elapsed seconds, and the R exit status under the journal tag `motus-buildcache`.
- Returns exit status 75 if another wrapper instance is running, and propagates the Rscript exit status otherwise when it starts the R script.

The lock is deliberately reused; its existence does not mean a cache build is running. Do not delete it while a job might be active. The lock does not coordinate independent Shiny cache operations or direct Rscript calls. Use the wrapper for both scheduled and manual builds.

The wrapper does not create a separate BuildCacheLog file. Use journald to inspect the output. Journal retention is controlled by the installed logging configuration described in the [RPi5 maintenance guide](5_MAINTENANCE_RPI.md#2-logging-and-applicationinstaller-updates).

The existing wrapper does not impose a two-hour timeout. Do not assume cron will stop a long-running task automatically. An overlapping schedule will be skipped by the wrapper lock; investigate unexpectedly long runs before restarting them.

**3.11** - Test the wrapper manually.

Perform this test during a suitable off-hours period. It sends actual data requests to motus.org. Avoid duplicate tests and do not run it immediately before the scheduled start.

From the admin terminal, with the account variables loaded:

```bash
sudo -H -u "$KIOSK_USER" /bin/bash "$APP_DIR/installation/rpi5/scripts/Rpi5-BuildCache.sh"
echo "BuildCache exit status: $?"
```

The command may remain in the foreground for several minutes or longer. Because the wrapper sends both output streams to journald, little or no diagnostic output is expected directly in the terminal while it is running.

In another admin terminal, follow its progress using:

```bash
sudo journalctl -t motus-buildcache -f
```

Press Ctrl+C in the journal-viewing terminal to stop following the log; this does not stop the BuildCache process.

Exit status 0 indicates successful R execution. An exit status of 75 indicates that an existing wrapper instance prevented the test from starting. Review other nonzero statuses and the journal before trying again.

**3.12** - Verify cache generation and the logged result.

Depending on the number of receivers, selected tags, request delays, and availability of motus.org, the task may take a few minutes to half an hour or longer.

After completion, inspect the journal:

```bash
sudo journalctl -t motus-buildcache --since today --no-pager
```

Expected messages for a successful run include:

```text
START: BuildCache at ...
User: <kiosk-user>; working directory: ...
Finished processing all receivers.
SUCCESS: Rscript exited with status 0.
END: ...; elapsed seconds: ...; exit status: 0
```

Verify that the messages belong to the most recent run and that no unresolved data retrieval errors are present. The output from Rscript may include additional diagnostic text on these lines.

Cache files are stored in the directory selected by `startup.cfg` and the kiosk's `CachePath` configuration. For a standard installation:

```text
<KiosksPath>/<StartKiosk>/data/cache
```

Inspect the actual directory. For example, for the original kiosk created by the installer using the standard cache path:

```bash
sudo -H -u "$KIOSK_USER" ls -lt "$KIOSKS_DIR/$KIOSK_NAME/data/cache" | head -20
```

If you subsequently selected another kiosk or changed CachePath, substitute the actual configured directory instead.

New or updated `.Rda` files should have modification times consistent with the test. A successful R exit alone does not prove every remote request succeeded.

**3.13** - Verify unattended cron execution.

A successful manual test does not prove that cron is running the job correctly. After the next scheduled 4:00 AM run, inspect the cron service and BuildCache journal:

```bash
sudo journalctl -u cron.service --since yesterday --no-pager
sudo journalctl -t motus-buildcache --since yesterday --no-pager
```

Acceptance criteria:

- Cron remains enabled and active.
- The cron service records the scheduled command under the configured kiosk account.
- The BuildCache journal shows a START message at approximately the scheduled time, the correct user and project directory, and successful completion with exit status 0.
- No unresolved errors appear in the relevant journal messages.
- Cache files are created or updated as expected.
- The kiosk continues to operate normally.
- The crontab contains exactly one active BuildCache schedule.

You may temporarily change the schedule to a nearby time for an unattended qualification test if waiting for the normal nightly run is impractical. Schedule the test at a suitable off-hours time, allow the job to finish, and restore the production schedule afterward. Do not run both the manual and scheduled tests concurrently.

**3.14** - Verify the cache configuration in kiosk.cfg.

For a nightly cache build, consider configuring the active cache age limit to 24 hours:

```ini
ActiveCacheAgeLimitMinutes=1440
```

Review the other relevant kiosk.cfg parameters:

| Parameter | Example value | Purpose |
| --- | --- | --- |
| `EnableReadCache` | `1` | Allows the kiosk to read cached data. |
| `EnableWriteCache` | `1` | Allows cache results to be written. |
| `CachePath` | `"data/cache"` | Cache directory relative to the selected kiosk directory. |
| `ActiveCacheAgeLimitMinutes` | `1440` | Active cache age limit of 24 hours. |
| `RebuildCacheDelaySeconds` | `10` | Delay in seconds between specified requests to motus.org. |
| `RebuildCacheDepth` | `6` | Maximum number of recent unique tag deployments selected per receiver during the cache build. |

The delay and depth values shown are examples from the current V7 default kiosk.cfg. Choose these settings conservatively, taking into account the number of receivers, task execution time, and the total number of requests to motus.org.

A successful scheduled task does not itself ensure the Shiny application is configured to consume cached data. If you change kiosk.cfg, arrange a deliberate restart of the Shiny application during a suitable maintenance window so that it loads the revised configuration:

```bash
sudo systemctl restart motus-shiny.service
systemctl is-active motus-shiny.service
```

Restarting Shiny interrupts active kiosk sessions. Verify the kiosk display returns to normal operation.

### 4.0 - Maintenance and Troubleshooting

#### 4.1 - Review or change the nightly schedule

From an admin terminal, load the installed account variables as described in Section 3.2, then run:

```bash
sudo crontab -u "$KIOSK_USER" -l
sudo crontab -u "$KIOSK_USER" -e
```

If you prefer to maintain a separate crontab text file, export the existing crontab to a new file (when a crontab exists):

```bash
sudo crontab -u "$KIOSK_USER" -l > "$HOME/motus-kiosk-crontab.txt"
```

Review and edit that complete file, preserving unrelated entries, then install it:

```bash
sudo crontab -u "$KIOSK_USER" "$HOME/motus-kiosk-crontab.txt"
sudo crontab -u "$KIOSK_USER" -l
```

**Important:** Installing a crontab from a file replaces the user's entire crontab. Do not install an empty or incomplete file if the export failed. For a new crontab, use Section 3.7. If another administrator changes the crontab between export and import, reconcile the changes before installing the file. The simpler `crontab -e` method is recommended for routine edits.

#### 4.2 - Suspend or remove the BuildCache schedule

To temporarily suspend the task, edit the kiosk crontab and add a leading `#` to the BuildCache schedule line. Remove only that entry to permanently disable scheduling; preserve unrelated entries.

Commenting out an entry prevents future scheduled launches but does not stop a currently running process. Do not use `crontab -r` or disable the system-wide cron service, as this would affect unrelated scheduled jobs.

#### 4.3 - Diagnose a failed or missing run

| Symptom | Check |
| --- | --- |
| No scheduled run | Correct kiosk-user crontab, enabled cron service, system time and power uptime. Review the cron journal. |
| Cron runs but no BuildCache messages | Confirm the wrapper path, account permissions and cron's HOME setting; check the cron journal and execute the wrapper manually. |
| R package error | Verify the kiosk account can load required packages from `/opt/motus/R-library`; use the RPi5 maintenance guidance. |
| Missing or unchanged cache files | Check the actual active startup.cfg, kiosk.cfg, cache write setting, file ownership, cache path and Motus request errors. |
| Wrapper skips an execution (exit 75) | Another wrapper instance already holds the lock. Allow it to finish or investigate the running job. |
| Job takes unexpectedly long | Follow the BuildCache journal, inspect remote request errors and consider the configured rebuild depth and delays. Avoid repeatedly rerunning the job. |

The wrapper uses the same kiosk data as Shiny. Avoid running BuildCache during peak visitor hours or during application updates. It is not necessary to stop the Shiny service for a normal scheduled cache build.

### 5.0 - References

- [RPi5 master installation guide v039](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md)
- [RPi5 maintenance — BuildCache wrapper](5_MAINTENANCE_RPI.md#buildcache-wrapper)
- [Rpi5-BuildCache.sh](../scripts/Rpi5-BuildCache.sh)
- [BuildCache.R](../../../code/modules/BuildCache.R)
- [Debian Trixie crontab(1) manual](https://manpages.debian.org/trixie/cron/crontab.1.en.html)

This document describes the existing V7 wrapper and cron configuration; it does not install or modify cron automatically. Validate the schedule on the target Raspberry Pi before relying on it in production.
