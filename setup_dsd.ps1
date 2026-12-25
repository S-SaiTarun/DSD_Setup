# ========================================
#   Lightweight DSD / Verilog Setup (Windows)
# ========================================
$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Lightweight DSD / Verilog Setup Tool  " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Check winget availability
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: 'winget' is not available. Update 'App Installer' from the Microsoft Store first." -ForegroundColor Red
    exit 1
}

# 2. Install tools via winget
Write-Host "[1/5] Installing toolchain via winget..." -ForegroundColor Yellow

# Icarus Verilog (includes GTKWave on Windows)
winget install -e --id Bleyer.IcarusVerilog --accept-package-agreements --accept-source-agreements
# Node.js LTS (for npm + netlistsvg)
winget install -e --id OpenJS.NodeJS.LTS --accept-package-agreements --accept-source-agreements
# MSYS2 (gives us gcc, yosys, and verilator cleanly on Windows)
winget install -e --id MSYS2.MSYS2 --accept-package-agreements --accept-source-agreements

# Refresh PATH in current session for Node/npm
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Install gcc, yosys, verilator inside MSYS2 ucrt64
$msysBash = "C:\msys64\usr\bin\bash.exe"
if (Test-Path $msysBash) {
    Write-Host "      Installing gcc, yosys, and verilator via MSYS2 pacman..." -ForegroundColor Yellow
    & $msysBash -lc "pacman -Sy --noconfirm mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-yosys mingw-w64-ucrt-x86_64-verilator"
} else {
    Write-Host "WARNING: MSYS2 not found at C:\msys64. Install gcc, yosys, and verilator manually if needed." -ForegroundColor DarkYellow
}

# 3. Install netlistsvg globally via npm
Write-Host "[2/5] Installing netlistsvg via npm..." -ForegroundColor Yellow
npm install -g netlistsvg

# Ensure MSYS2 ucrt64\bin is on User PATH so VS Code can find yosys, verilator, gcc
$ucrtBin = "C:\msys64\ucrt64\bin"
$userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
if ((Test-Path $ucrtBin) -and ($userPath -notlike "*$ucrtBin*")) {
    [System.Environment]::SetEnvironmentVariable("Path", "$userPath;$ucrtBin", "User")
    $env:Path = "$env:Path;$ucrtBin"
}

# 4. Prompt user for parent directory
Write-Host ""
$defaultDir = $HOME
$targetDir = Read-Host "Enter parent directory where 'DSD' folder should be created [$defaultDir]"
if ([string]::IsNullOrWhiteSpace($targetDir)) { $targetDir = $defaultDir }

if (-not (Test-Path $targetDir)) {
    Write-Host "Directory '$targetDir' does not exist. Creating it..."
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}

$dsdDir = Join-Path $targetDir "DSD"
Write-Host "[3/5] Creating workspace at: $dsdDir" -ForegroundColor Yellow

$folders = @(
    ".vscode",
    "01_Combinational",
    "02_Sequential",
    "03_FSM",
    "04_Testbenches",
    "05_Datapath",
    "06_Protocols",
    "07_FPGA",
    "08_TermProjects"
)
foreach ($f in $folders) {
    New-Item -ItemType Directory -Path (Join-Path $dsdDir $f) -Force | Out-Null
}

# 5. Copy or download gen_tb.c, then compile
Write-Host "[4/5] Fetching and compiling .vscode/gen_tb.c..." -ForegroundColor Yellow
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$genTbCPath = Join-Path $dsdDir ".vscode\gen_tb.c"
$genTbExePath = Join-Path $dsdDir ".vscode\gen_tb.exe"
$genTbUrl = "https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/gen_tb.c"
$scriptDir = $PSScriptRoot
$localGenTb = if ($scriptDir) { Join-Path $scriptDir "gen_tb.c" } else { $null }

if ($localGenTb -and (Test-Path $localGenTb)) {
    Write-Host "      Using local gen_tb.c from $scriptDir" -ForegroundColor Gray
    Copy-Item -Path $localGenTb -Destination $genTbCPath -Force
} else {
    Write-Host "      Local gen_tb.c not found; downloading from GitHub..." -ForegroundColor Gray
    Invoke-WebRequest -UseBasicParsing -Uri $genTbUrl -OutFile $genTbCPath
}

if (Get-Command gcc -ErrorAction SilentlyContinue) {
    gcc -O2 $genTbCPath -o $genTbExePath
} else {
    Write-Host "WARNING: gcc not found in PATH yet. Re-open PowerShell and run: gcc -O2 `"$genTbCPath`" -o `"$genTbExePath`"" -ForegroundColor DarkYellow
}

# 6. Write .vscode/settings.json and README.md
Write-Host "[5/5] Writing .vscode/settings.json and README.md..." -ForegroundColor Yellow

$settingsJson = @'
{
  "verilog.linting.linter": "verilator",
  "verilog.linting.enabled": true,
  "verilog.linting.verilator.arguments": "--timing",
  "actionButtons": {
    "defaultColor": "#ffffff",
    "loadNpmCommands": false,
    "commands": [
      {
        "name": "$(play) Simulate",
        "color": "#4ec9b0",
        "singleInstance": true,
        "command": "powershell -NoProfile -Command \"Set-Location -LiteralPath '${fileDirname}'; iverilog -o $env:TEMP\\sim.out (Get-ChildItem -Filter *.v | ForEach-Object FullName); vvp $env:TEMP\\sim.out\""
      },
      {
        "name": "$(sparkle) Auto TB",
        "color": "#c586c0",
        "singleInstance": true,
        "command": "\"${workspaceFolder}\\.vscode\\gen_tb.exe\" \"${file}\""
      },
      {
        "name": "$(pulse) Waveform",
        "color": "#569cd6",
        "singleInstance": true,
        "command": "powershell -NoProfile -Command \"Set-Location -LiteralPath '${fileDirname}'; iverilog -o $env:TEMP\\sim.out (Get-ChildItem -Filter *.v | ForEach-Object FullName); vvp $env:TEMP\\sim.out; $vcd = Get-ChildItem -Filter *.vcd | Select-Object -First 1; if ($vcd) { Start-Process gtkwave -ArgumentList $vcd.FullName }\""
      },
      {
        "name": "$(circuit-board) Schematic",
        "color": "#ce9178",
        "singleInstance": true,
        "command": "powershell -NoProfile -Command \"Set-Location -LiteralPath '${fileDirname}'; $json = Join-Path $env:TEMP 'design.json'; yosys -q -p \\\"read_verilog '${file}'; proc; opt; write_json '$json'\\\"; netlistsvg $json -o schematic.svg; (Get-Content schematic.svg -Raw) -replace '<svg([^>]*)>', '<svg$1><rect width=\\\"100%\\\" height=\\\"100%\\\" fill=\\\"white\\\"/>' | Set-Content schematic.svg -Encoding UTF8; code schematic.svg\""
      },
      {
        "name": "$(check) Lint",
        "color": "#dcdcaa",
        "singleInstance": true,
        "command": "verilator --lint-only --timing -Wall \"${file}\""
      },
      {
        "name": "$(trash) Clean",
        "color": "#f44747",
        "singleInstance": true,
        "command": "powershell -NoProfile -Command \"Remove-Item -Force -ErrorAction SilentlyContinue $env:TEMP\\sim.out, $env:TEMP\\design.json, '${fileDirname}\\*.vcd', '${fileDirname}\\schematic.svg'\""
      }
    ]
  }
}
'@

[System.IO.File]::WriteAllText((Join-Path $dsdDir ".vscode\settings.json"), $settingsJson, $utf8NoBom)

$extensionsJson = @'
{
  "recommendations": [
    "mshr-h.veriloghdl",
    "seunlanlege.action-buttons",
    "SimonSiefke.svg-preview"
  ]
}
'@
[System.IO.File]::WriteAllText((Join-Path $dsdDir ".vscode\extensions.json"), $extensionsJson, $utf8NoBom)

$readmeMd = @'
# Lightweight DSD / Verilog Environment (Windows)

A fast, zero-bloat Digital System Design (DSD) workspace using **Icarus Verilog**, **GTKWave**, **Yosys**, **Verilator**, **`netlistsvg`**, and a compiled C testbench generator (`gen_tb.exe`).

## 1. Required VS Code Extensions
Open VS Code, press `Ctrl + Shift + X`, and install these 3 extensions:

1. **Verilog-HDL/SystemVerilog/Bluespec SystemVerilog** (`mshr-h.veriloghdl`) — syntax highlighting & Verilator linting.
2. **Action Buttons** (`seunlanlege.action-buttons`) — displays the clickable buttons on the bottom status bar.
3. **SVG Preview** (`SimonSiefke.svg-preview`) — renders `schematic.svg` directly inside VS Code tabs instead of raw XML text.

## 2. How to Open the Workspace
1. **Restart VS Code** (important so it picks up the newly added `PATH` entries for `iverilog`, `yosys`, `verilator`, and `netlistsvg`).
2. Click **File → Open Folder...** and select this **`DSD`** folder.

## 3. Daily Workflow (One-Click Buttons)
Create a subfolder for each circuit inside `01_Combinational/`, `02_Sequential/`, etc. (for example, `01_Combinational\Half_Adder\half_adder.v`). Keep the design `.v` file open as your **active tab** when clicking buttons:

| Button | What It Does |
| :--- | :--- |
| **Auto TB** | Runs `.vscode\gen_tb.exe` on the active `.v` file to generate `tb_<module>.v` with a truth-table header, `$monitor`, `$dumpfile`, exhaustive `for` loop (up to 6 input bits) or random vectors, and auto clock/reset handling. |
| **Simulate** | Compiles all `.v` files in the active circuit folder with `iverilog` and runs `vvp` to print the truth table in the terminal. |
| **Waveform** | Compiles, simulates, and opens the `.vcd` waveform in **GTKWave**. |
| **Schematic** | Synthesizes the active `.v` file with **Yosys**, converts it to standard gate symbols using **`netlistsvg`** on a white background, and opens `schematic.svg` in VS Code. |
| **Lint** | Runs `verilator --lint-only --timing -Wall` on the active file. |
| **Clean** | Deletes temporary files (`sim.out`, `design.json`, `*.vcd`, `schematic.svg`) in the active folder. |

## 4. Folder Structure
- `01_Combinational/` — Gates, Adders, Subtractors, MUX/DeMUX, Decoders, Encoders
- `02_Sequential/` — Flip-Flops, Latches, Registers, Counters
- `03_FSM/` — Mealy & Moore Finite State Machines
- `04_Testbenches/` — Standalone custom testbenches
- `05_Datapath/` — ALUs and datapath units
- `06_Protocols/` — UART, SPI, I2C, etc.
- `07_FPGA/` — Synthesis/board experiments
- `08_TermProjects/` — Course mini-projects

## 5. Troubleshooting
- Always click a `.v` tab inside a circuit folder before hitting **Simulate**, **Waveform**, or **Schematic**.
- If `iverilog` or `gtkwave` is not recognized, check that `C:\iverilog\bin` and `C:\msys64\ucrt64\bin` are in your Windows **Environment Variables → Path**, then restart VS Code.
- If you ever modify `.vscode\gen_tb.c`, recompile it with:
  ```powershell
  gcc -O2 .vscode\gen_tb.c -o .vscode\gen_tb.exe
  ```
'@

[System.IO.File]::WriteAllText((Join-Path $dsdDir "README.md"), $readmeMd, $utf8NoBom)

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  Setup Complete!" -ForegroundColor Green
Write-Host "  Workspace: $dsdDir" -ForegroundColor Green
Write-Host "  Next: Restart VS Code, open '$dsdDir'," -ForegroundColor Green
Write-Host "  and install the recommended extensions." -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green