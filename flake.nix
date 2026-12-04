{
  description = "ECSE 318 Lab 1";

  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  outputs =
    { self, ... }@inputs:
    inputs.flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = inputs.nixpkgs.legacyPackages.${system};
        # circuit files for labs 5-6, leave them as given
        netlists = [
          "common/circuits/*"
          "l5/*"
          "l6/*"
        ];
        treefmtconfig = inputs.treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs = {
            mdformat = {
              enable = true;
              plugins = ps: [
                ps.mdformat-gfm
                ps.mdformat-frontmatter
              ];
              settings = {
                wrap = 88;
                end-of-line = "lf";
              };
            };
            shellcheck.enable = true;
            shfmt.enable = true;
            nixfmt.enable = true;
          };
          settings.formatter = {
            verible-verilog-format = {
              command = "${pkgs.verible}/bin/verible-verilog-format";
              options = [
                "--inplace"
                "--indentation_spaces"
                "4"
              ];
              includes = [
                "*.v"
                "*.sv"
                "*.vh"
                "*.svh"
              ];
              excludes = netlists;
            };
            verible-verilog-lint = {
              command = "${pkgs.verible}/bin/verible-verilog-lint";
              options = [ "--autofix=inplace" ];
              includes = [
                "*.v"
                "*.sv"
                "*.vh"
                "*.svh"
              ];
              excludes = netlists;
            };
            slang-lint = {
              # lints every problem with each tb as the top, file args are ignored
              command = pkgs.writeShellScriptBin "slang-lint" ''
                rc=0
                for env in */problem.env; do
                  dir="''${env%/problem.env}"
                  (
                    set -eu
                    cd "$dir"
                    source ./problem.env
                    shopt -s nullglob globstar
                    sources=()
                    for f in ''${SOURCES:-}; do sources+=("$f"); done
                    for d in ''${LIB_DIRS:-}; do
                      for g in "$d"/**/*.v; do sources+=("$g"); done
                    done
                    # same timescale as common/run.do
                    for tb in tb/*.v; do
                      echo "==> slang: ''${dir}''${tb}"
                      ${pkgs.sv-lang}/bin/slang --lint-only --timescale 1ns/1ps -Weverything -Werror \
                        "''${sources[@]}" "$tb" --top "$(basename "$tb" .v)"
                    done
                  ) || rc=1
                done
                exit "$rc"
              '';
              includes = [
                "*.v"
                "*.sv"
                "*/problem.env"
              ];
              excludes = netlists;
            };
            shellcheck.excludes = [
              ".envrc"
            ];
          };
        };
      in
      {
        formatter = treefmtconfig.config.build.wrapper;
        devShells = {
          default = pkgs.mkShell {
            packages = with pkgs; [
              gtkwave
              nil
              nixd
              verible
              vhdl-ls # config in vhdl_ls.toml
              haskellPackages.sv2v
              yosys
              sv-lang
              # layout
              librelane
              pdk-ciel
              klayout
              magic-vlsi
              # schematics, yosys show needs dot
              graphviz
              netlistsvg
              xdot
              # labs 5-6
              bison
              flex
              gdb
              valgrind
            ];

            shellHook = ''
              # keep the PDK in the repo instead of ~/.ciel
              export PDK_ROOT="$(git rev-parse --show-toplevel)/.ciel"

              echo "Lab1 dev shell."
              echo "  ./sim.sh  problemN   - compile + simulate problem N in the ModelSim container"
              echo "  ./wave.sh problemN   - simulate problem N, then open waveforms in gtkwave"
              echo "  librelane <cfg.yaml> - RTL -> GDSII layout (one-time PDK: ciel enable --pdk-family sky130)"
              echo "  make -C l5 run C=S27 - build + run the lab 5 netlist parser"
              echo "  make -C l6 run C=S27 - build + run the lab 6 simulator"
            '';
          };
        };
      }
    );
}
