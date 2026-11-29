# CVA6 core, flat and trimmed

This repository is a fork of [CVA6](https://github.com/openhwgroup/cva6) reduced to the RTL of the core, in one flat folder. The `main` branch holds upstream's history up to commit `90790e9`, followed by the commits that remove everything outside the core, bring the needed submodules in as plain files, flatten the tree and clean it up. The cleanup does not change the behaviour of the core.

## What is here

```
rtl/                      the design: every source file (.sv, .v) and header, flat
rtl/top_cva6.sv           the top-level
rtl/top_cva6_pkg.sv       the configuration and its knobs
tb/cva6_rvfi.sv           testbench helper: RVFI trace from the probes of the core
scripts/lint_knobs.py     lints the top-level for every combination of the knobs
flatten/Flist.flat        file list of top_cva6, in compile order
licenses/, LICENSE*       the license files of every source
```

The tree comes from the core's own file list, `core/Flist.cva6`, which every upstream target compiles, so it covers every configuration of the core: 32 or 64 bit, single or dual issue, with or without caches, FPU, MMU and PMP.

Not included: the system around the core (`corev_apu`: debug module, PLIC, CLINT, UART, AXI crossbar, FPGA tops), the verification environment, the OpenPiton integration, and the SRAM blackbox stubs of upstream's synthesis list. They are in upstream's repository and in this one's history.

## Changes from upstream

Each item is one commit on `main`, in this order.

- **Files outside the core removed**: everything that `core/Flist.cva6` does not reach, including the library files upstream vendors under `vendor/pulp-platform/` but the core does not use.
- **Submodules replaced with their files**: the three submodules the core needs become plain files, at the commits upstream records. The other submodules are dropped.

| Submodule                        | Commit    | Content                                           |
| -------------------------------- | --------- | ------------------------------------------------- |
| `openhwgroup/cv-hpdcache`        | `40d2897` | the caches                                        |
| `openhwgroup/cvfpu`              | `3eb6afe` | the FPU, with the T-Head divider files it vendors |
| `pulp-platform/fpu_div_sqrt_mvp` | `86e1f55` | the divider of the FPU (submodule of `cvfpu`)     |

Upstream applies its own patch to HPDcache before building (`verif/patches/hpdcache-bufferable-attribute.patch`); the core does not compile without it. The HPDcache files here carry that patch.

- **Tree flattened**: every source file moves to `rtl/`, unchanged, so git records the moves as renames and `git log --follow` reaches upstream's history of a file.
- **Headers flattened**: the headers that were included with a path sit in `rtl/` like every other file, and the include lines name them directly. `rtl/` is the only include directory.

| Upstream                                                               | Here                                         |
| ---------------------------------------------------------------------- | -------------------------------------------- |
| `vendor/pulp-platform/obi/include/obi/typedef.svh`                     | `rtl/obi_typedef.svh`                        |
| `vendor/pulp-platform/obi/include/obi/assign.svh`                      | removed with the unused OBI files, see below |
| `vendor/pulp-platform/common_cells/include/common_cells/registers.svh` | `rtl/registers.svh`                          |

- **One configuration package**: `rtl/top_cva6_pkg.sv` (package `top_cva6_pkg`) replaces the 36 `config/target/<target>/rtl_cfg_pkg.sv` files. It holds every field of the configuration with the value of the upstream `cv32a60x` target, and five knobs. The three lines of `riscv_pkg.sv` and `ariane_pkg.sv` that named the old package, `cva6_config_pkg`, name the new one, and an unused constant (`ariane_pkg::RVFI`) is removed.
- **One top-level**: `rtl/top_cva6.sv` (module `top_cva6`) replaces `cva6_example_obi`, `cva6_example_axi` and `cva6_example_l15`.
- **File, module and package names aligned**: every source file holds exactly one module or package, named after the file, and every package name ends in `_pkg`.

| Upstream                                              | Here                                                               |
| ----------------------------------------------------- | ------------------------------------------------------------------ |
| package `riscv` in `riscv_pkg.sv`                     | package `riscv_pkg`; every `riscv::` reference in the code follows |
| package `defs_div_sqrt_mvp` in `defs_div_sqrt_mvp.sv` | package `defs_div_sqrt_mvp_pkg` in `defs_div_sqrt_mvp_pkg.sv`      |
| module `ariane_regfile` in `ariane_regfile_ff.sv`     | same module in `ariane_regfile.sv`                                 |
| package `l15_pkg` in `dummy_l15_pkg.sv`               | same package in `l15_pkg.sv`                                       |

- **Unused OBI library files removed**: `obi_mux.sv`, `obi_demux.sv`, `obi_xbar.sv`, `obi_err_sbr.sv`, `obi_atop_resolver.sv`, `obi_intf.sv`, `obi_sram_shim.sv` and `obi_assign.svh`. The core uses only `obi_pkg` and `obi_typedef.svh`; the others serve upstream's testbench, and most held two modules per file.
- **Dead files removed**: 18 files that nothing reachable from `top_cva6` refers to, in any configuration. They are the CV-X-IF example coprocessor (`cvxif_example_coprocessor`, `instr_decoder`, `compressed_instr_decoder`, `copro_alu`, `cvxif_instr_pkg`), leftovers of an older cache (`axi_adapter`, `axi_shim`, `wt_cache_pkg`, `sram_cache`, `tc_sram_wrapper_cache_techno`) and unused library cells (`fifo_v3`, `lfsr_8bit`, `counter`, `delta_counter`, `stream_arbiter`, `stream_arbiter_flushable`, `stream_mux`, `stream_demux`). Every file left in `rtl/` is reachable from `top_cva6`.
- **Testbench helper moved**: `cva6_rvfi.sv`, which builds the RVFI trace from the probes of the core and is not part of the design, is in `tb/`.

## Configuration

The core is configured in `rtl/top_cva6_pkg.sv`. Five knobs are preprocessor defines, given on the tool command line; each has a default.

| Knob         | Default | Effect                                                                                  |
| ------------ | ------- | --------------------------------------------------------------------------------------- |
| `XLEN`       | 32      | 32 or 64-bit core                                                                       |
| `DUAL_ISSUE` | 0       | single or dual issue                                                                    |
| `CACHE`      | 0       | no cache and OBI memory buses, or instruction and data caches (HPDcache) on one AXI bus |
| `FPU`        | 0       | no FPU, or F at 32 bits and F and D at 64                                               |
| `CVXIF`      | 0       | CV-X-IF coprocessor interface off or on                                                 |

Every other field of the configuration is listed in the package, grouped by topic, with the value of upstream `cv32a60x`: edit it there. To switch a field per run, add a knob for it: one define at the top of the package and one line in the field list.

With the defaults the configuration is `cv32a60x` with the CV-X-IF interface off. `CVXIF=1` gives `cv32a60x` itself.

| Knob setting   | Fields it changes                                                    |
| -------------- | -------------------------------------------------------------------- |
| `XLEN=64`      | `XLEN`, `VLEN`, the user-bit widths                                  |
| `DUAL_ISSUE=1` | `SuperscalarEn`, `NrScoreboardEntries` (4 to 8)                      |
| `CACHE=1`      | `MemSubsystem`, the cache sizes and associativities, `DcacheIdWidth` |
| `FPU=1`        | `RVF`, and `RVD` at 64 bits                                          |
| `CVXIF=1`      | `CvxifEn`                                                            |

## Top-level

`top_cva6` has no parameters. Its memory port follows `CACHE`: `noc_req_o` and `noc_resp_i` carry the OBI buses of the pipeline without caches (`obi_noc_req_t`, `obi_noc_resp_t`) and one AXI bus with caches (`axi_noc_req_t`, `axi_noc_resp_t`). Both ports are plain vectors, as wide as the type in use, because the type of a port cannot depend on a constant; the other side casts them to the type. The core is instantiated as `gen_obi.cva6_top_i` or `gen_axi.cva6_top_i`.

Defining `RVFI_ENABLE` gives `rvfi_probes_o` its fields, for a testbench that traces the core. Without it the port is two unused bits, which keeps more than a thousand ports out of an implementation run.

## Using the tree

`flatten/Flist.flat` is a file list for any simulator or synthesis tool. It needs one variable, `CVA6_FLAT_DIR`, the root of the repository.

```bash
export CVA6_FLAT_DIR=$PWD
verilator --lint-only --no-timing -DXLEN=64 -DDUAL_ISSUE=1 -f flatten/Flist.flat --top-module top_cva6
```

## Checking

```bash
python3 scripts/lint_knobs.py --logs /tmp/cva6-lint
```

`lint_knobs.py` lints `top_cva6` with Verilator for the 32 combinations of the knobs, with the lint options of the CVA6 repository, and fails if any reports an error. Give it `KNOB=VALUE` arguments to restrict the combinations.

## Taking upstream updates

Fetch upstream and merge it into `main`. A change to a file that was only moved follows the rename into `rtl/`. Three cases need a hand:

- A change to a file removed here shows as a conflict: keep the file removed.
- A new file of the core arrives at its upstream path: move it to `rtl/` and add it to `flatten/Flist.flat`.
- A new commit of a submodule: copy the changed files of that submodule into `rtl/`, with upstream's patches for it applied.

Then run `scripts/lint_knobs.py`.

## License

The files keep their original licenses: Solderpad Hardware License and Apache-2.0 for the core and the libraries, as stated in each file header and in the license files under `licenses/` and at the root. `scripts/lint_knobs.py` is Apache-2.0. `top_cva6.sv` and `top_cva6_pkg.sv` derive from files of the CVA6 repository and keep their license.
