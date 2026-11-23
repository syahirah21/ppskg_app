@echo off
rem Builds the website for use inside SmartMap and copies it into SmartMap's
rem public\ppskg-app folder. This build has no login screen of its own: it
rem uses the SmartMap session and reads its data through SmartMap.
rem
rem Usage (from the project folder):
rem   deploy\publish_smartmap.bat "C:\path\to\Risda"
rem   deploy\publish_smartmap.bat "C:\path\to\Risda" /smartmap/ppskg-app/
rem                               ^ when SmartMap itself sits in a sub-folder
setlocal

set SMARTMAP=%~1
if "%SMARTMAP%"=="" (
  echo Give the SmartMap project folder, e.g. deploy\publish_smartmap.bat "C:\path\to\Risda"
  exit /b 1
)
if not exist "%SMARTMAP%\artisan" (
  echo "%SMARTMAP%" is not the SmartMap project folder.
  exit /b 1
)
set BASE=%~2
if "%BASE%"=="" set BASE=/ppskg-app/

cd /d "%~dp0.."

echo.
echo [1/2] Building the website for %BASE% (about 2 minutes)...
call flutter build web --release --no-web-resources-cdn --base-href %BASE% --dart-define=SMARTMAP_EMBED=true -o build\web_smartmap || goto :error

echo.
echo [2/2] Copying to %SMARTMAP%\public\ppskg-app...
robocopy build\web_smartmap "%SMARTMAP%\public\ppskg-app" /MIR /NFL /NDL /NJH /NJS /NP >nul
rem robocopy reports success with any exit code below 8.
if %ERRORLEVEL% GEQ 8 goto :error

echo.
echo Done! Open SmartMap and choose PPSKG in the sidebar.
exit /b 0

:error
echo.
echo Something went wrong above. Read the error lines, or send a screenshot
echo for help. SmartMap's copy has not been fully updated.
exit /b 1
