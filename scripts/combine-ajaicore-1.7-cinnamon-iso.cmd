@echo off
setlocal
pushd "%~dp0"

set "OUT=ajaicore-1.7-cinnamon-amd64.iso"
set "EXPECTED=1fabb21cc375626da0b4f827b7861028667f492327f9b80293c718d1e87c055a"

echo ========================================================
echo   AjaiCore Linux v1.7 (Cinnamon) - Windows ISO Combiner
echo ========================================================
echo.

for %%F in (
    "%OUT%.part-00"
    "%OUT%.part-01"
    "%OUT%.part-02"
) do (
    if not exist %%F (
        echo [ERROR] Missing file: %%~nxF
        echo Put all three .part files in the same folder as this script and try again.
        echo.
        popd
        pause
        exit /b 1
    )
)

echo Combining ISO parts into %OUT% ...
copy /b "%OUT%.part-00" + "%OUT%.part-01" + "%OUT%.part-02" "%OUT%"
if errorlevel 1 (
    echo.
    echo [ERROR] Failed to combine parts. Make sure at least 5 GB of free space is available.
    echo.
    popd
    pause
    exit /b 1
)

echo.
echo Verifying SHA-256 checksum (this may take a moment)...
set "ACTUAL="
for /f "usebackq delims=" %%H in (`certutil -hashfile "%OUT%" SHA256`) do (
    if not defined ACTUAL (
        echo %%H | findstr /r /i /c:"^[0-9a-f][0-9a-f ]*$" >nul && set "ACTUAL=%%H"
    )
)
if defined ACTUAL set "ACTUAL=%ACTUAL: =%"

echo Expected: %EXPECTED%
echo Actual:   %ACTUAL%
echo.

if /i "%ACTUAL%"=="%EXPECTED%" (
    echo [OK] SHA-256 matches! %OUT% is ready to write with Ventoy or Rufus.
    echo.
    popd
    pause
    exit /b 0
) else (
    echo [ERROR] SHA-256 mismatch or verification failed!
    echo Re-download any corrupted .part file and run this script again.
    echo.
    popd
    pause
    exit /b 1
)
