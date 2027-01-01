<div align="center">

# Lightweight DSD / Verilog environment

Digital System Design (DSD) workspace for Linux and Windows (~73 MB total vs 35–60 GB for Vivado).

![Disk usage](https://img.shields.io/badge/Disk_usage-~73_MB-2ea44f?style=for-the-badge)
![vs Vivado](https://img.shields.io/badge/vs_Vivado-35--60_GB-16a34a?style=for-the-badge)
![Linux](https://img.shields.io/badge/Linux-Debian_/_Ubuntu_/_Mint-0f766e?style=for-the-badge&logo=linux&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-10_/_11-15803d?style=for-the-badge&logo=windows&logoColor=white)
![VS Code](https://img.shields.io/badge/VS_Code-Action_Buttons-22c55e?style=for-the-badge&logo=visualstudiocode&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-059669?style=for-the-badge)

</div>

> [!NOTE]
> The MIT license covers only the setup scripts (`setup_dsd.sh`, `setup_dsd.bat`), configuration files, `gen_tb.c`, and `convert_tb.c` in this repository. All installed tools (Icarus Verilog, GTKWave, Yosys, Verilator, GCC, Node.js/`netlistsvg`) remain under their own respective licenses.

## What gets installed

| Tool | Purpose | Approx. size | Role |
| :--- | :--- | :--- | :---: |
| **Icarus Verilog (`iverilog`)** | Compiles and simulates Verilog (`vvp`) | `~6.5 MB` | ![Sim](https://img.shields.io/badge/Sim-2ea44f?style=flat-square) |
| **GTKWave** | Views `.vcd` timing waveforms | `~4.1 MB` | ![Wave](https://img.shields.io/badge/Wave-0d9488?style=flat-square) |
| **Yosys** | Synthesizes Verilog into gate-level netlists | `~12.1 MB` | ![Synth](https://img.shields.io/badge/Synth-16a34a?style=flat-square) |
| **Verilator** | Linting, syntax, and width checks | `~27.9 MB` | ![Lint](https://img.shields.io/badge/Lint-65a30d?style=flat-square) |
| **`netlistsvg` (`npm`)** | Renders logic gate SVG schematics on a white background | `~22.0 MB` | ![SVG](https://img.shields.io/badge/SVG-059669?style=flat-square) |
| **`gen_tb` (`.vscode/gen_tb.c`)** | Generates testbenches with truth table, clock, and reset | `< 50 KB` | ![C](https://img.shields.io/badge/C_tool-15803d?style=flat-square) |
| **`convert_tb` (`.vscode/convert_tb.c`)** | Converts Vivado-style testbenches to `<name>_iverilog.v` | `< 50 KB` | ![C](https://img.shields.io/badge/C_tool-15803d?style=flat-square) |

## Quick start

### Linux (Debian / Ubuntu / Linux Mint)

```bash
chmod +x setup_dsd.sh && ./setup_dsd.sh
```

### Windows 10 / 11 (Command Prompt)

Double-click `setup_dsd.bat`, or run it from Command Prompt:

```bat
setup_dsd.bat
```

> [!IMPORTANT]
> Both scripts perform the same steps:
> 1. Detect already installed tools first (`iverilog`, `gtkwave`, `yosys`, `verilator`, `gcc`, `node`/`npm`, `netlistsvg`, and MSYS2/MinGW) and install only what is missing (`pacman -Sy --needed` on Windows).
> 2. On Windows, add missing tool bin folders to User `PATH` once (without duplicates) and leave PowerShell execution policy unchanged.
> 3. Prompt for a parent directory and create `DSD/` with the lab subfolders.
> 4. Copy `gen_tb.c` and `convert_tb.c` from the script directory if present, or fetch them from `https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/` otherwise, then compile both with `gcc -O2`.
> 5. Write `.vscode/settings.json`, `.vscode/extensions.json`, and on Windows `.vscode/tasks.json` plus `.vscode/schematic.bat` (workspace terminal defaults to Command Prompt, buttons and tasks run via `cmd.exe /c` and `netlistsvg.cmd`).

## VS Code extensions

### Terminal install

Linux:
```bash
code --install-extension mshr-h.veriloghdl && code --install-extension seunlanlege.action-buttons && code --install-extension SimonSiefke.svg-preview
```

Windows (Command Prompt):
```bat
code --install-extension mshr-h.veriloghdl && code --install-extension seunlanlege.action-buttons && code --install-extension SimonSiefke.svg-preview
```

### Manual install (`Ctrl + Shift + X`)

| Extension | ID | Purpose |
| :--- | :--- | :--- |
| Verilog-HDL/SystemVerilog/BSV | `mshr-h.veriloghdl` | Syntax highlighting and Verilator linting |
| Action Buttons | `seunlanlege.action-buttons` | Status bar command buttons |
| SVG Preview | `SimonSiefke.svg-preview` | Renders `schematic.svg` in a VS Code tab |

> [!TIP]
> Because `.vscode/extensions.json` is generated inside `DSD/`, VS Code prompts to install all three extensions automatically when the folder is first opened.

## Opening the workspace

1. Restart VS Code (required on Windows to pick up updated `PATH` entries).
2. Select **File -> Open Folder...** and choose the generated `DSD` folder.
3. If status bar buttons do not appear, open the Command Palette (`Ctrl + Shift + P`) and run:

```text
Developer: Reload Window
```

## Daily workflow

Create a subfolder per circuit under `01_Combinational/`, `02_Sequential/`, etc. (for example, `01_Combinational/Mux_4to1/mux_4_1.v`). Keep the design `.v` file open as the active tab before clicking a status bar button.

| Button | Action |
| :--- | :--- |
| ![Auto TB](https://img.shields.io/badge/Auto_TB-c586c0?style=flat-square) | Runs `gen_tb` on the active `.v` file to generate `tb_<module>.v` with a truth-table header, `$monitor`, `$dumpfile`, exhaustive `for` loop (up to 6 input bits) or random vectors, and clock/reset logic (`rst` and `rst_n`). |
| ![Convert TB](https://img.shields.io/badge/Convert_TB-9cdcfe?style=flat-square) | Runs `convert_tb` on a Vivado-style testbench and writes `<name>_iverilog.v` (adds `` `timescale `` and `$dumpfile`/`$dumpvars` if missing, replaces `$stop;` with `$finish;`, comments out `glbl` references, and warns on Xilinx primitives or SystemVerilog keywords). |
| ![Simulate](https://img.shields.io/badge/Simulate-4ec9b0?style=flat-square) | Compiles all `.v` files in the active circuit folder with `iverilog` and runs `vvp` to print the truth table. |
| ![Waveform](https://img.shields.io/badge/Waveform-569cd6?style=flat-square) | Compiles, simulates, and opens the `.vcd` file in GTKWave. |
| ![Schematic](https://img.shields.io/badge/Schematic-ce9178?style=flat-square) | Runs Yosys to generate `<name>_rtl.svg` (structured RTL via Graphviz `dot`) and `<name>_gates.svg` (gate-level via `netlistsvg` / `netlistsvg.cmd` on a white background), and opens both in VS Code. |
| ![Lint](https://img.shields.io/badge/Lint-dcdcaa?style=flat-square) | Runs `verilator --lint-only --timing -Wall` on the active file. |
| ![Clean](https://img.shields.io/badge/Clean-f44747?style=flat-square) | Removes temporary files (`sim.out`, `design.json`, `*.vcd`, `*_sim`, `*_rtl.svg`, `*_gates.svg`) in the active folder. |

## Folder structure

```text
DSD/
├── .vscode/
│   ├── convert_tb.c     # Vivado-to-Icarus testbench converter source
│   ├── convert_tb(.exe) # Compiled converter binary
│   ├── extensions.json  # Recommended VS Code extensions
│   ├── gen_tb.c         # C testbench generator source
│   ├── gen_tb(.exe)     # Compiled binary
│   ├── schematic.bat    # Windows schematic helper (checks yosys, calls netlistsvg.cmd)
│   ├── settings.json    # Action Buttons, Verilator, and Windows CMD default profile
│   └── tasks.json       # Windows cmd.exe tasks mirroring the status bar buttons
├── 01_Combinational/    # Gates, adders, subtractors, MUX/DeMUX, decoders, encoders
├── 02_Sequential/       # Flip-flops, latches, registers, counters
├── 03_FSM/              # Mealy and Moore finite state machines
├── 04_Testbenches/      # Standalone custom testbenches
├── 05_Datapath/         # ALUs and datapath units
├── 06_Protocols/        # UART, SPI, I2C
├── 07_FPGA/             # Synthesis and board experiments
└── 08_TermProjects/     # Course mini-projects
```

## Troubleshooting

> [!WARNING]
> Always focus a `.v` tab inside a circuit folder before running **Simulate**, **Waveform**, or **Schematic**. Running them with a `.vscode/` file focused fails with `*.v: No such file or directory`.

<details>
<summary><b>Recompiling <code>gen_tb.c</code> after edits</b></summary>

Linux:
```bash
gcc -O2 .vscode/gen_tb.c -o .vscode/gen_tb
```

Windows (Command Prompt):
```bat
gcc -O2 .vscode\gen_tb.c -o .vscode\gen_tb.exe
```

</details>

<details>
<summary><b>Windows <code>PATH</code> not detected</b></summary>

Verify these entries exist in **Environment Variables -> Path**, then restart VS Code:

```text
C:\iverilog\bin
```

```text
C:\msys64\ucrt64\bin
```

```text
C:\oss-cad-suite\bin
```

</details>

<details>
<summary><b>Multi-input gates split in schematics</b></summary>

Yosys decomposes multi-input Boolean operations (such as 3-input AND or 4-input OR) into trees of 2-input gates when exporting to `netlistsvg`. This does not affect Verilog behavior or simulation.

</details>

## Other open-source ECE tools

| Domain | Tools |
| :--- | :--- |
| Analog circuits and PCB layout | KiCad, `ngspice` |
| DSP and control systems | Python (`numpy`, `scipy`, `matplotlib`, `control`), GNU Octave |
| VLSI layout (GDSII) | Magic VLSI, KLayout |
| Embedded and IoT firmware | PlatformIO, Arduino CLI |
