# DSD_Setup

![Platform: Linux and Windows](https://img.shields.io/badge/Platform-Linux_%7C_Windows-2ea44f?style=flat-square)
![License: MIT](https://img.shields.io/badge/License-MIT-4ec9b0?style=flat-square)
![Toolchain: Icarus, Yosys, Verilator](https://img.shields.io/badge/Toolchain-Icarus_%7C_Yosys_%7C_Verilator-2ea44f?style=flat-square)
![Editor: VS Code](https://img.shields.io/badge/Editor-VS_Code-4ec9b0?style=flat-square)

Setup scripts and two small C helpers that prepare a Digital System Design (DSD) and Verilog workspace inside Visual Studio Code on Linux and Windows.

## 1. What is this?

DSD_Setup installs an open-source Verilog toolchain and configures VS Code with status bar buttons for writing testbenches, adapting Vivado testbenches, simulating circuits, viewing waveforms, generating RTL and gate-level schematics, and linting.

Conventional FPGA suites such as Xilinx Vivado handle full board synthesis, place-and-route, and bitstream generation. For introductory DSD labs, that brings heavy disk, memory, and setup requirements when you only need to simulate circuits and inspect logic diagrams. DSD_Setup replaces that overhead with standard command-line tools wired into VS Code.

It fits students, instructors, and learners working on combinational circuits, sequential logic, finite state machines, datapaths, and Verilog coursework, particularly on laptops with limited storage or memory. You run one script instead of installing separate tools, editing `PATH` by hand, or retyping simulation commands for every lab.

---

## 2. Advantages and what it installs

DSD_Setup keeps the toolchain focused on coursework: it handles testbench creation, simulation, waveforms, schematics, and linting without bundling FPGA bitstream tools. It compiles `gen_tb` and `convert_tb` locally so both utilities run quickly and offline after setup. Everything relies on established open-source tools, with parallel scripts for Debian/Ubuntu/Linux Mint (`setup_dsd.sh`) and Windows 10/11 (`setup_dsd.bat`). On Windows, buttons and tasks run through `cmd.exe /c` and `netlistsvg.cmd`, so you never have to change PowerShell execution policy.

> [!TIP]
> You can re-run the setup script safely. It checks for already-installed tools before downloading anything, and if `DSD/` already exists at your chosen path, it skips creating the lab subfolders and only refreshes `.vscode/` and the workspace `README.md`.

Tools and components prepared by the setup scripts:

| Component | Purpose |
| :--- | :--- |
| **Icarus Verilog (`iverilog`, `vvp`)** | Compiles and simulates Verilog designs and testbenches |
| **GTKWave (`gtkwave`)** | Views `.vcd` timing waveforms generated during simulation |
| **Yosys (`yosys`)** | Checks hierarchy (`hierarchy -check -auto-top`), elaborates Verilog (`proc; opt`), and exports DOT and gate-level JSON (`techmap; opt`) netlists for schematics |
| **Graphviz (`dot`)** | Renders Yosys DOT output into `<name>_rtl.svg` using orthogonal left-to-right routing |
| **Verilator (`verilator`)** | Checks syntax, timing, and signal widths both live in VS Code and on demand |
| **`netlistsvg`** | Converts Yosys JSON netlists into gate-level `<name>_gates.svg` diagrams |
| **Node.js and `npm`** | Runtime and package manager used to install `netlistsvg` (and on Windows, Node.js adds a white background to `<name>_gates.svg`) |
| **GCC (`gcc`)** | Compiles `gen_tb.c` and `convert_tb.c` into native executables |
| **`curl`** | Downloads `gen_tb.c` and `convert_tb.c` from GitHub if they are not beside the setup script |
| **MSYS2 (Windows only)** | Installed via `winget` only when a required toolchain package is missing and `C:\msys64` is absent |
| **`gen_tb` and `convert_tb`** | Repository C utilities copied (or downloaded) into `DSD/.vscode/` and compiled with `gcc -O2` |
| **VS Code workspace files** | Generates `.vscode/settings.json`, `.vscode/extensions.json`, a workspace `README.md`, and on Windows `.vscode/tasks.json` and `.vscode/schematic.bat` |

The scripts do not install VS Code itself or its extensions. When you open the generated `DSD` folder, VS Code reads `.vscode/extensions.json` and prompts you to install three recommended extensions: `mshr-h.veriloghdl` (syntax highlighting and Verilator linting), `seunlanlege.action-buttons` (status bar buttons), and `SimonSiefke.svg-preview` (renders SVG schematics inside VS Code tabs).

---

## 3. Installation and setup

### Linux (Debian, Ubuntu, Linux Mint)

Download `setup_dsd.sh` and double-click it.

If your file manager opens the script as text or blocks it from running, enable execution in the file's Properties dialog and choose to run it in a terminal.

### Windows 10 / 11

Download `setup_dsd.bat` and double-click it.

### What happens during setup

Both scripts run through the same sequence:

1. Check whether `iverilog`, `gtkwave`, `yosys`, `verilator`, `dot` (Graphviz), `gcc`, `curl`, `node`/`npm`, and `netlistsvg` are already installed. On Windows, the script checks both `PATH` and standard install folders (`C:\iverilog\bin`, `C:\msys64\ucrt64\bin`, `C:\oss-cad-suite\bin`, `C:\Program Files\nodejs`, and `%APPDATA%\npm`).
2. Install only missing packages. On Linux, the script runs `apt` for missing system packages (prompting for your `sudo` password if needed), then installs `netlistsvg` globally via `npm` (retrying with `sudo` if permissions require it). On Windows, it installs Node.js LTS and/or MSYS2 via `winget` when missing (accepting agreements automatically), installs only missing `mingw-w64-ucrt-x86_64-*` packages via MSYS2 `pacman -S --needed --noconfirm`, and installs `netlistsvg` via `npm.cmd`.
3. Update User `PATH` on Windows only, appending detected tool folders without duplicates and leaving PowerShell settings unchanged.
4. Ask where to create the `DSD` folder. If `DSD/` already exists there, the script skips creating the lab subfolders and only refreshes `.vscode/` and the workspace `README.md`.
5. Copy `gen_tb.c` and `convert_tb.c` from the same folder as the setup script if present; otherwise download them with `curl` from `https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/`. Compile both into `DSD/.vscode/` with `gcc -O2`.
6. Write `.vscode/settings.json`, `.vscode/extensions.json`, a workspace `README.md`, and on Windows `.vscode/tasks.json` and `.vscode/schematic.bat`.

> [!TIP]
> Both scripts open a native folder picker dialog (`zenity`/`kdialog` on Linux, `FolderBrowserDialog` on Windows) and fall back to a text prompt defaulting to your home directory (`%USERPROFILE%` on Windows) if canceled or running headless. Surrounding quotes are stripped automatically, and missing parent directories are created. Both scripts also pause before closing on completion or error so double-click runs stay readable.

> [!WARNING]
> **Windows restart & fallback behavior:** After setup on Windows, restart VS Code if User `PATH` changed so it picks up the new tool folders. If `winget` is missing when Node.js or MSYS2 is needed, or if `curl.exe` is missing or a fallback download fails, the Windows script pauses and exits (update App Installer from the Microsoft Store if `winget` is missing). If `winget`, `pacman`, `npm.cmd`, or `gcc` fails, it prints a warning and continues. On Linux, `setup_dsd.sh` stops on the first unexpected failure (`set -euo pipefail`).

### Opening the prepared workspace

1. Open VS Code, select **File -> Open Folder...**, and choose the created `DSD` folder.
2. Accept the prompt to install the three recommended extensions.
3. If the buttons do not appear on the bottom status bar right away, open the Command Palette (`Ctrl + Shift + P`) and run `Developer: Reload Window`.

---

## 4. Features and project files

### Daily workflow and status bar buttons

Create one subfolder per circuit inside the category folders (for example, `01_Combinational/Half_Adder/half_adder.v`). Because **Simulate** and **Waveform** compile all `*.v` files in the active file's folder together, keep unrelated circuits in separate subfolders.

> [!NOTE]
> Always keep a `.v` file inside a circuit subfolder focused as the active tab before clicking **Simulate**, **Waveform**, or **Schematic**. Running them with a file inside `.vscode/` focused fails because no `.v` files live there.

VS Code renders each `$(name)` token below as a built-in Codicon icon on the bottom status bar, in this exact order from `.vscode/settings.json`. On Windows, matching entries also appear under **Terminal -> Run Task...** with a `DSD:` prefix.

| Configured button | Visual cue | What it does | When to use it |
| :--- | :--- | :--- | :--- |
| `$(play) Simulate` | Play icon (teal `#4ec9b0`) | Compiles all `*.v` files in the active circuit folder with `iverilog` and runs `vvp`, printing output in the terminal. | After writing or editing a design and its testbench to check simulation results and truth tables. |
| `$(sparkle) Auto TB` | Sparkle icon (purple `#c586c0`) | Runs `gen_tb` on the active `.v` file to create `tb_<module>.v` in the same folder with a truth-table header, `$monitor`, `$dumpfile`, optional clock/reset logic, and stimulus vectors. | When you have written a design module and want a starter testbench without typing boilerplate. |
| `$(arrow-swap) Convert TB` | Swap-arrows icon (light blue `#9cdcfe`) | Runs `convert_tb` on the active testbench to write `<name>_iverilog<ext>` (or `<name>_iverilog.v`) adjusted for Icarus Verilog. | When adapting a Vivado-style testbench to simulate in Icarus Verilog. |
| `$(pulse) Waveform` | Pulse icon (blue `#569cd6`) | Compiles all `*.v` files in the active folder, runs the simulation, and opens the generated `.vcd` file(s) in GTKWave. | When inspecting signal timing, clock edges, resets, or sequential state transitions visually. |
| `$(circuit-board) Schematic` | Circuit-board icon (peach `#ce9178`) | Checks that `yosys`, `dot`, and `netlistsvg` (`netlistsvg.cmd` on Windows) are available, then runs Yosys to generate `<name>_rtl.svg` (`hierarchy -check -auto-top; proc; opt; show -format dot` rendered via Graphviz `dot -Tsvg -Gsplines=ortho -Grankdir=LR -Gnodesep=0.6 -Granksep=0.9`, removing `<name>_rtl.dot`) and `<name>_gates.svg` (`hierarchy -check -auto-top; proc; opt; techmap; opt; write_json "<name>.json"` rendered via `netlistsvg` / `netlistsvg.cmd`, removing `<name>.json`, with an injected white background), and opens both in VS Code. | When you want both a structured RTL block view and a gate-level diagram of your Verilog file. |
| `$(check) Lint` | Checkmark icon (yellow `#dcdcaa`) | Runs `verilator --lint-only --timing -Wall` on the active file. | When tracking down syntax issues, width mismatches, latches, or unused signals. Verilator also runs continuously in the editor. |
| `$(trash) Clean` | Trash-can icon (red `#f44747`) | Deletes temporary `sim.out` and `design.json` plus `*.vcd`, `*_rtl.dot`, `*_rtl.svg`, `*_gates.svg`, and `<name>.json` in the active folder (and `*_sim` on Linux). | When you want to remove generated artifacts before submitting or archiving a lab folder. |

<details>
<summary><strong>Behavior details: gen_tb, convert_tb, and schematic.bat</strong></summary>

- **`gen_tb` (`Auto TB`):** strips `//` and `/* ... */` comments, parses the first `module` declaration and up to 64 `input`/`output` ports (ignoring `inout`), detects clock names containing `clk` and common reset names (`rst`, `reset`, `rst_n`, `reset_n`, `n_rst`, `clr`, `clr_n`, `clear`, treating `n_` prefixes and `_n` suffixes as active-low). For 1 to 6 combinational input bits it emits an exhaustive `for` loop; above 6 bits it emits 20 `$random` vectors; with no non-clock/non-reset inputs it waits `#200;`. It does not add a `` `timescale `` directive.
- **`convert_tb` (`Convert TB`):** adds `` `timescale 1ns/1ps `` if missing, inserts a `$dumpfile("dump.vcd")` and `$dumpvars` block after the module header if neither exists, replaces `$stop;` outside comments with `$finish;`, and comments out lines containing `glbl` with `// [convert_tb] `. It prints warnings if it detects common SystemVerilog keywords (suggesting `iverilog -g2012`) or Xilinx/Vivado primitives that plain Icarus Verilog may not simulate.
- **`Schematic` checks and error messages:** on Linux, the button checks `yosys`, `dot`, and `netlistsvg` before running and suggests `sudo apt install yosys graphviz` or `sudo npm install -g netlistsvg` if any is missing. On Windows, `.vscode\schematic.bat` checks `yosys`, `dot`, and `netlistsvg.cmd` on `PATH` and points to `C:\msys64\ucrt64\bin` (or re-running `setup_dsd.bat` for `netlistsvg.cmd`) if any is missing.

</details>

### Generated workspace structure

```text
DSD/
├── .vscode/
│   ├── convert_tb.c        # Source for Vivado-to-Icarus testbench converter
│   ├── convert_tb(.exe)    # Compiled converter executable
│   ├── extensions.json     # Recommended VS Code extensions
│   ├── gen_tb.c            # Source for automatic testbench generator
│   ├── gen_tb(.exe)        # Compiled testbench generator executable
│   ├── schematic.bat       # Windows helper that checks tools and builds both SVGs
│   ├── settings.json       # Verilator settings, status bar buttons, Windows CMD default
│   └── tasks.json          # Windows cmd.exe task equivalents
├── 01_Combinational/
├── 02_Sequential/
├── 03_FSM/
├── 04_Testbenches/
├── 05_Datapath/
├── 06_Protocols/
├── 07_FPGA/
├── 08_TermProjects/
└── README.md               # Quick reference written by the setup script
```

### Repository files

| File | Role |
| :--- | :--- |
| `setup_dsd.sh` | Linux installer and workspace generator for `apt`-based distributions |
| `setup_dsd.bat` | Windows installer and workspace generator using `winget`, MSYS2 `pacman`, `npm.cmd`, and `cmd.exe` |
| `gen_tb.c` | Standalone C source for the automatic Verilog testbench generator |
| `convert_tb.c` | Standalone C source for the Vivado-to-Icarus testbench converter |
| `README.md` | Project documentation (this file) |
| `LICENSE` | MIT License covering DSD_Setup's own files |
| `.gitignore` | Git ignore rules for generated workspaces, binaries, waveforms, and editor files |
| `half_adder.vcd` | Sample VCD waveform file in the repository root; not used by the setup scripts |

---

## 5. Dependencies, licensing and contribution

### Dependencies

Before running setup, you need Visual Studio Code (the three recommended extensions install after opening `DSD/`) and internet access to fetch missing tools or download `gen_tb.c` and `convert_tb.c` when they are not beside the script. Linux setup expects `apt` and `sudo` (Debian, Ubuntu, Linux Mint, or compatible distributions; other distributions need equivalent packages installed through their own package manager). Windows setup uses `winget` (Microsoft App Installer) when Node.js or MSYS2 is missing.

If missing, the scripts install Icarus Verilog, GTKWave, Yosys, Verilator, Graphviz (`dot`), GCC, `curl`, Node.js/`npm`, and `netlistsvg` (plus MSYS2 on Windows when needed).

Two details are platform- or workflow-specific: existing Windows installations in `C:\iverilog\bin` or `C:\oss-cad-suite\bin` are detected and reused rather than reinstalled, and Graphviz (`dot`) and `netlistsvg` are only required for `<name>_rtl.svg` and `<name>_gates.svg` respectively (simulation, waveforms, linting, and the C testbench helpers do not depend on them).

### Licensing

DSD_Setup is licensed under the **MIT License**. See [LICENSE](LICENSE) for the full text.

- **Copyright:** `Copyright (c) 2026 Sarvasiddi Sai Tarun (S-SaiTarun)`.
- **Permissions:** anyone may use, copy, modify, merge, publish, distribute, sublicense, and sell copies of DSD_Setup's own files.
- **Conditions:** the copyright notice and permission notice must be included in all copies or substantial portions of the software.
- **Warranty and liability:** the software is provided "as is", without warranty of any kind, and the authors or copyright holders are not liable for claims, damages, or other liability.

The MIT License applies **only** to the files authored in this repository (`setup_dsd.sh`, `setup_dsd.bat`, `gen_tb.c`, `convert_tb.c`, generated configuration templates, and documentation). It does **not** cover, own, or relicense any third-party tools, runtimes, or VS Code extensions installed or referenced by the scripts. Each upstream project keeps its own copyright and license terms (check each upstream repository for full license text).

<details>
<summary><strong>Third-party tools and licenses</strong></summary>

| Project | Official site / repository | Primary license |
| :--- | :--- | :--- |
| Icarus Verilog | https://github.com/steveicarus/iverilog | GPL-2.0-or-later |
| GTKWave | https://github.com/gtkwave/gtkwave | GPL-2.0-only |
| Yosys | https://github.com/YosysHQ/yosys | ISC |
| Verilator | https://github.com/verilator/verilator | LGPL-3.0-only OR Artistic-2.0 |
| Graphviz | https://gitlab.com/graphviz/graphviz | EPL-2.0 |
| `netlistsvg` | https://github.com/nturley/netlistsvg | MIT |
| GCC | https://gcc.gnu.org | GPL-3.0-or-later / GPL-2.0-or-later (component-dependent) |
| Node.js | https://github.com/nodejs/node | MIT (bundled dependencies carry their own licenses) |
| npm CLI | https://github.com/npm/cli | Artistic-2.0 |
| curl | https://curl.se | curl license (MIT/X-style permissive) |
| MSYS2 | https://www.msys2.org | BSD-3-Clause (installer/scripts; packages carry their own licenses) |
| Verilog-HDL/SystemVerilog/BSV extension | https://github.com/mshr-h/vscode-verilog-hdl-support | MIT |
| Action Buttons extension | https://github.com/seunlanlege/vscode-action-buttons | MIT |
| SVG Preview extension | https://github.com/SimonSiefke/vscode-svg-preview | MIT |

</details>

### Contributions

Contributions, bug reports, documentation fixes, and feature suggestions from students and developers are welcome. To report an issue or send an improvement, use GitHub Issues or open a pull request on the repository:

https://github.com/S-SaiTarun/DSD_Setup
