#!/usr/bin/env bash
set -euo pipefail

if [ -t 0 ]; then
    wait_before_exit() {
        local code=$?
        echo
        if [ "$code" -ne 0 ]; then
            echo "Script exited with error code $code."
        fi
        read -r -p "Press Enter to close this window..." _
    }
    trap wait_before_exit EXIT
fi

echo "========================================"
echo "  Lightweight DSD / Verilog Setup Tool  "
echo "========================================"
echo ""

# 1. Install only missing system packages (Debian / Ubuntu / Linux Mint)
install_apt_pkgs() {
    local pkgs=("$@")
    echo "      Installing missing packages: ${pkgs[*]}"
    if ! sudo dpkg --audit >/dev/null 2>&1; then
        echo "      Detected interrupted package setup. Running sudo dpkg --configure -a..."
        sudo dpkg --configure -a
    fi
    if ! sudo apt-get update; then
        echo "ERROR: Failed to update package lists. Check your internet connection or close Software Manager / Synaptic / Update Manager if another apt process holds the lock."
        exit 1
    fi
    if ! sudo apt-get install -y "${pkgs[@]}"; then
        echo "      Package install failed. Attempting to fix broken dependencies with sudo apt-get install -f -y..."
        sudo apt-get install -f -y || true
        if ! sudo apt-get install -y "${pkgs[@]}"; then
            echo "ERROR: Package install failed. Check your internet connection or close Software Manager / Synaptic / Update Manager if another apt process holds the lock."
            exit 1
        fi
    fi
}

echo "[1/5] Checking toolchain packages..."
MISSING_PKGS=()
command -v iverilog  >/dev/null 2>&1 || MISSING_PKGS+=(iverilog)
command -v gtkwave   >/dev/null 2>&1 || MISSING_PKGS+=(gtkwave)
command -v yosys     >/dev/null 2>&1 || MISSING_PKGS+=(yosys)
command -v verilator >/dev/null 2>&1 || MISSING_PKGS+=(verilator)
command -v dot       >/dev/null 2>&1 || MISSING_PKGS+=(graphviz)
command -v gcc       >/dev/null 2>&1 || MISSING_PKGS+=(gcc)
command -v curl      >/dev/null 2>&1 || MISSING_PKGS+=(curl)

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
    install_apt_pkgs "${MISSING_PKGS[@]}"
else
    echo "      All apt packages already installed; skipping apt."
fi

# 2. Install netlistsvg globally via npm if missing (only install npm if missing too)
echo "[2/5] Checking netlistsvg..."
if command -v netlistsvg >/dev/null 2>&1; then
    echo "      netlistsvg already installed; skipping."
else
    if ! command -v npm >/dev/null 2>&1; then
        install_apt_pkgs npm
    fi
    echo "      Installing netlistsvg via npm..."
    if npm install -g netlistsvg 2>/dev/null; then
        echo "      netlistsvg installed."
    else
        echo "      Retrying with sudo..."
        sudo npm install -g netlistsvg
    fi
fi

# 3. Pick parent directory for DSD folder (native GUI dialog required when available)
PARENT_DIR=""
pick_directory() {
    local rc=0
    if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
        if command -v zenity >/dev/null 2>&1; then
            echo "Opening folder picker dialog (zenity)..."
            PARENT_DIR="$(zenity --file-selection --directory \
                --title="Select parent folder for DSD workspace" \
                --filename="${HOME}/")" || rc=$?
            if [ "$rc" -ne 0 ] || [ -z "$PARENT_DIR" ]; then
                echo "Setup cancelled by user."
                exit 0
            fi
            return 0
        elif command -v kdialog >/dev/null 2>&1; then
            echo "Opening folder picker dialog (kdialog)..."
            PARENT_DIR="$(kdialog --getexistingdirectory "$HOME" \
                --title "Select parent folder for DSD workspace")" || rc=$?
            if [ "$rc" -ne 0 ] || [ -z "$PARENT_DIR" ]; then
                echo "Setup cancelled by user."
                exit 0
            fi
            return 0
        fi
    fi

    echo "No GUI folder picker available (install zenity with: sudo apt install -y zenity)."
    echo "Enter a full absolute path starting with '/' (or press Enter with nothing to cancel)."
    while true; do
        read -r -p "Parent directory for 'DSD': " PARENT_DIR
        if [ -z "$PARENT_DIR" ]; then
            echo "Setup cancelled by user."
            exit 0
        fi
        # Strip accidental surrounding double or single quotes
        PARENT_DIR="${PARENT_DIR%\"}"
        PARENT_DIR="${PARENT_DIR#\"}"
        PARENT_DIR="${PARENT_DIR%\'}"
        PARENT_DIR="${PARENT_DIR#\'}"
        if [[ "$PARENT_DIR" != /* ]]; then
            echo "ERROR: '$PARENT_DIR' is not an absolute path. Please enter a full path starting with '/'."
            continue
        fi
        break
    done
}

echo ""
pick_directory

# Strip accidental surrounding double or single quotes
PARENT_DIR="${PARENT_DIR%\"}"
PARENT_DIR="${PARENT_DIR#\"}"
PARENT_DIR="${PARENT_DIR%\'}"
PARENT_DIR="${PARENT_DIR#\'}"

if [ ! -d "$PARENT_DIR" ]; then
    echo "Directory '$PARENT_DIR' does not exist. Creating it..."
    mkdir -p "$PARENT_DIR"
fi

DSD_DIR="${PARENT_DIR%/}/DSD"
if [ -d "$DSD_DIR" ]; then
    echo "[3/5] DSD folder already exists at $DSD_DIR; skipping folder creation."
    mkdir -p "$DSD_DIR/.vscode"
else
    echo "[3/5] Creating workspace at: $DSD_DIR"
    mkdir -p "$DSD_DIR/.vscode" \
             "$DSD_DIR/01_Combinational" \
             "$DSD_DIR/02_Sequential" \
             "$DSD_DIR/03_FSM" \
             "$DSD_DIR/04_Testbenches" \
             "$DSD_DIR/05_Datapath" \
             "$DSD_DIR/06_Protocols" \
             "$DSD_DIR/07_FPGA" \
             "$DSD_DIR/08_TermProjects"
fi

# 4. Copy or download gen_tb.c and convert_tb.c, then compile
echo "[4/5] Fetching and compiling .vscode/gen_tb.c and .vscode/convert_tb.c..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GEN_TB_URL="https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/gen_tb.c"
CONVERT_TB_URL="https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/convert_tb.c"

if [ -f "$SCRIPT_DIR/gen_tb.c" ]; then
    echo "      Using local gen_tb.c from $SCRIPT_DIR"
    cp "$SCRIPT_DIR/gen_tb.c" "$DSD_DIR/.vscode/gen_tb.c"
else
    echo "      Local gen_tb.c not found; downloading from GitHub..."
    curl -fsSL "$GEN_TB_URL" -o "$DSD_DIR/.vscode/gen_tb.c"
fi

if [ -f "$SCRIPT_DIR/convert_tb.c" ]; then
    echo "      Using local convert_tb.c from $SCRIPT_DIR"
    cp "$SCRIPT_DIR/convert_tb.c" "$DSD_DIR/.vscode/convert_tb.c"
else
    echo "      Local convert_tb.c not found; downloading from GitHub..."
    curl -fsSL "$CONVERT_TB_URL" -o "$DSD_DIR/.vscode/convert_tb.c"
fi

gcc -O2 "$DSD_DIR/.vscode/gen_tb.c" -o "$DSD_DIR/.vscode/gen_tb"
gcc -O2 "$DSD_DIR/.vscode/convert_tb.c" -o "$DSD_DIR/.vscode/convert_tb"

# 5. Write .vscode/settings.json and README.md
echo "[5/5] Writing .vscode/settings.json and README.md..."
cat << 'EOF' > "$DSD_DIR/.vscode/settings.json"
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
        "command": "cd \"${fileDirname}\" && iverilog -o /tmp/sim.out *.v && vvp /tmp/sim.out"
      },
      {
        "name": "$(sparkle) Auto TB",
        "color": "#c586c0",
        "singleInstance": true,
        "command": "\"${workspaceFolder}/.vscode/gen_tb\" \"${file}\""
      },
      {
        "name": "$(arrow-swap) Convert TB",
        "color": "#9cdcfe",
        "singleInstance": true,
        "command": "\"${workspaceFolder}/.vscode/convert_tb\" \"${file}\""
      },
      {
        "name": "$(pulse) Waveform",
        "color": "#569cd6",
        "singleInstance": true,
        "command": "cd \"${fileDirname}\" && iverilog -o /tmp/sim.out *.v && vvp /tmp/sim.out && gtkwave *.vcd &"
      },
      {
        "name": "$(circuit-board) Schematic",
        "color": "#ce9178",
        "singleInstance": true,
        "command": "cd \"${fileDirname}\" && { command -v yosys >/dev/null 2>&1 && command -v dot >/dev/null 2>&1 || { echo 'ERROR: yosys or dot (Graphviz) not found. Install with: sudo apt install yosys graphviz'; exit 1; }; } && { command -v netlistsvg >/dev/null 2>&1 || { echo 'ERROR: netlistsvg not found. Install with: sudo npm install -g netlistsvg'; exit 1; }; } && yosys -q -p \"read_verilog \\\"${file}\\\"; hierarchy -check -auto-top; proc; opt; show -format dot -prefix \\\"${fileBasenameNoExtension}_rtl\\\"\" && dot -Tsvg -Gsplines=ortho -Grankdir=LR -Gnodesep=0.6 -Granksep=0.9 \"${fileBasenameNoExtension}_rtl.dot\" -o \"${fileBasenameNoExtension}_rtl.svg\" && rm -f \"${fileBasenameNoExtension}_rtl.dot\" && yosys -q -p \"read_verilog \\\"${file}\\\"; hierarchy -check -auto-top; proc; opt; techmap; opt; write_json \\\"${fileBasenameNoExtension}.json\\\"\" && netlistsvg \"${fileBasenameNoExtension}.json\" -o \"${fileBasenameNoExtension}_gates.svg\" && rm -f \"${fileBasenameNoExtension}.json\" && sed -i 's/<svg\\([^>]*\\)>/<svg\\1><rect width=\"100%\" height=\"100%\" fill=\"white\"\\/>/' \"${fileBasenameNoExtension}_gates.svg\" && code \"${fileBasenameNoExtension}_rtl.svg\" \"${fileBasenameNoExtension}_gates.svg\""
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
        "command": "rm -f /tmp/sim.out /tmp/design.json \"${fileDirname}\"/*.vcd \"${fileDirname}\"/*_sim \"${fileDirname}\"/*_rtl.dot \"${fileDirname}\"/*_rtl.svg \"${fileDirname}\"/*_gates.svg \"${fileDirname}/${fileBasenameNoExtension}.json\""
      }
    ]
  }
}
EOF

cat << 'EOF' > "$DSD_DIR/.vscode/extensions.json"
{
  "recommendations": [
    "mshr-h.veriloghdl",
    "seunlanlege.action-buttons",
    "SimonSiefke.svg-preview"
  ]
}
EOF

cat << 'EOF' > "$DSD_DIR/README.md"
# Lightweight DSD / Verilog Environment

A lightweight Digital System Design (DSD) workspace using **Icarus Verilog**, **GTKWave**, **Yosys**, **Graphviz (`dot`)**, **Verilator**, **`netlistsvg`**, and compiled C helpers (`gen_tb` and `convert_tb`).

## 1. Required VS Code Extensions
Open VS Code, press `Ctrl + Shift + X`, and install these 3 extensions:

1. **Verilog-HDL/SystemVerilog/Bluespec SystemVerilog** (`mshr-h.veriloghdl`) — syntax highlighting & Verilator linting.
2. **Action Buttons** (`seunlanlege.action-buttons`) — displays the clickable buttons on the bottom status bar.
3. **SVG Preview** (`SimonSiefke.svg-preview`) — renders `<name>_rtl.svg` and `<name>_gates.svg` directly inside VS Code tabs instead of raw XML text.

## 2. How to Open the Workspace
1. In VS Code, click **File → Open Folder...** and select this **`DSD`** folder.
2. Restart VS Code (or run `Developer: Reload Window` from `Ctrl + Shift + P`) so the bottom status bar buttons load from `.vscode/settings.json`.

## 3. Daily Workflow (One-Click Buttons)
Create a subfolder for each circuit inside `01_Combinational/`, `02_Sequential/`, etc. (for example, `01_Combinational/Half_Adder/half_adder.v`). Keep the design `.v` file open as your **active tab** when clicking buttons:

| Button | What It Does |
| :--- | :--- |
| **Auto TB** | Runs `.vscode/gen_tb` on the active `.v` file to generate `tb_<module>.v` with a truth-table header, `$monitor`, `$dumpfile`, exhaustive `for` loop (up to 6 input bits) or random vectors, and auto clock/reset handling. |
| **Convert TB** | Runs `.vscode/convert_tb` on a Vivado-style testbench to write `<name>_iverilog.v` with `` `timescale ``, `$dumpfile`/`$dumpvars`, `$stop;` replaced by `$finish;`, `glbl` commented out, and warnings for Xilinx primitives or SystemVerilog keywords. |
| **Simulate** | Compiles all `.v` files in the active circuit folder with `iverilog` and runs `vvp` to print the truth table in the terminal. |
| **Waveform** | Compiles, simulates, and opens the `.vcd` waveform in **GTKWave**. |
| **Schematic** | Runs **Yosys** to generate `<name>_rtl.svg` (structured RTL via Graphviz `dot`) and `<name>_gates.svg` (gate-level via **`netlistsvg`** on a white background), then opens both in VS Code. |
| **Lint** | Runs `verilator --lint-only --timing -Wall` on the active file to catch syntax/width warnings. |
| **Clean** | Deletes temporary files (`/tmp/sim.out`, `/tmp/design.json`, `*.vcd`, `*_sim`, `*_rtl.dot`, `*_rtl.svg`, `*_gates.svg`, `<name>.json`) in the active folder. |

## 4. Folder Structure
- `01_Combinational/` — Gates, Adders, Subtractors, MUX/DeMUX, Decoders, Encoders
- `02_Sequential/` — Flip-Flops, Latches, Registers, Counters
- `03_FSM/` — Mealy & Moore Finite State Machines
- `04_Testbenches/` — Standalone custom testbenches
- `05_Datapath/` — ALUs and datapath units
- `06_Protocols/` — UART, SPI, I2C, etc.
- `07_FPGA/` — Synthesis/board experiments
- `08_TermProjects/` — Course mini-projects

## 5. Notes
- Always click a `.v` tab inside a circuit folder before hitting **Simulate**, **Waveform**, or **Schematic** (running them while inside `.vscode/` will report `*.v: No such file or directory`).
- If you ever modify `.vscode/gen_tb.c` or `.vscode/convert_tb.c`, recompile them with:
  ```bash
  gcc -O2 .vscode/gen_tb.c -o .vscode/gen_tb
  gcc -O2 .vscode/convert_tb.c -o .vscode/convert_tb
  ```
EOF

echo ""
echo "========================================"
echo "  Setup Complete!"
echo "  Workspace: $DSD_DIR"
echo "  Next: Open '$DSD_DIR' in VS Code and"
echo "  install the recommended extensions."
echo "========================================"
