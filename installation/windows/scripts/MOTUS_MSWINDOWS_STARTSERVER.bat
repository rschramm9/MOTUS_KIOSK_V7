@echo off
setlocal EnableDelayedExpansion

REM -----------------------------------------------------------------------
REM   MOTUS_MSWINDOWS_STARTSERVER.bat
REM   Version 2.0  23-Dec-2025
REM   Version 2.1  31-Dec-2026 Take SCRIPTS_PATH from a command line argument
REM
REM   Purpose: A Windows .bat file to run R that starts the 
REM   MOTUS_KIOSK shiny app at computer startup.
REM

REM   Usage: MOTUS_MSWINDOWS_STARTSERVER.bat "<MOTUS_KIOSK_installation_path>" [port]
REM
REM   Argument 1: Full path to the MOTUS_KIOSK installation directory.
REM               This argument is required.
REM               Enclose the path in double quotes.
REM
REM   Argument 2: Network port on which the Shiny server will listen.
REM               This argument is optional and defaults to 8081.
REM               Valid port numbers are 1 through 65535.
REM
REM   Examples:
REM   MOTUS_MSWINDOWS_STARTSERVER.bat "C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7"
REM   MOTUS_MSWINDOWS_STARTSERVER.bat "C:\Users\MOTUS_USER\Projects\MOTUS_KIOSK_V7" 8082
REM
REM   When configuring Windows Task Scheduler, specify the installation
REM   path and optional port number in the "Add arguments (optional)" field.
REM  
REM   Configure this script to be run manually in a cmd.exe window
REM   or run it at computer startup by the Windows Task Scheduler
REM
REM   When configuring Windows Task Scheduler, specify the installation
REM   path in the "Add arguments (optional)" field.
REM

REM -----------------------------------------------------------------------

REM  The MOTUS_KIOSK installation path must be provided as a
REM  command-line argument (see Usage above) . The optional settings below can be
REM  customized for non-standard installations.

REM -----------------------------------------------------------------------
REM --- You can override the following items for non-standard configurations.
REM -----------------------------------------------------------------------


REM --- Obtain the MOTUS_KIOSK installation path from argument 1
set "SCRIPTS_PATH=%~1"

if not defined SCRIPTS_PATH (
    echo ERROR: MOTUS_KIOSK installation path not specified.
    exit /b 1
)

if not exist "%SCRIPTS_PATH%\." (
    echo ERROR: MOTUS_KIOSK installation directory not found.
    exit /b 1
)


REM --- Obtain the optional server port from argument 2
REM --- Default to 8081 if not specified
set "PORT_NUMBER=%~2"

if not defined PORT_NUMBER set "PORT_NUMBER=8081"

REM --- Validate that the port contains only decimal digits
set "PORT_CHECK=!PORT_NUMBER!"
for %%D in (0 1 2 3 4 5 6 7 8 9) do set "PORT_CHECK=!PORT_CHECK:%%D=!"

if not "!PORT_NUMBER:~5,1!"=="" set "PORT_CHECK=INVALID"
if "!PORT_NUMBER:~0,1!"=="0" set "PORT_CHECK=INVALID"

if defined PORT_CHECK (
    echo ERROR: Invalid port number. Specify an integer from 1 to 65535.
    exit /b 1
)

if !PORT_NUMBER! GTR 65535 (
    echo ERROR: Port number exceeds 65535.
    exit /b 1
)

REM --- set this if you want to see debug output to console
REM --- DEBUG_MODE=1 for ON or 0 for OFF for
set "DEBUG_MODE=1"

REM Specify the log file name for stderr and stdout output

REM this would create a uniquew timestamp the logfile so it never gets overwitten
REM set "LOG_NAME=MotusKioskLog_%date:~10,4%%date:~4,2%%date:~7,2%_%time:~0,2%%time:~3,2%%time:~6,2%.txt"

REM This form will create a logfile name  with the hour appended.  Then if it
REM already exists from a prior run, it will delete the previous file
REM Extract the hour from %time% (the first two characters)

REM for /f "tokens=1 delims=:" %%A in ("%time%") do set "hour_number=%%A"
REM set "LOG_NAME=MotusKioskLog_%hour_number%.txt"


REM this form will create logfile name using the day of month
REM well suited to nightly runs where you only want to keep a month worth of logs
REM  for system dates in of form:Wed 01/15/2025 the day of month is token 3

for /f "tokens=3 delims=/- " %%A in ("%date%") do set "DAY_OF_MONTH=%%A"
set "LOG_NAME=MotusKioskLog_dom%DAY_OF_MONTH%.txt"


REM -----------------------------------------------------------------------
REM --- You should not need to modify below this line
REM -----------------------------------------------------------------------

REM --- define a macro for debug output to console
set "DEBUG_ECHO=if "%DEBUG_MODE%"=="1" echo"


REM -----------------------------------------------------------------------
REM --- Read the kiosks startup.cfg file to get kiosk name and
REM --- Set path to log file directory
REM -----------------------------------------------------------------------

REM --- make sure to use DOS file separators (backslash)
set "SCRIPTS_PATH=%SCRIPTS_PATH:/=\%"

REM --- read the startup.cfg that will point us to the target kiosk
set "CFG_FILE=%SCRIPTS_PATH%\startup.cfg"

echo Reading startup cfg from: %CFG_FILE%

REM --- Ensure config file exists ---
if not exist "%CFG_FILE%" (
  echo ERROR: Config file not found: "%CFG_FILE%"
  exit /b 1
)
REM -- Read it and extract target key/value pairs
for /f "usebackq tokens=1,* delims==" %%A in ("%CFG_FILE%") do (
  REM Skip blank lines and comment lines
  if not "%%A"=="" if not "%%A:~0,1%"=="#" (

    set "KEY=%%A"
    set "VAL=%%B"

    REM Strip surrounding quotes
    set "VAL=!VAL:"=!"

    if /i "!KEY!"=="KiosksPath" set "KIOSKS_PATH=!VAL!"
    if /i "!KEY!"=="StartKiosk" set "KIOSK_NAME=!VAL!"
  )
)

REM --- Validate required values ---
if not defined KIOSKS_PATH (
  echo ERROR: KiosksPath not defined in %CFG_FILE%
  exit /b 1
)

if not defined KIOSK_NAME (
  echo ERROR: StartKiosk not defined in %CFG_FILE%
  exit /b 1
)

REM --- Show results (debug) ---
%DEBUG_ECHO% KIOSKS_PATH=%KIOSKS_PATH%
%DEBUG_ECHO% KIOSK_NAME=%KIOSK_NAME%

set "LOGS_PATH=%KIOSKS_PATH%\%KIOSK_NAME%\logs"
REM make sure to use DOS file separators
set "LOGS_PATH=%LOGS_PATH:/=\%"
%DEBUG_ECHO% LOGS_PATH=%LOGS_PATH%

REM -----------------------------------------------------------------------
REM ---  R.exe  SETUP AND TESTS ------
REM -----------------------------------------------------------------------

REM --- Set the path to R were we will find Rscript.exe
REM --- Get R_HOME from registry (use the 64-bit view explicitly)

%DEBUG_ECHO%  Get path to R from the Registry
for /f "tokens=2,*" %%A in ('
  reg query "HKLM\Software\R-core\R" /v InstallPath /reg:64 2^>nul ^| find /i "InstallPath"
') do set "R_HOME=%%B"

%DEBUG_ECHO%  R_HOME=[%R_HOME%]
if not defined R_HOME (
  echo ERROR: R_HOME not found in registry.
  exit /b 1
) else ( %DEBUG_ECHO% "R_HOME found OK" )

set "R_EXE=%R_HOME%\bin\R.exe"
if exist "%R_HOME%\bin\x64\R.exe" set "R_EXE=%R_HOME%\bin\x64\R.exe"

%DEBUG_ECHO% R_EXE=[%R_EXE%]

%DEBUG_ECHO%  Checking for Rscript.exe: "%R_EXE%"
if not exist "%R_EXE%" (
  echo ERROR: R.exe not found at that path.
  echo Listing "%R_HOME%\bin" if it exists:
  dir "%R_HOME%\bin" 2>nul
  exit /b 1
) else ( %DEBUG_ECHO% R_EXE exists.)

%DEBUG_ECHO% Testing to see if R is runnable directly:
"%R_HOME%\bin\R.exe" --version
if errorlevel 1 (
  echo ERROR: R failed to run
  exit /b 1
) else (
  %DEBUG_ECHO% SUCCESS: R.exe exists and can be run.
)

%DEBUG_ECHO% [%SCRIPTS_PATH%]

REM -- Specify the log file name for stderr and stdout output
set "LOG_FILE=%LOGS_PATH%\%LOG_NAME%

REM R.exe wants linux style - this converts DOS to LINUX
set "LINUX_SCRIPTS_PATH=%SCRIPTS_PATH:\=/%"
echo Starting the server now on localhost port %PORT_NUMBER%
cmd /c ""%R_EXE%" -e "shiny::runApp('%LINUX_SCRIPTS_PATH%',port=%PORT_NUMBER%)"" > "%LOG_FILE%" 2>&1

REM Capture exit code immediately after Rscript
set "RC=%ERRORLEVEL%"

if not "%RC%"=="0" (
    echo ERROR: R script execution failed. See log: "%LOG_FILE%"
    >> "%LOG_FILE%" echo ERROR: R script execution failed. Exit code %RC%
    exit /b %RC%
) else (
    echo SUCCESS: Rscript executed successfully.
    >> "%LOG_FILE%" echo SUCCESS: Rscript executed successfully. Exit code %RC%
    exit /b 0
)

EXIT /B "%RC%"
