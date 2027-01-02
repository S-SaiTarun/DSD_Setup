# DSD_Setup

A setup tool that prepares a lightweight Digital System Design (DSD) and Verilog workspace inside Visual Studio Code on Linux and Windows.

## 1. What is this?

DSD_Setup automates installing an open-source Verilog toolchain and configuring VS Code with one-click status bar buttons for writing testbenches, adapting Vivado testbenches, simulating circuits, viewing waveforms, generating RTL and gate-level schematics, and linting.

Conventional FPGA vendor suites such as Xilinx Vivado are designed for full board-level synthesis, place-and-route, and bitstream generation. For introductory DSD lab work, installing and running a full suite demands substantial disk space, memory, and setup time when the task only involves simulating circuits and checking logic diagrams. DSD_Setup was created to replace that overhead with a smaller, faster workflow built around standard command-line tools and VS Code.

It is intended for students, instructors, and learners working on combinational circuits, sequential logic, finite state machines, datapaths, and Verilog coursework, especially on laptops with limited storage or memory. Instead of installing separate tools manually, editing `PATH`, or writing repetitive simulation commands for every lab, users run one setup script and work inside a ready-made `DSD` folder.

## 2. Advantages and what it installs

Practical advantages verified in this repository:

- **Targeted workflow:** covers testbench creation, simulation, waveforms, schematics, and linting without bundling FPGA bitstream toolchains.
- **Automated, repeatable setup:** checks which tools are already installed and only installs what is missing; skips recreating lab subfolders if `DSD/` already exists.
- **Self-contained C helpers:** compiles `gen_tb` and `convert_tb` locally so testbench generation and Vivado testbench conversion run quickly and offline after setup.
- **Open-source toolchain:** relies on established open-source simulation, synthesis, linting, and graphing tools.
- **Cross-platform:** provides parallel scripts for Debian/Ubuntu/Linux Mint (`setup_dsd.sh`) and Windows 10/11 (`setup_dsd.bat`). On Windows, commands run through `cmd.exe /c` and `netlistsvg.cmd`, so no PowerShell execution policy changes are required.

Tools and components prepared by the setup scripts:

| Component | Purpose |
| :--- | :--- |
| **Icarus Verilog (`iverilog`, `vvp`)** | Compiles and simulates Verilog designs and testbenches |
| **GTKWave (`gtkwave`)** | Views `.vcd` timing waveforms generated during simulation |
| **Yosys (`yosys`)** | Elaborates Verilog (`proc; opt`) and exports DOT and JSON netlists for schematics |
| **Graphviz (`dot`)** | Renders Yosys DOT output into `<name>_rtl.svg` using orthogonal left-to-right routing |
| **Verilator (`verilator`)** | Checks syntax, timing, and signal widths both live in VS Code and on demand |
| **`netlistsvg`** | Converts Yosys JSON netlists into gate-level `<name>_gates.svg` diagrams |
| **Node.js and `npm`** | Runtime and package manager used to install `netlistsvg` (and on Windows, Node.js adds a white background to `<name>_gates.svg`) |
| **GCC (`gcc`)** | Compiles `gen_tb.c` and `convert_tb.c` into native executables |
| **`curl`** | Downloads `gen_tb.c` and `convert_tb.c` from GitHub if they are not beside the setup script |
| **MSYS2 (Windows only)** | Installed via `winget` only when a required toolchain package is missing and `C:\msys64` is absent |
| **`gen_tb` and `convert_tb`** | Repository C utilities copied (or downloaded) into `DSD/.vscode/` and compiled with `gcc -O2` |
| **VS Code workspace files** | Generates `.vscode/settings.json`, `.vscode/extensions.json`, a workspace `README.md`, and on Windows `.vscode/tasks.json` and `.vscode/schematic.bat` |

The scripts do not install VS Code itself or its extensions. When you open the generated `DSD` folder, VS Code reads `.vscode/extensions.json` and prompts to install three recommended extensions: `mshr-h.veriloghdl` (syntax highlighting and Verilator linting), `seunlanlege.action-buttons` (status bar buttons), and `SimonSiefke.svg-preview` (renders SVG schematics inside VS Code tabs).

## 3. Installation and setup

### Linux (Debian, Ubuntu, Linux Mint)

Download `setup_dsd.sh` and double-click it.

If your file manager opens the script as text or blocks it from running, enable execution in the file's Properties dialog and choose to run it in a terminal.

### Windows 10 / 11

Download `setup_dsd.bat` and double-click it.

### What happens during setup

Both scripts run automatically through the same phases:

1. **Detect existing tools:** checks whether `iverilog`, `gtkwave`, `yosys`, `verilator`, `dot` (Graphviz), `gcc`, `curl`, `node`/`npm`, and `netlistsvg` are already installed. On Windows, the script checks both `PATH` and standard install folders (`C:\iverilog\bin`, `C:\msys64\ucrt64\bin`, `C:\oss-cad-suite\bin`, `C:\Program Files\nodejs`, and `%APPDATA%\npm`).
2. **Install only missing packages:** on Linux, runs `apt` only for missing system packages (prompting for your `sudo` password if needed), then installs `netlistsvg` globally via `npm` (retrying with `sudo` if permissions require it). On Windows, installs Node.js LTS and/or MSYS2 via `winget` if missing (accepting agreements automatically), installs only missing `mingw-w64-ucrt-x86_64-*` packages via MSYS2 `pacman -S --needed --noconfirm`, and installs `netlistsvg` via `npm.cmd`.
3. **Update User `PATH` (Windows only):** appends any detected tool folders to your User `PATH` without duplicates. PowerShell settings are left unchanged.
4. **Prompt for workspace location:** asks where to create the `DSD` folder. Press **Enter** to accept the default (your home directory on Linux, `%USERPROFILE%` on Windows), or type another parent path. Missing parent directories are created automatically. If `DSD/` already exists there, the script skips creating the lab subfolders and only refreshes `.vscode/` and the workspace `README.md`.
5. **Prepare C utilities (local-first with GitHub fallback):** copies `gen_tb.c` and `convert_tb.c` from the same folder as the setup script if present; otherwise downloads them with `curl` from `https://raw.githubusercontent.com/S-SaiTarun/DSD_Setup/main/`. Compiles both into `DSD/.vscode/` using `gcc -O2`.
6. **Write VS Code configuration:** creates `.vscode/settings.json`, `.vscode/extensions.json`, a workspace `README.md`, and on Windows `.vscode/tasks.json` and `.vscode/schematic.bat`.

**Fallback and error handling notes:**

- On Linux, the script stops on the first unexpected failure (`set -euo pipefail`).
- On Windows, if `winget` is missing when Node.js or MSYS2 is needed, the script pauses and exits after telling you to update App Installer from the Microsoft Store. If `curl.exe` is missing or a fallback download fails, it also pauses and exits. If `winget`, `pacman`, `npm.cmd`, or `gcc` fails, it prints a warning and continues so you can review what needs attention.

### Opening the prepared workspace

1. On Windows, restart VS Code after setup finishes if User `PATH` was updated so VS Code sees the new tool directories.
2. Open VS Code, select **File -> Open Folder...**, and choose the created `DSD` folder.
3. Accept the prompt to install the three recommended extensions.
4. If the buttons do not appear on the bottom status bar right away, open the Command Palette (`Ctrl + Shift + P`) and run `Developer: Reload Window`.

## 4. Features and project files

### Daily workflow and status bar buttons

Create one subfolder per circuit inside the category folders (for example, `01_Combinational/Half_Adder/half_adder.v`). Keep the Verilog `.v` file you want to work on open as the active tab before clicking any button. Because **Simulate** and **Waveform** compile all `*.v` files in the active file's folder together, keep unrelated circuits in separate subfolders.

VS Code renders the `$(name)` markers below as built-in Codicon icons on the bottom status bar, in this exact order from `.vscode/settings.json`. On Windows, matching entries are also available under **Terminal -> Run Task...** with a `DSD:` prefix.

| Configured button | Visual cue | What it does | When to use it |
| :--- | :--- | :--- | :--- |
| `$(play) Simulate` | Play icon (teal `#4ec9b0`) | Compiles all `*.v` files in the active circuit folder with `iverilog` and runs `vvp`, printing output in the terminal. | After writing or editing a design and its testbench to check simulation results and truth tables. |
| `$(sparkle) Auto TB` | Sparkle icon (purple `#c586c0`) | Runs `gen_tb` on the active `.v` file to create `tb_<module>.v` in the same folder with a truth-table header, `$monitor`, `$dumpfile`, optional clock/reset logic, and stimulus vectors. | When you have written a design module and want a starter testbench without typing boilerplate. |
| `$(arrow-swap) Convert TB` | Swap-arrows icon (light blue `#9cdcfe`) | Runs `convert_tb` on the active testbench to write `<name>_iverilog<ext>` (or `<name>_iverilog.v`) adjusted for Icarus Verilog. | When adapting a Vivado-style testbench to simulate in Icarus Verilog. |
| `$(pulse) Waveform` | Pulse icon (blue `#569cd6`) | Compiles all `*.v` files in the active folder, runs the simulation, and opens the generated `.vcd` file(s) in GTKWave. | When inspecting signal timing, clock edges, resets, or sequential state transitions visually. |
| `$(circuit-board) Schematic` | Circuit-board icon (peach `#ce9178`) | Runs Yosys to generate `<name>_rtl.svg` (via `show -format dot` and Graphviz `dot` with `-Gsplines=ortho -Grankdir=LR -Gnodesep=0.6 -Granksep=0.9`, deleting the temporary `.dot` file) and `<name>_gates.svg` (via `write_json` and `netlistsvg` / `netlistsvg.cmd` with an injected white background), then opens both in VS Code. | When you want both a structured RTL block view and a gate-level diagram of your Verilog file. |
| `$(check) Lint` | Checkmark icon (yellow `#dcdcaa`) | Runs `verilator --lint-only --timing -Wall` on the active file. | When tracking down syntax issues, width mismatches, latches, or unused signals. Verilator also runs continuously in the editor. |
| `$(trash) Clean` | Trash-can icon (red `#f44747`) | Deletes temporary `sim.out` and `design.json` plus `*.vcd`, `*_rtl.dot`, `*_rtl.svg`, and `*_gates.svg` in the active folder (and `*_sim` on Linux). | When you want to remove generated artifacts before submitting or archiving a lab folder. |

### Behavior details worth knowing

- **`gen_tb` (`Auto TB`):** strips `//` and `/* ... */` comments, parses the first `module` declaration and up to 64 `input`/`output` ports (ignoring `inout`), detects clock names containing `clk` and common reset names (`rst`, `reset`, `rst_n`, `reset_n`, `n_rst`, `clr`, `clr_n`, `clear`, treating `n_` prefixes and `_n` suffixes as active-low). For 1 to 6 combinational input bits it emits an exhaustive `for` loop; above 6 bits it emits 20 `$random` vectors; with no non-clock/non-reset inputs it waits `#200;`. It does not add a `` `timescale `` directive.
- **`convert_tb` (`Convert TB`):** adds `` `timescale 1ns/1ps `` if missing, inserts a `$dumpfile("dump.vcd")` and `$dumpvars` block after the module header if neither exists, replaces `$stop;` outside comments with `$finish;`, and comments out lines containing `glbl` with `// [convert_tb] `. It prints warnings if it detects common SystemVerilog keywords (suggesting `iverilog -g2012`) or Xilinx/Vivado primitives that plain Icarus Verilog may not simulate.
- **`Schematic` on Windows:** `.vscode\schematic.bat` checks that `yosys`, `dot.exe`, and `netlistsvg.cmd` are on `PATH` before running and prints a clear error message if any is missing.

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

Note: always focus a `.v` file inside a circuit folder before running **Simulate**, **Waveform**, or **Schematic**; running them with a file inside `.vscode/` focused will fail because no `.v` files are there.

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

## 5. Dependencies, licensing and contribution

### Dependencies

**Required on your machine before running setup:**

- **Visual Studio Code** (with the three recommended extensions installed after opening `DSD/`).
- **Internet access** during first-time setup to install missing tools, or if `gen_tb.c` and `convert_tb.c` are not placed next to the setup script.
- **Linux:** `apt` and `sudo` (Debian, Ubuntu, Linux Mint, or compatible distributions). Other Linux distributions need equivalent packages installed via their own package manager.
- **Windows:** `winget` (Microsoft App Installer) if Node.js or MSYS2 is not already installed.

**Installed automatically only if missing:**

- Icarus Verilog, GTKWave, Yosys, Verilator, Graphviz (`dot`), GCC, `curl`, Node.js/`npm`, and `netlistsvg` (plus MSYS2 on Windows if needed).

**Optional or platform-specific:**

- Existing installations in `C:\iverilog\bin` or `C:\oss-cad-suite\bin` on Windows are detected and reused rather than reinstalled.
- `netlistsvg` is only used for `<name>_gates.svg`, and Graphviz (`dot`) is only used for `<name>_rtl.svg`; simulation, waveforms, linting, and the C testbench helpers do not depend on them.

### Licensing

DSD_Setup is licensed under the **MIT License**. See [LICENSE](LICENSE) for the full text.

- **Copyright:** `Copyright (c) 2026 Sarvasiddi Sai Tarun (S-SaiTarun)`.
- **Permissions:** anyone may use, copy, modify, merge, publish, distribute, sublicense, and sell copies of DSD_Setup's own files.
- **Conditions:** the copyright notice and permission notice must be included in all copies or substantial portions of the software.
- **Warranty and liability:** the software is provided "as is", without warranty of any kind, and the authors or copyright holders are not liable for claims, damages, or other liability.

The MIT License applies **only** to the files authored in this repository (`setup_dsd.sh`, `setup_dsd.bat`, `gen_tb.c`, `convert_tb.c`, generated configuration templates, and documentation). It does **not** cover, own, or relicense any third-party tools, runtimes, or VS Code extensions installed or referenced by the scripts. Each third-party project keeps its own copyright and license terms (check each upstream repository for full license text):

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

### Contributions

Contributions, bug reports, documentation fixes, and feature suggestions from students and developers are welcome. To report an issue or submit an improvement, use GitHub Issues or open a pull request on the repository:

https://github.com/S-SaiTarun/DSD_Setup
