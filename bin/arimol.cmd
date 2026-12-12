@echo off
rem arimol.cmd: run arimol, TexMol as an Ariadne application, in an Ariadne host, on Windows.
rem
rem   arimol [--no-python] [--terminal] [--offline] [--dry-run] [host flags...] [-- FILE-or-URI...]
rem   arimol --app PROG.py [--terminal] [--offline] [--dry-run] [host flags...] [-- program args...]
rem
rem As bin/arimol does elsewhere: `ariglx run` on share\arimol\main.ari, in a window, with Python
rem (the console, extensions named in ARIMOL_EXTENSIONS, Python programs in arimol's context);
rem --no-python runs the stock arigl instead; --terminal draws it in the console; --app PROG.py
rem runs a Python program in arimol's context (ariglx run PROG.py, share\arimol\python on its
rem sys.path).
rem
rem The host may reach the RCSB's three services, for File > Search the PDB (libcvc's
rem mol/rcsb.ari): search.rcsb.org, data.rcsb.org and files.rcsb.org, over https, and nothing else.
rem --offline leaves the network off.
rem
rem Other options go to the host before the document; arguments after -- are the datasets to open
rem (a relative path is made absolute), or with --app the program's.
rem The documents are in <prefix>\share\arimol, <prefix> being this script's directory's parent.
rem ariglx and arigl come from <prefix>\bin, else PATH; ARIMOL_ARIGL names another.
setlocal EnableExtensions DisableDelayedExpansion

set "ME=arimol"
for %%I in ("%~dp0..") do set "PREFIX=%%~fI"
set "SHARE=%PREFIX%\share\arimol"
if not exist "%SHARE%\main.ari" (
  echo %ME%: arimol's documents are not in %SHARE% 1>&2
  exit /b 2
)

set "NOPYTHON="
set "APP="
set "MODE="
set "NET= --net-allow https://search.rcsb.org --net-allow https://data.rcsb.org --net-allow https://files.rcsb.org"
set "DRYRUN="
set "HOSTARGS="
set "DOCARGS="

:parse
if "%~1"=="" goto parsed
if "%~1"=="--" goto docargs
if /i "%~1"=="--no-python" (
  set "NOPYTHON=1"
  shift
  goto parse
)
if /i "%~1"=="--app" (
  if "%~2"=="" (
    echo %ME%: --app needs a program ^(--app PROG.py^) 1>&2
    exit /b 2
  )
  set "APP=%~f2"
  shift
  shift
  goto parse
)
if /i "%~1"=="--terminal" (
  set "MODE= --terminal"
  shift
  goto parse
)
if /i "%~1"=="--offline" (
  set "NET="
  shift
  goto parse
)
if /i "%~1"=="--dry-run" (
  set "DRYRUN=1"
  shift
  goto parse
)
if /i "%~1"=="-h" goto usage
if /i "%~1"=="--help" goto usage
set HOSTARGS=%HOSTARGS% %1
shift
goto parse

:docargs
shift
:docargs_loop
if "%~1"=="" goto parsed
if defined APP goto docarg_as_given
call :dataset_arg %1
goto docarg_next
:docarg_as_given
set DOCARGS=%DOCARGS% %1
:docarg_next
shift
goto docargs_loop

rem A dataset argument: an existing path made absolute; a URI or anything else as given.
:dataset_arg
echo(%~1| findstr /c:"://" >nul && goto dataset_as_given
if not exist "%~1" goto dataset_as_given
set DOCARGS=%DOCARGS% "%~f1"
exit /b 0
:dataset_as_given
set DOCARGS=%DOCARGS% %1
exit /b 0

:parsed
rem (Labels, not blocks, where a path is expanded: a path with parentheses ends a block.)
if not defined APP goto app_checked
if defined NOPYTHON goto app_no_python
if exist "%APP%" goto app_checked
echo %ME%: --app: no program %APP% 1>&2
exit /b 2
:app_no_python
echo %ME%: --app runs a Python program: it needs ariglx, not --no-python 1>&2
exit /b 2
:app_checked
set "NAME=ariglx"
if defined NOPYTHON set "NAME=arigl"
set "HOST="
if not defined ARIMOL_ARIGL goto find_host
set "HOST=%ARIMOL_ARIGL%"
if exist "%ARIMOL_ARIGL%" goto have_host
echo %ME%: ARIMOL_ARIGL names %ARIMOL_ARIGL%, which is not a program 1>&2
exit /b 2
:find_host
set "HOST=%PREFIX%\bin\%NAME%.exe"
if exist "%HOST%" goto have_host
set "HOST="
for %%P in (%NAME%.exe) do set "HOST=%%~$PATH:P"
if defined HOST goto have_host
echo %ME%: %NAME% is not installed: looked in %PREFIX%\bin and on PATH ^(cvcpkg install %NAME%^) 1>&2
if not defined NOPYTHON echo %ME%: or --no-python for the stock arigl 1>&2
exit /b 2
:have_host

if defined APP goto cmdline_app
set CMDLINE="%HOST%" run%MODE%%NET%%HOSTARGS% "%SHARE%\main.ari"%DOCARGS%
goto cmdline_done
:cmdline_app
set CMDLINE="%HOST%" run%MODE%%NET% --python-path "%SHARE%\python"%HOSTARGS% "%APP%"%DOCARGS%
:cmdline_done

if not defined DRYRUN goto run
echo(%CMDLINE%
exit /b 0
:run
%CMDLINE%
exit /b %ERRORLEVEL%

:usage
echo usage: %ME% [--no-python] [--terminal] [--offline] [--dry-run] [host flags...] [-- FILE-or-URI...]
echo        %ME% --app PROG.py [--terminal] [--offline] [--dry-run] [host flags...] [-- program args...]
echo.
echo   --no-python    run in the stock arigl: no Python console, extensions or programs
echo   --app PROG.py  run a Python program in arimol's context (ariglx run PROG.py)
echo   --terminal     draw in the console (run --terminal)
echo   --offline      no network (else the host may reach the RCSB's PDB services)
echo   --dry-run      print the host command instead of running it
echo   -h, --help     this help
echo.
echo Other options go to the host (ariglx, or arigl) before the document. Arguments
echo after -- are the datasets to open, or with --app the program's arguments.
echo Extensions: set ARIMOL_EXTENSIONS=mod1,mod2 and pass --python-path DIR
exit /b 0
