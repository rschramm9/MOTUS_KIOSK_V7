## BuildCache Setup for MS Windows

### Who do I talk to?

- Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com)

### 1.0 - Preliminaries

BuildCache setup is different between Microsoft Windows and Linux variants such as Raspberry Pi 5. This document is specific to Microsoft Windows. If you are installing on a different operating system, refer to the installation documentation for that operating system.

This document applies to MOTUS_KIOSK_V7. The standard installation assumes the Windows kiosk username is `MOTUS_USER` and the project is installed in:

```text
C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7
```

If your username, project directory name, or installation location differs, substitute the actual installation path wherever the standard path is used in these instructions.

The V7 Windows batch file accepts the installation directory as a required command-line argument. You do not need to edit the batch file for a nonstandard installation path.

These instructions assume you have successfully installed and run the MOTUS_KIOSK application, installed the required R packages, and configured your kiosk.

### 2.0 - Introduction

The kiosk application utilizes a data cache to improve performance by storing the results of recent data requests in local files. When cached data exceeds the applicable age threshold configured in the kiosk.cfg file, fresh data is requested from motus.org when needed. Depending on the number of detections and how long birds remain at a receiver, some requests to motus.org can take 30–45 seconds or more to complete. This can make the user interface frustrating to use.

One approach to improving responsiveness is to prebuild the cache for a configurable subset of the most recently detected unique tag deployments at each receiver listed in your kiosk.cfg file, including their potentially time-consuming tag detection histories. The assumption is that these tags are among those most frequently accessed by kiosk visitors.

If you rebuild the cache nightly and configure the active cache maximum age to 24 hours, data successfully refreshed by BuildCache should normally be available for reuse during the following day. This depends on the nightly task completing successfully and motus.org returning usable data. Other data may still be fetched on demand. New detections may not appear for a cached receiver until its cache expires or is rebuilt. Similarly, changes to the kiosk's ignore.csv file may not be reflected in previously cached results until those results are refreshed.

A downside is that the cache-building process generates a burst of data requests to motus.org. Excessive automated requests may adversely affect the Motus servers.

The BuildCache.R script can be run nightly to refresh selected receiver and tag detection data. Parameters in kiosk.cfg control the number of recent unique tag deployments selected per receiver and introduce delays between specified data requests. These settings must be chosen carefully to balance kiosk responsiveness against the load on motus.org. Scheduling the task late at night helps keep this activity outside normal kiosk visiting hours.

***WARNING: Over-use of BuildCache may result in restrictions or a block placed on your kiosk's access to data.***

### 3.0 - Windows BuildCache Setup

The `code/modules/BuildCache.R` script in the MOTUS_KIOSK project can be run nightly using the Windows batch file `MOTUS_MSWINDOWS_BUILDCACHE.bat`, launched through **Windows Task Scheduler**. This is similar to how the kiosk server is started at computer startup on Windows.

**3.1** - Log in to Windows using the administrator account (typically Admin in a standard kiosk installation).

**3.2** - Identify the full path to the directory in which you installed the MOTUS_KIOSK project.

For a standard installation, this is:

```text
C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7
```

If you used a nonstandard username, project directory name, or installation location, substitute your actual installation path throughout the following instructions.

The batch file is located in the project's `installation\windows\scripts` directory. It does not need to be modified for a different installation path. You will pass that path to the batch file when configuring the scheduled task.

**3.3** - Verify the project's startup.cfg file and kiosk directories.

Your startup.cfg file in the root of the MOTUS_KIOSK project should already be configured if you have successfully run the kiosk application. The batch file reads these settings:

| Parameter | Required value |
| --- | --- |
| `KiosksPath` | Absolute path to the directory containing your kiosk installations. For example, `C:/Users/MOTUS_USER/Documents/kiosks`. Do not use a relative path or a path beginning with `~`. |
| `StartKiosk` | The name of the kiosk whose cache will be built. |
| `KioskCfgFile` | The name of the kiosk configuration file, normally `kiosk.cfg`. |

Verify that the selected kiosk directory, its configuration file, its `logs` directory, and the cache directory configured in kiosk.cfg already exist. The standard cache directory is `data/cache` within the selected kiosk directory.

Verify that the account used to run the scheduled task has read access to the project and kiosk configuration files, write access to the logs and cache directories, and access to the required R installation and packages.

**3.4** - Use the Windows desktop search box to find Task Scheduler (or locate its icon on the taskbar). Right-click and choose **Run as administrator**.

**3.5** - In Task Scheduler, select **Task Scheduler Library** in the left navigation panel.

**3.6** - In the Task Scheduler main menu, select **Action > Create Task** (not Create Basic Task).

**3.7** - On the **"General"** tab:

- Name the task: `MOTUS_MSWINDOWS_BUILDCACHE_TASK`
- Leave the Location field at its default value (the root backslash).
- Enter a short description, for example: "Rebuild the MOTUS_KIOSK data cache nightly."
- Verify that the task is configured to run under the Admin account (for example, `ComputerName\Admin`), or the designated account for your installation. **NOTE the use if the Windows forward slash character!**  That account must have access to the required R packages, project files, and writable kiosk directories.
- Select **Run whether user is logged on or not**.
- Leave **Do not store password** unchecked so that the task can use its account credentials and is not restricted to local resources.
- **Run with highest privileges** is not required by BuildCache itself; leave it unchecked unless your installation specifically requires elevation.

**3.8** - On the **"Triggers"** tab:

- Click the "New" button.
- In the "Begin the task" dropdown, select "On a schedule".
- Select "Daily".
- Set "Recur every" to 1 day.
- Set the first start date to tomorrow and choose an off-hours start time, for example 4:00 AM.
- Make sure "Enabled" is checked.
- Press "OK" to save the trigger.

**3.9** - On the **"Actions"** tab:

- Click the "New" button.
- Set the "Action" dropdown to "Start a program".
- In the "Program/script" field, use the Browse button to locate and select the following batch file for a standard installation:

  ```text
  C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7\installation\windows\scripts\MOTUS_MSWINDOWS_BUILDCACHE.bat
  ```

- In the "Add arguments (optional)" field, enter the full path to the MOTUS_KIOSK installation directory, enclosed in double quotes:

  ```text
  "C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7"
  ```

  **IMPORTANT:** Although Windows Task Scheduler labels this field optional, the installation path argument is required by the V7 batch file. The script will terminate with an error if this argument is missing or the specified installation directory does not exist.

- In the "Start in (optional)" field, enter the MOTUS_KIOSK installation directory without surrounding quotation marks:

  ```text
  C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7
  ```

- If you used a nonstandard installation location, substitute the actual paths in all three fields.
- Press "OK" to save the action.

**3.10** - On the **"Conditions"** tab:

- Uncheck "Start the task only if the computer is idle".
- Uncheck "Start the task only if the computer is on AC power".
- If the kiosk is permitted to sleep, consider checking "Wake the computer to run this task" so that the scheduled task can run at night. Wake capability depends on the computer and its power settings.
- A kiosk that remains powered on and awake does not need the wake option.

**3.11** - On the "Settings" tab:

Configure the following settings:

| Setting | Recommended value |
| --- | --- |
| Allow task to be run on demand | Checked |
| Run task as soon as possible after a scheduled start is missed | Unchecked |
| Stop the task if it runs longer than | Checked; select 2 hours |
| If the running task does not end when requested, force it to stop | Checked |
| If the task is already running, then the following rule applies | Do not start a new instance |

The missed-start recovery option is left unchecked intentionally to avoid automatically rebuilding the cache during normal kiosk operating hours.

Selecting "Do not start a new instance" avoids interrupting an active cache build or starting a second copy of the same scheduled task. The two-hour runtime limit provides a safeguard against a task that fails to terminate; if this limit is reached, investigate the cause before increasing the limit or rerunning the task.

**3.12** - Click the final "OK" button to create the task. When Windows prompts for credentials, enter the password of the account designated to run the task.

Verify that the new task appears in Task Scheduler Library and is enabled. Its Next Run Time should show the scheduled start time.

**3.13** - Test the task from within Task Scheduler.

The manual test sends actual requests to motus.org. Perform it at a suitable time and avoid repeated or overlapping test runs.

- Select `MOTUS_MSWINDOWS_BUILDCACHE_TASK`.
- Right-click and select "Run".
- Verify that the task status changes to "Running".
- In the selected kiosk's `logs` directory, look for a new or updated `BuildCacheLog_dom<day>.txt` log file (the filename includes the day of the month).
- In the configured cache directory, look for new or updated `.Rda` data files.

For a standard kiosk directory layout, these locations are:

```text
<KiosksPath>\<StartKiosk>\logs
<KiosksPath>\<StartKiosk>\data\cache
```

Replace `<KiosksPath>` and `<StartKiosk>` with the actual values from startup.cfg. The second path assumes `CachePath="data/cache"` in kiosk.cfg.

Depending on the number of receivers configured, their tag detections, the cache rebuilding parameters, and the responsiveness of motus.org, the task may take a few minutes to half an hour or longer.

Periodically refresh Task Scheduler Library. When the task completes, its status should change from "Running" to "Ready". Note that this status change alone does not confirm that the task succeeded.

Verify the following acceptance criteria:

- The task returns to "Ready".
- The "Last Run Result" column reports `0x0`, indicating that the batch file returned a successful exit code.
- The log file shows a completion message from BuildCache.R:

  ```text
  Finished processing all receivers.
  ```

- The log also shows the successful exit message from the batch file:

  ```text
  SUCCESS: Rscript executed successfully. Exit code 0
  ```

- New or updated cache files have modification times consistent with the test run.
- Review the log for unresolved errors, including failures to retrieve Motus data. A successful process exit alone does not guarantee that every data request succeeded.
- Confirm that the task remains enabled with the correct Next Run Time.

If the task fails, inspect the Last Run Result, the task's History tab (enable task history if necessary), and the BuildCache log. The batch file may fail before the log can be initialized if the installation path, configuration, R installation, or log directory is incorrect. In that case, use the manual command-line test in Section 4.0 to see the initial diagnostic output.

**3.14** - Verify the cache configuration in kiosk.cfg.

For a nightly cache build, consider configuring the active cache age limit to 24 hours:

```ini
ActiveCacheAgeLimitMinutes=1440
```

Also review these related parameters:

| Parameter | Example value | Purpose |
| --- | --- | --- |
| `EnableReadCache` | `1` | Allows the kiosk to read cached data. |
| `EnableWriteCache` | `1` | Allows cache results to be written. |
| `CachePath` | `"data/cache"` | Cache directory relative to the selected kiosk directory. |
| `ActiveCacheAgeLimitMinutes` | `1440` | Active cache age limit of 24 hours. |
| `RebuildCacheDelaySeconds` | `10` | Delay in seconds between specified requests to motus.org. |
| `RebuildCacheDepth` | `6` | Maximum number of recent unique tag deployments selected per receiver during the cache build. |

The delay and depth values shown are examples from the V7 default kiosk.cfg. Choose these settings conservatively, considering the number of receivers, task execution time, and the total requests made to motus.org. A successful scheduled task does not by itself ensure that the kiosk is configured to use its cached data.

After making any changes to kiosk.cfg, restart the running kiosk Shiny application if necessary for it to load the new configuration.

### 4.0 - Optional Manual Execution and Troubleshooting

The batch file can also be run directly from a Windows Command Prompt (cmd.exe). This is useful for debugging configuration issues independently of Task Scheduler.

**WARNING: Do not run the manual test while the scheduled cache build is already running, as this would cause overlapping requests and potentially concurrent cache writes.**

1. Open a Command Prompt using the account that will run the scheduled task, if practical.
2. Change to the MOTUS_KIOSK project directory:

   ```bat
   cd /d "C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7"
   ```

3. Execute the batch file with the required installation path argument:

   ```bat
   installation\windows\scripts\MOTUS_MSWINDOWS_BUILDCACHE.bat "C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7"
   ```

   For a nonstandard installation, substitute the actual installation path in both commands.

4. When the batch file completes, check its exit code:

   ```bat
   echo %ERRORLEVEL%
   ```

   A result of `0` indicates a successful process exit; a nonzero result indicates an error.

The batch file's `DEBUG_MODE` is enabled by default. Its preliminary diagnostics are displayed in the Command Prompt, while output from BuildCache.R is written to the kiosk's log file. Check both the console output and the log when troubleshooting.



### 5.0 - References

- [Microsoft Learn: Troubleshoot issues with scheduled tasks not running](https://learn.microsoft.com/en-us/troubleshoot/windows-server/system-management-components/troubleshoot-scheduled-tasks-not-running)
- [Microsoft Learn: Task Scheduler multiple-instance policy](https://learn.microsoft.com/en-us/windows/win32/taskschd/tasksettings-multipleinstances)
