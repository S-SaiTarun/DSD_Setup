<div align="center">

# 🟢 Lightweight DSD / Verilog Environment

**Zero-bloat Digital System Design (DSD) workspace for Linux & Windows — under ~73 MB total.**

![Disk Usage](https://img.shields.io/badge/Disk_Usage-~73_MB-2ea44f?style=for-the-badge&logo=harddrive&logoColor=white)
![Vivado Savings](https://img.shields.io/badge/vs_Vivado-<_1%25_Storage-16a34a?style=for-the-badge)
![Linux](https://img.shields.io/badge/Linux-Mint_/_Ubuntu_/_Debian-0f766e?style=for-the-badge&logo=linux&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-10_/_11-15803d?style=for-the-badge&logo=windows&logoColor=white)
![VS Code](https://img.shields.io/badge/VS_Code-One--Click_Buttons-22c55e?style=for-the-badge&logo=visualstudiocode&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-059669?style=for-the-badge)

</div>

> [!TIP]
> **Why this setup?** It replaces multi-gigabyte vendor suites with fast, open-source CLI tools — **Icarus Verilog**, **GTKWave**, **Yosys**, **Verilator**, and **`netlistsvg`** — paired with a compiled C testbench generator (`gen_tb`) and one-click VS Code status bar buttons.

> [!NOTE]
> All tools installed by these scripts are owned and licensed by their respective developers and maintainers. This repository only bundles the setup scripts, `.vscode` configuration, and `gen_tb.c` source.

---

## 🟩 1. What Gets Installed

| Tool | Purpose | Approx. Size | Status |
| :--- | :--- | :--- | :---: |
| **Icarus Verilog (`iverilog`)** | Compiles and simulates Verilog (`vvp`) | `~6.5 MB` | ![Icarus](https://img.shields.io/badge/Sim-2ea44f?style=flat-square) |
| **GTKWave** | Views `.vcd` timing waveforms | `~4.1 MB` | ![GTKWave](https://img.shields.io/badge/Wave-0d9488?style=flat-square) |
| **Yosys** | Synthesizes Verilog into gate-level netlists | `~12.1 MB` | ![Yosys](https://img.shields.io/badge/Synth-16a34a?style=flat-square) |
| **Verilator** | Fast linting and syntax/width checks | `~27.9 MB` | ![Verilator](https://img.shields.io/badge/Lint-65a30d?style=flat-square) |
| **`netlistsvg` (`npm`)** | Renders logic gate SVG schematics on a white background | `~22.0 MB` | ![SVG](https://img.shields.io/badge/Schema-059669?style=flat-square) |
| **`gen_tb` (`.vscode/gen_tb.c`)** | Auto-generates testbenches with truth table, clock & reset | `< 50 KB` | ![C](https://img.shields.io/badge/C_Tool-15803d?style=flat-square) |

---

## ⚡ 2. Quick Start

Click the **copy icon** on the top-right of each block and paste directly into your terminal.

### 🐧 Linux Mint / Ubuntu / Debian

**Run the setup script:**
```bash
chmod +x setup_dsd.sh && ./setup_dsd.sh
```

### 🪟 Windows 10 / 11 (PowerShell)

**Run the setup script:**
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass; .\setup_dsd.ps1
```

> [!IMPORTANT]
> **What both scripts do automatically:**
> 1. Install `iverilog`, `gtkwave`, `yosys`, `verilator`, `gcc`, `npm`, and `netlistsvg`.
> 2. Ask where to create the `DSD/` workspace and all lab subfolders.
> 3. Copy `.vscode/gen_tb.c` from alongside the script (or download it automatically from this repo if missing) and compile it with `gcc -O2` (supports Verilog-2001 and active-low/high resets).
> 4. Generate `.vscode/settings.json` (action buttons + Verilator linting) and `.vscode/extensions.json` (auto-recommendations).

---

## 🧩 3. Install VS Code Extensions

### Option A — One-Line Terminal Install (Fastest)

```bash
code --install-extension mshr-h.veriloghdl && code --install-extension seunlanlege.action-buttons && code --install-extension SimonSiefke.svg-preview
```

**Windows PowerShell:**
```powershell
code --install-extension mshr-h.veriloghdl; code --install-extension seunlanlege.action-buttons; code --install-extension SimonSiefke.svg-preview
```

### Option B — Manual Install (`Ctrl + Shift + X`)

| Extension | ID | Purpose |
| :--- | :--- | :--- |
| **Verilog-HDL/SystemVerilog/BSV** | `mshr-h.veriloghdl` | Syntax highlighting & Verilator linting |
| **Action Buttons** | `seunlanlege.action-buttons` | Adds clickable buttons to the bottom status bar |
| **SVG Preview** | `SimonSiefke.svg-preview` | Renders `schematic.svg` visually inside VS Code |

> [!TIP]
> Since the setup script writes `.vscode/extensions.json`, VS Code will also pop up an **"Install Recommended Extensions"** toast the first time you open the `DSD` folder.

---

## 🚀 4. Open the Workspace

1. **Restart VS Code** (important on Windows so it picks up updated `PATH` entries).
2. Click **File → Open Folder...** and select the generated **`DSD`** folder.
3. If the bottom status bar buttons don't show up right away, press `Ctrl + Shift + P` and run:

```text
Developer: Reload Window
```

---

## 🎮 5. Daily Workflow (One-Click Buttons)

Create a subfolder for each circuit inside `01_Combinational/`, `02_Sequential/`, etc. (for example: `01_Combinational/Mux_4to1/mux_4_1.v`). Keep your design `.v` file open as the **active tab** before clicking a button.

| Button | What It Does |
| :--- | :--- |
| ![Auto TB](https://img.shields.io/badge/✨_Auto_TB-c586c0?style=flat-square) | Runs `gen_tb` on the active `.v` file to generate `tb_<module>.v` with a truth-table header, `$monitor`, `$dumpfile`, exhaustive `for` loop (up to 6 input bits) or random vectors, and auto clock/reset handling (`rst` & `rst_n`). |
| ![Simulate](https://img.shields.io/badge/▶_Simulate-4ec9b0?style=flat-square) | Compiles all `.v` files in the active circuit folder with `iverilog` and runs `vvp` to print the truth table in the terminal. |
| ![Waveform](https://img.shields.io/badge/〰_Waveform-569cd6?style=flat-square) | Compiles, simulates, and opens the `.vcd` waveform in **GTKWave**. |
| ![Schematic](https://img.shields.io/badge/◫_Schematic-ce9178?style=flat-square) | Synthesizes the active `.v` file with **Yosys**, renders standard gate symbols via **`netlistsvg`** on a white background, and opens `schematic.svg`. |
| ![Lint](https://img.shields.io/badge/✓_Lint-dcdcaa?style=flat-square) | Runs `verilator --lint-only --timing -Wall` on the active file to catch syntax and width warnings. |
| ![Clean](https://img.shields.io/badge/🗑_Clean-f44747?style=flat-square) | Deletes temporary files (`sim.out`, `design.json`, `*.vcd`, `*_sim`, `schematic.svg`) in the active folder. |

---

## 📁 6. Folder Structure

```text
DSD/
├── .vscode/
│   ├── extensions.json  # Recommended VS Code extensions
│   ├── gen_tb.c         # Automated C testbench generator source
│   ├── gen_tb(.exe)     # Compiled binary
│   └── settings.json    # Action Buttons & Verilator config
├── 01_Combinational/    # Gates, Adders, Subtractors, MUX/DeMUX, Decoders, Encoders
├── 02_Sequential/       # Flip-Flops, Latches, Registers, Counters
├── 03_FSM/              # Mealy & Moore Finite State Machines
├── 04_Testbenches/      # Standalone custom testbenches
├── 05_Datapath/         # ALUs and datapath units
├── 06_Protocols/        # UART, SPI, I2C, etc.
├── 07_FPGA/             # Synthesis/board experiments
└── 08_TermProjects/     # Course mini-projects
```

---

## 🛠️ 7. Notes & Troubleshooting

> [!WARNING]
> **Active tab matters:** Always click a `.v` tab inside a circuit folder before clicking **Simulate**, **Waveform**, or **Schematic**. Running them while focused on a file inside `.vscode/` will report `*.v: No such file or directory`.

<details>
<summary><b>🔁 Recompiling <code>gen_tb.c</code> after edits</b></summary>

**Linux:**
```bash
gcc -O2 .vscode/gen_tb.c -o .vscode/gen_tb
```

**Windows (PowerShell):**
```powershell
gcc -O2 .vscode\gen_tb.c -o .vscode\gen_tb.exe
```

</details>

<details>
<summary><b>🪟 Windows <code>PATH</code> not detected</b></summary>

If `iverilog`, `gtkwave`, `yosys`, or `verilator` is not recognized, verify these two entries exist in **Environment Variables → Path**, then restart VS Code:

```text
C:\iverilog\bin
```

```text
C:\msys64\ucrt64\bin
```

</details>

<details>
<summary><b>📐 Multi-input gates look split in schematics</b></summary>

Yosys breaks multi-input Boolean operations (like a 3-input AND or 4-input OR) into trees of 2-input gates by default for `netlistsvg`. Your Verilog is still valid — that is simply how the netlist is synthesized and rendered.

</details>

---

## 🌱 8. Other Lightweight Open-Source ECE Tools

| Domain | Recommended Lightweight Tools |
| :--- | :--- |
| **Analog Circuits & PCB Layout** | KiCad + `ngspice` |
| **DSP & Control Systems** | Python (`numpy`, `scipy`, `matplotlib`, `control`) or GNU Octave |
| **VLSI Chip Layout (GDSII)** | Magic VLSI or KLayout |
| **Embedded / IoT Firmware** | PlatformIO (VS Code extension) or Arduino CLI |

---

<div align="center">

![Open Source](https://img.shields.io/badge/Made_for-ECE_Students-22c55e?style=flat-square)
![Lightweight](https://img.shields.io/badge/Lightweight-No_Bloat-16a34a?style=flat-square)

</div>
