@echo off
setlocal EnableExtensions EnableDelayedExpansion

echo ========================================
echo   Lightweight DSD / Verilog Setup (CMD)
echo ========================================
echo.

set "GEN_TB_URL=https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/gen_tb.c"
set "CONVERT_TB_URL=https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/convert_tb.c"
set "SCRIPT_DIR=%~dp0"
set "MSYS_BASH=C:\msys64\usr\bin\bash.exe"
set "UCRT_BIN=C:\msys64\ucrt64\bin"
set "OSS_BIN=C:\oss-cad-suite\bin"
set "IVERILOG_BIN=C:\iverilog\bin"
set "NODE_BIN=C:\Program Files\nodejs"
set "NPM_BIN=%APPDATA%\npm"

set "HAS_IVERILOG=0"
set "HAS_GTKWAVE=0"
set "HAS_NODE=0"
set "HAS_NPM=0"
set "HAS_NETLISTSVG=0"
set "HAS_MSYS2=0"
set "HAS_GCC=0"
set "HAS_YOSYS=0"
set "HAS_VERILATOR=0"
set "HAS_GRAPHVIZ=0"
set "NEED_WINGET=0"
set "PATH_CHANGED=0"

echo [1/6] Checking existing tools...

where iverilog >nul 2>&1 && set "HAS_IVERILOG=1"
if exist "%IVERILOG_BIN%\iverilog.exe" set "HAS_IVERILOG=1"
if exist "%OSS_BIN%\iverilog.exe" set "HAS_IVERILOG=1"

where gtkwave >nul 2>&1 && set "HAS_GTKWAVE=1"
if exist "%IVERILOG_BIN%\gtkwave.exe" set "HAS_GTKWAVE=1"
if exist "%OSS_BIN%\gtkwave.exe" set "HAS_GTKWAVE=1"

where node >nul 2>&1 && set "HAS_NODE=1"
if exist "%NODE_BIN%\node.exe" set "HAS_NODE=1"

set "NPM_CMD=npm.cmd"
where npm.cmd >nul 2>&1 && set "HAS_NPM=1"
if exist "%NODE_BIN%\npm.cmd" (
    set "HAS_NPM=1"
    set "NPM_CMD=%NODE_BIN%\npm.cmd"
)

where netlistsvg.cmd >nul 2>&1 && set "HAS_NETLISTSVG=1"
if exist "%NPM_BIN%\netlistsvg.cmd" set "HAS_NETLISTSVG=1"

if exist "%MSYS_BASH%" set "HAS_MSYS2=1"

set "GCC_CMD=gcc"
where gcc >nul 2>&1 && set "HAS_GCC=1"
if exist "%UCRT_BIN%\gcc.exe" (
    set "HAS_GCC=1"
    set "GCC_CMD=%UCRT_BIN%\gcc.exe"
)

where yosys >nul 2>&1 && set "HAS_YOSYS=1"
if exist "%UCRT_BIN%\yosys.exe" set "HAS_YOSYS=1"
if exist "%OSS_BIN%\yosys.exe" set "HAS_YOSYS=1"

where verilator >nul 2>&1 && set "HAS_VERILATOR=1"
where verilator_bin >nul 2>&1 && set "HAS_VERILATOR=1"
if exist "%UCRT_BIN%\verilator" set "HAS_VERILATOR=1"
if exist "%UCRT_BIN%\verilator_bin.exe" set "HAS_VERILATOR=1"
if exist "%OSS_BIN%\verilator_bin.exe" set "HAS_VERILATOR=1"

where dot >nul 2>&1 && set "HAS_GRAPHVIZ=1"
if exist "%UCRT_BIN%\dot.exe" set "HAS_GRAPHVIZ=1"
if exist "%OSS_BIN%\dot.exe" set "HAS_GRAPHVIZ=1"

echo       iverilog   : !HAS_IVERILOG!
echo       gtkwave    : !HAS_GTKWAVE!
echo       node       : !HAS_NODE!
echo       npm.cmd    : !HAS_NPM!
echo       netlistsvg : !HAS_NETLISTSVG!
echo       msys2      : !HAS_MSYS2!
echo       gcc        : !HAS_GCC!
echo       yosys      : !HAS_YOSYS!
echo       verilator  : !HAS_VERILATOR!
echo       graphviz   : !HAS_GRAPHVIZ!
echo.

if "!HAS_NODE!"=="0" set "NEED_WINGET=1"
if "!HAS_NPM!"=="0" set "NEED_WINGET=1"
if "!HAS_MSYS2!"=="0" (
    if "!HAS_IVERILOG!"=="0" set "NEED_WINGET=1"
    if "!HAS_GTKWAVE!"=="0" set "NEED_WINGET=1"
    if "!HAS_GCC!"=="0" set "NEED_WINGET=1"
    if "!HAS_YOSYS!"=="0" set "NEED_WINGET=1"
    if "!HAS_VERILATOR!"=="0" set "NEED_WINGET=1"
    if "!HAS_GRAPHVIZ!"=="0" set "NEED_WINGET=1"
)

if "!NEED_WINGET!"=="1" (
    where winget >nul 2>&1
    if errorlevel 1 (
        echo ERROR: winget is not available. Ensure you are on Windows 10/11 and update "App Installer" from the Microsoft Store first.
        set "ERR=1"
        goto :fail
    )
)

echo [2/6] Installing only missing packages...

if "!HAS_NODE!"=="0" (
    call :install_winget_pkg "OpenJS.NodeJS.LTS" "Node.js LTS"
    if errorlevel 1 goto :fail
    where node >nul 2>&1 && set "HAS_NODE=1"
    if exist "%NODE_BIN%\node.exe" set "HAS_NODE=1"
    where npm.cmd >nul 2>&1 && set "HAS_NPM=1"
    if exist "%NODE_BIN%\npm.cmd" (
        set "HAS_NPM=1"
        set "NPM_CMD=%NODE_BIN%\npm.cmd"
    )
) else if "!HAS_NPM!"=="0" (
    call :install_winget_pkg "OpenJS.NodeJS.LTS" "Node.js LTS (npm.cmd missing)"
    if errorlevel 1 goto :fail
    where npm.cmd >nul 2>&1 && set "HAS_NPM=1"
    if exist "%NODE_BIN%\npm.cmd" (
        set "HAS_NPM=1"
        set "NPM_CMD=%NODE_BIN%\npm.cmd"
    )
) else (
    echo       Skipping Node.js / npm ^(already installed^).
)

set "NEED_MSYS_INSTALL=0"
if "!HAS_IVERILOG!"=="0" set "NEED_MSYS_INSTALL=1"
if "!HAS_GTKWAVE!"=="0" set "NEED_MSYS_INSTALL=1"
if "!HAS_GCC!"=="0" set "NEED_MSYS_INSTALL=1"
if "!HAS_YOSYS!"=="0" set "NEED_MSYS_INSTALL=1"
if "!HAS_VERILATOR!"=="0" set "NEED_MSYS_INSTALL=1"
if "!HAS_GRAPHVIZ!"=="0" set "NEED_MSYS_INSTALL=1"

if "!NEED_MSYS_INSTALL!"=="1" (
    if "!HAS_MSYS2!"=="0" (
        call :install_winget_pkg "MSYS2.MSYS2" "MSYS2"
        if errorlevel 1 goto :fail
        if exist "%MSYS_BASH%" set "HAS_MSYS2=1"
    ) else (
        echo       Skipping MSYS2 installer ^(already present at C:\msys64^).
    )

    set "MSYS_PKGS="
    if "!HAS_IVERILOG!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-iverilog"
    if "!HAS_GTKWAVE!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-gtkwave"
    if "!HAS_GCC!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-gcc"
    if "!HAS_YOSYS!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-yosys"
    if "!HAS_VERILATOR!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-verilator"
    if "!HAS_GRAPHVIZ!"=="0" set "MSYS_PKGS=!MSYS_PKGS! mingw-w64-ucrt-x86_64-graphviz"

    if "!HAS_MSYS2!"=="1" (
        echo       Installing missing MSYS2 packages:!MSYS_PKGS!
        "%MSYS_BASH%" -lc "pacman -S --needed --noconfirm!MSYS_PKGS!"
        if errorlevel 1 (
            echo WARNING: MSYS2 pacman reported an error while installing packages.
        )
        where iverilog >nul 2>&1 && set "HAS_IVERILOG=1"
        if exist "%UCRT_BIN%\iverilog.exe" set "HAS_IVERILOG=1"
        where gtkwave >nul 2>&1 && set "HAS_GTKWAVE=1"
        if exist "%UCRT_BIN%\gtkwave.exe" set "HAS_GTKWAVE=1"
        where gcc >nul 2>&1 && set "HAS_GCC=1"
        if exist "%UCRT_BIN%\gcc.exe" (
            set "HAS_GCC=1"
            set "GCC_CMD=%UCRT_BIN%\gcc.exe"
        )
        where yosys >nul 2>&1 && set "HAS_YOSYS=1"
        if exist "%UCRT_BIN%\yosys.exe" set "HAS_YOSYS=1"
        where verilator >nul 2>&1 && set "HAS_VERILATOR=1"
        where verilator_bin >nul 2>&1 && set "HAS_VERILATOR=1"
        if exist "%UCRT_BIN%\verilator" set "HAS_VERILATOR=1"
        if exist "%UCRT_BIN%\verilator_bin.exe" set "HAS_VERILATOR=1"
        where dot >nul 2>&1 && set "HAS_GRAPHVIZ=1"
        if exist "%UCRT_BIN%\dot.exe" set "HAS_GRAPHVIZ=1"
    ) else (
        echo WARNING: MSYS2 not found at C:\msys64. Install iverilog, gtkwave, gcc, yosys, verilator, and graphviz manually if needed.
    )
) else (
    echo       Skipping MSYS2 / iverilog / gtkwave / gcc / yosys / verilator / graphviz ^(all already installed^).
)

if "!HAS_NETLISTSVG!"=="0" (
    if "!HAS_NPM!"=="1" (
        echo       Installing netlistsvg globally via npm.cmd...
        call "!NPM_CMD!" install -g netlistsvg
        if errorlevel 1 (
            echo WARNING: npm failed to install netlistsvg.
        ) else (
            where netlistsvg.cmd >nul 2>&1 && set "HAS_NETLISTSVG=1"
            if exist "%NPM_BIN%\netlistsvg.cmd" set "HAS_NETLISTSVG=1"
        )
    ) else (
        echo WARNING: Skipping netlistsvg because npm.cmd is not available yet.
    )
) else (
    echo       Skipping netlistsvg ^(already installed^).
)

echo.
echo [3/6] Updating User PATH ^(no duplicates^)...

set "CUR_USER_PATH="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Environment" /v Path 2^>nul ^| findstr /i /c:"Path"') do (
    set "CUR_USER_PATH=%%B"
)

for %%D in ("%IVERILOG_BIN%" "%NODE_BIN%" "%NPM_BIN%" "%UCRT_BIN%" "%OSS_BIN%") do (
    if exist "%%~D" (
        call :add_user_path "%%~D"
    )
)

if "!PATH_CHANGED!"=="1" (
    reg add "HKCU\Environment" /v Path /t REG_EXPAND_SZ /d "!CUR_USER_PATH!" /f >nul
    echo       User PATH updated.
) else (
    echo       User PATH already contains all detected tool directories.
)

echo.
set "DEFAULT_DIR=%USERPROFILE%"
set "PARENT_DIR="
echo Opening folder picker dialog...
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Sta -Command "Add-Type -AssemblyName System.Windows.Forms; $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = 'Select parent folder for DSD workspace'; $d.SelectedPath = $env:USERPROFILE; $d.ShowNewFolderButton = $true; if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { Write-Output $d.SelectedPath }" 2^>nul`) do set "PARENT_DIR=%%I"

if not defined PARENT_DIR (
    set /p "PARENT_DIR=Enter parent directory where 'DSD' folder should be created [%DEFAULT_DIR%]: "
)
if not defined PARENT_DIR set "PARENT_DIR=%DEFAULT_DIR%"
set "PARENT_DIR=%PARENT_DIR:"=%"
if "%PARENT_DIR:~-1%"=="\" set "PARENT_DIR=%PARENT_DIR:~0,-1%"

if not exist "%PARENT_DIR%\" (
    echo Directory "%PARENT_DIR%" does not exist. Creating it...
    mkdir "%PARENT_DIR%"
)

set "DSD_DIR=%PARENT_DIR%\DSD"
echo.
if exist "%DSD_DIR%" (
    echo [4/6] DSD folder already exists at %DSD_DIR%; skipping folder creation.
    if not exist "%DSD_DIR%\.vscode" mkdir "%DSD_DIR%\.vscode"
) else (
    echo [4/6] Creating workspace at: %DSD_DIR%
    for %%F in (
        ".vscode"
        "01_Combinational"
        "02_Sequential"
        "03_FSM"
        "04_Testbenches"
        "05_Datapath"
        "06_Protocols"
        "07_FPGA"
        "08_TermProjects"
    ) do (
        if not exist "%DSD_DIR%\%%~F" mkdir "%DSD_DIR%\%%~F"
    )
)

echo [5/6] Fetching and compiling .vscode\gen_tb.c and .vscode\convert_tb.c...

set "GEN_TB_C=%DSD_DIR%\.vscode\gen_tb.c"
set "GEN_TB_EXE=%DSD_DIR%\.vscode\gen_tb.exe"

if exist "%SCRIPT_DIR%gen_tb.c" (
    echo       Using local gen_tb.c from %SCRIPT_DIR%
    copy /y "%SCRIPT_DIR%gen_tb.c" "%GEN_TB_C%" >nul
) else (
    echo       Local gen_tb.c not found; downloading from GitHub...
    where curl.exe >nul 2>&1
    if errorlevel 1 (
        echo ERROR: curl.exe not found. Place gen_tb.c beside setup_dsd.bat and re-run.
        set "ERR=1"
        goto :fail
    )
    curl.exe -fsSL "%GEN_TB_URL%" -o "%GEN_TB_C%"
    if errorlevel 1 (
        echo ERROR: Failed to download gen_tb.c from %GEN_TB_URL%. Check your internet connection, close any running installer or Microsoft Store window, or re-run as Administrator if permission was denied.
        set "ERR=1"
        goto :fail
    )
)

set "CONVERT_TB_C=%DSD_DIR%\.vscode\convert_tb.c"
set "CONVERT_TB_EXE=%DSD_DIR%\.vscode\convert_tb.exe"

if exist "%SCRIPT_DIR%convert_tb.c" (
    echo       Using local convert_tb.c from %SCRIPT_DIR%
    copy /y "%SCRIPT_DIR%convert_tb.c" "%CONVERT_TB_C%" >nul
) else (
    echo       Local convert_tb.c not found; downloading from GitHub...
    where curl.exe >nul 2>&1
    if errorlevel 1 (
        echo ERROR: curl.exe not found. Place convert_tb.c beside setup_dsd.bat and re-run.
        set "ERR=1"
        goto :fail
    )
    curl.exe -fsSL "%CONVERT_TB_URL%" -o "%CONVERT_TB_C%"
    if errorlevel 1 (
        echo ERROR: Failed to download convert_tb.c from %CONVERT_TB_URL%. Check your internet connection, close any running installer or Microsoft Store window, or re-run as Administrator if permission was denied.
        set "ERR=1"
        goto :fail
    )
)

if "!HAS_GCC!"=="1" (
    "%GCC_CMD%" -O2 "%GEN_TB_C%" -o "%GEN_TB_EXE%"
    if errorlevel 1 (
        echo WARNING: Failed to compile gen_tb.c. Verify gcc works and re-run.
    ) else (
        echo       Compiled %GEN_TB_EXE%
    )
    "%GCC_CMD%" -O2 "%CONVERT_TB_C%" -o "%CONVERT_TB_EXE%"
    if errorlevel 1 (
        echo WARNING: Failed to compile convert_tb.c. Verify gcc works and re-run.
    ) else (
        echo       Compiled %CONVERT_TB_EXE%
    )
) else (
    echo WARNING: gcc not found. After installing MSYS2/gcc, compile with:
    echo          gcc -O2 "%GEN_TB_C%" -o "%GEN_TB_EXE%"
    echo          gcc -O2 "%CONVERT_TB_C%" -o "%CONVERT_TB_EXE%"
)

echo [6/6] Writing VS Code configuration and README.md...

(
echo @echo off
echo setlocal
echo set "SRC=%%~1"
echo set "DIR=%%~2"
echo set "BASE=%%~3"
echo where yosys ^>nul 2^>^&1
echo if errorlevel 1 ^(
echo     echo ERROR: yosys was not found on PATH. Verify C:\msys64\ucrt64\bin\yosys.exe exists and restart VS Code.
echo     exit /b 1
echo ^)
echo where dot ^>nul 2^>^&1
echo if errorlevel 1 ^(
echo     echo ERROR: dot ^(Graphviz^) was not found on PATH. Verify C:\msys64\ucrt64\bin\dot.exe exists and restart VS Code.
echo     exit /b 1
echo ^)
echo where netlistsvg.cmd ^>nul 2^>^&1
echo if errorlevel 1 ^(
echo     echo ERROR: netlistsvg.cmd was not found on PATH. Re-run setup_dsd.bat and restart VS Code.
echo     exit /b 1
echo ^)
echo set "SRC_FWD=%%SRC:\=/%%"
echo set "JSON_FILE=%%BASE%%.json"
echo set "RTL_SVG=%%BASE%%_rtl.svg"
echo set "GATES_SVG=%%BASE%%_gates.svg"
echo cd /d "%%DIR%%" ^|^| exit /b 1
echo yosys -q -p "read_verilog \"%%SRC_FWD%%\"; hierarchy -check -auto-top; proc; opt; show -format dot -prefix \"%%BASE%%_rtl\"" ^|^| exit /b 1
echo dot -Tsvg -Gsplines=ortho -Grankdir=LR -Gnodesep=0.6 -Granksep=0.9 "%%BASE%%_rtl.dot" -o "%%RTL_SVG%%" ^|^| exit /b 1
echo del /f /q "%%BASE%%_rtl.dot" 2^>nul
echo yosys -q -p "read_verilog \"%%SRC_FWD%%\"; hierarchy -check -auto-top; proc; opt; techmap; opt; write_json \"%%JSON_FILE%%\"" ^|^| exit /b 1
echo call netlistsvg.cmd "%%JSON_FILE%%" -o "%%GATES_SVG%%" ^|^| exit /b 1
echo del /f /q "%%JSON_FILE%%" 2^>nul
echo node -e "const fs=require^('fs'^);let s=fs.readFileSync^('%%GATES_SVG%%','utf8'^);s=s.replace^(/^<svg^([^^^>]*^)^>/,'^<svg$1^>^<rect width=\"100%%%%\" height=\"100%%%%\" fill=\"white\"/^>'^);fs.writeFileSync^('%%GATES_SVG%%',s^);" ^|^| exit /b 1
echo code "%%RTL_SVG%%" "%%GATES_SVG%%"
) > "%DSD_DIR%\.vscode\schematic.bat"

(
echo {
echo   "terminal.integrated.defaultProfile.windows": "Command Prompt",
echo   "verilog.linting.linter": "verilator",
echo   "verilog.linting.enabled": true,
echo   "verilog.linting.verilator.arguments": "--timing",
echo   "actionButtons": {
echo     "defaultColor": "#ffffff",
echo     "loadNpmCommands": false,
echo     "commands": [
echo       {
echo         "name": "$^(play^) Simulate",
echo         "color": "#4ec9b0",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c \"cd /d \\\"${fileDirname}\\\" ^&^& iverilog -o \\\"%%TEMP%%\\sim.out\\\" *.v ^&^& vvp \\\"%%TEMP%%\\sim.out\\\"\""
echo       },
echo       {
echo         "name": "$^(sparkle^) Auto TB",
echo         "color": "#c586c0",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c call \"${workspaceFolder}\\.vscode\\gen_tb.exe\" \"${file}\""
echo       },
echo       {
echo         "name": "$^(arrow-swap^) Convert TB",
echo         "color": "#9cdcfe",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c call \"${workspaceFolder}\\.vscode\\convert_tb.exe\" \"${file}\""
echo       },
echo       {
echo         "name": "$^(pulse^) Waveform",
echo         "color": "#569cd6",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c \"cd /d \\\"${fileDirname}\\\" ^&^& iverilog -o \\\"%%TEMP%%\\sim.out\\\" *.v ^&^& vvp \\\"%%TEMP%%\\sim.out\\\" ^&^& for %%f in ^(*.vcd^) do start \\\"\\\" gtkwave \\\"%%f\\\"\""
echo       },
echo       {
echo         "name": "$^(circuit-board^) Schematic",
echo         "color": "#ce9178",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c call \"${workspaceFolder}\\.vscode\\schematic.bat\" \"${file}\" \"${fileDirname}\" \"${fileBasenameNoExtension}\""
echo       },
echo       {
echo         "name": "$^(check^) Lint",
echo         "color": "#dcdcaa",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c verilator --lint-only --timing -Wall \"${file}\""
echo       },
echo       {
echo         "name": "$^(trash^) Clean",
echo         "color": "#f44747",
echo         "singleInstance": true,
echo         "command": "cmd.exe /c del /f /q \"%%TEMP%%\\sim.out\" \"%%TEMP%%\\design.json\" \"${fileDirname}\\*.vcd\" \"${fileDirname}\\*_rtl.dot\" \"${fileDirname}\\*_rtl.svg\" \"${fileDirname}\\*_gates.svg\" \"${fileDirname}\\${fileBasenameNoExtension}.json\" 2^>nul"
echo       }
echo     ]
echo   }
echo }
) > "%DSD_DIR%\.vscode\settings.json"

(
echo {
echo   "version": "2.0.0",
echo   "tasks": [
echo     {
echo       "label": "DSD: Simulate",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "cd /d \"${fileDirname}\" ^&^& iverilog -o \"%%TEMP%%\\sim.out\" *.v ^&^& vvp \"%%TEMP%%\\sim.out\""
echo       ],
echo       "group": "build",
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Auto TB",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "call \"${workspaceFolder}\\.vscode\\gen_tb.exe\" \"${file}\""
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Convert TB",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "call \"${workspaceFolder}\\.vscode\\convert_tb.exe\" \"${file}\""
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Waveform",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "cd /d \"${fileDirname}\" ^&^& iverilog -o \"%%TEMP%%\\sim.out\" *.v ^&^& vvp \"%%TEMP%%\\sim.out\" ^&^& for %%f in ^(*.vcd^) do start \"\" gtkwave \"%%f\""
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Schematic",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "call \"${workspaceFolder}\\.vscode\\schematic.bat\" \"${file}\" \"${fileDirname}\" \"${fileBasenameNoExtension}\""
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Lint",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "verilator --lint-only --timing -Wall \"${file}\""
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     },
echo     {
echo       "label": "DSD: Clean",
echo       "type": "process",
echo       "command": "cmd.exe",
echo       "args": [
echo         "/d",
echo         "/c",
echo         "del /f /q \"%%TEMP%%\\sim.out\" \"%%TEMP%%\\design.json\" \"${fileDirname}\\*.vcd\" \"${fileDirname}\\*_rtl.dot\" \"${fileDirname}\\*_rtl.svg\" \"${fileDirname}\\*_gates.svg\" \"${fileDirname}\\${fileBasenameNoExtension}.json\" 2^>nul"
echo       ],
echo       "presentation": {
echo         "reveal": "always",
echo         "panel": "shared"
echo       }
echo     }
echo   ]
echo }
) > "%DSD_DIR%\.vscode\tasks.json"

(
echo {
echo   "recommendations": [
echo     "mshr-h.veriloghdl",
echo     "seunlanlege.action-buttons",
echo     "SimonSiefke.svg-preview"
echo   ]
echo }
) > "%DSD_DIR%\.vscode\extensions.json"

(
echo # Lightweight DSD / Verilog workspace ^(Windows^)
echo.
echo Open this folder in VS Code. The workspace defaults the integrated terminal to Command Prompt and runs all buttons and tasks via `cmd.exe /c` and `netlistsvg.cmd` ^(no PowerShell execution policy changes required^).
echo.
echo ## Recommended extensions
echo 1. `mshr-h.veriloghdl` - Verilog syntax highlighting and Verilator linting
echo 2. `seunlanlege.action-buttons` - Status bar buttons
echo 3. `SimonSiefke.svg-preview` - Renders `^<name^>_rtl.svg` and `^<name^>_gates.svg` inside VS Code
echo.
echo ## Workflow
echo Keep a `.v` file inside a circuit subfolder open as the active tab, then use the status bar buttons or `Terminal -^> Run Task...`:
echo - **Auto TB**: runs `.vscode\gen_tb.exe` on the active `.v` file
echo - **Convert TB**: runs `.vscode\convert_tb.exe` on a Vivado-style testbench to write `^<name^>_iverilog.v`
echo - **Simulate**: compiles `*.v` with `iverilog` and runs `vvp`
echo - **Waveform**: compiles, simulates, and opens `.vcd` in GTKWave
echo - **Schematic**: checks `yosys`, `dot`, and `netlistsvg.cmd`, generates `^<name^>_rtl.svg` ^(Graphviz^) and `^<name^>_gates.svg` ^(`netlistsvg` on a white background^), and opens both in VS Code
echo - **Lint**: runs `verilator --lint-only --timing -Wall`
echo - **Clean**: deletes temporary simulation and schematic files in the active folder
echo.
echo ## Recompile `gen_tb.c` and `convert_tb.c`
echo ```bat
echo gcc -O2 .vscode\gen_tb.c -o .vscode\gen_tb.exe
echo gcc -O2 .vscode\convert_tb.c -o .vscode\convert_tb.exe
echo ```
) > "%DSD_DIR%\README.md"

echo.
echo ========================================
echo   Setup Complete
echo ========================================
echo Workspace : %DSD_DIR%
echo Terminal  : Command Prompt ^(workspace default^)
if "!PATH_CHANGED!"=="1" (
    echo PATH      : Updated. Open a new Command Prompt window before running "where" to verify PATH,
    echo             and restart VS Code once so it picks up the new PATH entries.
) else (
    echo PATH      : Already configured ^(no changes made^).
)
echo Next      : Open "%DSD_DIR%" in VS Code and install recommended extensions.
echo ========================================
set "ERR=0"
goto :done

:fail
if not defined ERR set "ERR=1"
echo.
echo Script exited with error code %ERR%.
:done
echo.
pause
exit /b %ERR%

:install_winget_pkg
set "PKG_ID=%~1"
set "PKG_LABEL=%~2"
echo       Installing !PKG_LABEL!...
winget install -e --id !PKG_ID! --accept-package-agreements --accept-source-agreements
if errorlevel 1 (
    echo       Install failed for !PKG_LABEL!. Retrying with --source winget...
    winget install -e --id !PKG_ID! --source winget --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo ERROR: Failed to install !PKG_LABEL!. Check your internet connection, close any running installer or Microsoft Store window, or re-run as Administrator if permission was denied.
        set "ERR=1"
        exit /b 1
    )
)
exit /b 0

:add_user_path
set "ENTRY=%~1"
if not defined CUR_USER_PATH (
    set "CUR_USER_PATH=!ENTRY!"
    set "PATH=!PATH!;!ENTRY!"
    set "PATH_CHANGED=1"
    echo       + Added to User PATH: !ENTRY!
    goto :eof
)
echo ;!CUR_USER_PATH!; | findstr /i /c:";!ENTRY!;" >nul
if errorlevel 1 (
    set "CUR_USER_PATH=!CUR_USER_PATH!;!ENTRY!"
    set "PATH=!PATH!;!ENTRY!"
    set "PATH_CHANGED=1"
    echo       + Added to User PATH: !ENTRY!
) else (
    echo       = Already in User PATH: !ENTRY!
)
goto :eof
