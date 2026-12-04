# ECSE 318 Labs

This repo contains group 10's problem solutions for the ECSE 318 Labs.

## Reports

All reports can be found in the `docs` directory.

## Entering the dev environment

### With Nix

Run `nix develop` from the repository root to enter the environment.

This provides all necessary programs for this project to run

### Without Nix

Install the following programs for the simulation pipeline:

- `podman` [optional - if vsim is available on PATH]
- `gtkwave` [optional - for wave.sh]
- `vcd2fst` [optional]

Install the following programs for the gate analysis pipeline \[optional\]:

- `sv2v`
- `yosys`

Install the following programs for the layout pipeline \[optional\]:

- `librelane`
- `klayout` [viewing]
- `magic-vlsi` [viewing]

Install the following programs for gate-level graphs/schematics \[optional\]:

- `graphviz` (`yosys show` renders through `dot`)
- `netlistsvg` [prettier schematics]
- `xdot` [interactive viewer]

The PDK (sky130) is fetched by `ciel` into the repo-local, gitignored `.ciel/` directory
(`PDK_ROOT` is set by the devshell).

Install the following programs for the rest of the development environment \[optional\]:

- `verible` (SystemVerilog LSP, lint, format)
- `vhdl_ls` (VHDL LSP - see "VHDL libraries" below for library mapping)
- `mdformat` (format)
- `spellcheck` (lint, format)
- `python3` (compiling assembly for l2p2)

Install the following programs for labs 5 and 6:

- `gcc`, `make`
- `bison`, `flex` (lab 5 parser)

## To run

- Enter the provided devshell with `nix` manually or through direnv
  - To use the nix devshell, ensure `nix` is installed and run `nix develop` from the
    repo root
  - Alternatively, without a devshell, ensure `podman` is installed
- To compile and simulate a problem, run `./sim.sh problemN` where `problemN` is
  replaced with the name of the directory to simulate
  - This sets up the work environment defined in each problem's `problem.env` config file
  - Verilog testbenches include their design dependencies, so only the testbench is passed
    to `vlog`; each source owns its direct includes and has an include guard
  - To compile a Verilog testbench without the script, run `vlog` from its problem directory,
    e.g. `cd l1p1 && vlog -sv -timescale 1ns/1ps tb/adder_tb.v`
  - Add `--local` (e.g. `./sim.sh --local problemN`) to use a locally installed ModelSim
    (`vsim` on `PATH`) instead of the podman container
  - VHDL problems (e.g. l3\*) set `HDL="vhdl"` in `problem.env`; sources are then
    compiled with `vcom` and the VCD is dumped by `common/run.do` instead of the
    testbench (see `problem_template.env`)

### VHDL libraries

Shared VHDL code lives in `common/lib/vhdl`. Every directory containing `*.vhd` files
maps to a logical library named by its path relative to `common/lib/vhdl` with `/`
joined as `_` — e.g. `common/lib/vhdl/util/tb/` is compiled into library `util_tb`.
Current libraries:

| Library  | Directory                   | Contents                                                    |
| -------- | --------------------------- | ----------------------------------------------------------- |
| `util`   | `common/lib/vhdl/util/`     | general helpers (`util_pkg`: `clog2`, `is_pow2`, `to_sl`, ...) |
| `util_tb`| `common/lib/vhdl/util/tb/`  | testbench helpers (`tb_pkg`: `check`, `check_eq`)           |
| `cells`  | `common/lib/vhdl/cells/`    | structural cells (`full_adder`, `cas`, `cas_row`, `csa`, `csa_wide`, `dff`, `dff_sc`, `mux`, `demux`, `ram`) |
| `arith`  | `common/lib/vhdl/arith/`    | arithmetic units (`conditional_sum_adder`, `add_sub`, `parallel_multiplier`, `shift_add_multiplier`, `multi_operand_adder`) |

`sim.sh` compiles all of them before the problem sources, ordered by the
`library X;` cross-references between them (or the subset/order listed in a
problem's `VHDL_LIBS`), so problem code can simply write:

```vhdl
library util;
use util.util_pkg.all;
...
u0 : entity cells.full_adder port map (...);
```

Within a library, files compile alphabetically; when that order would violate
dependencies, a `files.order` (one filename per line, `#` comments) pins the
compile order.

Editor support: `vhdl_ls` (provided by the dev shell; `std`/`ieee` are bundled)
reads `vhdl_ls.toml` at the repo root, which maps each library directory and each
problem directory to a logical library with the same naming rule — one entry per
problem (`work.` resolves within a problem's own library, mirroring ModelSim).
When adding a library or problem directory, add its line to `vhdl_ls.toml`. Keep
the editor workspace rooted at the repo root so the file is found.

- To view the waves, be in the provided devshell or ensure `gtkwave` and optionally
  `vcd2fst` is installed
  - Then run `./wave.sh problemN [--no-sim] [--no-gui]` like the sim script
  - Running wave without the `--no-sim` option WILL resimulate even if `sim.sh` was run
    prior
- For some problems, a `gates.sh` file may be provided
  - This shows a gate total for the design produced for that project
  - Each `gates.sh` has its own arguments, see its comments to see how to run
  - All gates scripts require `sv2v` and `yosys` to run, the devshell provides these

### Notes

- For problem 2, modify the `problem.env` to run the separate testbenches
  - One testbench is called `lookahead_adder_tb` and the other is called
    `lookahead_adder_cp_tb`

## Labs 5 and 6 (C programs)

Labs 5 and 6 are C programs built with `make`, not ModelSim problems. Run them from the
dev shell.

- The ISCAS circuits and input vectors are in `common/circuits` (`S27`, `S359`, `S385`)
- `l5/1BisonFlex` is the parser as provided; our working copy is in `l5/src`
- Lab 5:
  - `make -C l5` builds `l5/build/lab5`
  - `make -C l5 run C=S27` parses `common/circuits/S27.v` and saves the output to
    `l5/out/S27.log`
  - `make -C l5 lev C=S27` writes the intermediate file `l5/out/S27.lev`; lab5 takes
    the output path as its second argument
- Lab 6:
  - `make -C l6` builds `l6/build/lab6` from `l6/src`
  - `make -C l6 run C=S27 M=table` makes the lab 5 intermediate file, then simulates it
    with `common/circuits/S27.vec`; use `M=scan` for input scanning
  - `make -C l6 time C=S385` times both evaluate methods
- `make -C l5 clean` / `make -C l6 clean` remove `build/` and `out/`
- The flags use `-std=gnu17` because GCC 15 defaults to C23, which rejects the K&R
  style in the provided parser
