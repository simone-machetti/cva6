# CVA6 core, flat and trimmed

A fork of [CVA6](https://github.com/openhwgroup/cva6) reduced to the RTL of the core, in one flat folder. The `main` branch is upstream's history up to commit `90790e9`, followed by the commits that trim, flatten and clean the tree. The behaviour of the core is unchanged.

## Layout

```
rtl/                  the design, flat: every source file and header
rtl/top_cva6.sv       the top-level
rtl/top_cva6_pkg.sv   the configuration and its knobs
rtl/Flist.flat        file list of top_cva6, in compile order
tb/cva6_rvfi.sv       testbench helper: RVFI trace from the probes of the core
```

The system around the core (`corev_apu`), the verification environment and the OpenPiton integration are not here; they are in upstream's repository.

## Changes from upstream

- **Trimmed**: only the files that upstream's core file list, `core/Flist.cva6`, reaches are kept. Files that no configuration of `top_cva6` uses are removed too.
- **Submodules inlined**: the three submodules the core needs are plain files, at the commits upstream records. The HPDcache files carry the patch upstream applies before building.

| Submodule                        | Commit    | Content                |
| -------------------------------- | --------- | ---------------------- |
| `openhwgroup/cv-hpdcache`        | `40d2897` | the caches             |
| `openhwgroup/cvfpu`              | `3eb6afe` | the FPU                |
| `pulp-platform/fpu_div_sqrt_mvp` | `86e1f55` | the divider of the FPU |

- **Flattened**: every file sits in `rtl/`, which is the only include directory. The moves are git renames, so `git log --follow` reaches upstream's history of a file.
- **One configuration package and one top-level**: `top_cva6_pkg` replaces the 36 per-target packages, and `top_cva6` replaces the `cva6_example_*` top-levels.
- **Names aligned**: every file holds one module or package named after the file, and every package name ends in `_pkg` (`riscv` became `riscv_pkg`, `defs_div_sqrt_mvp` became `defs_div_sqrt_mvp_pkg`).

## Configuration

Five knobs are preprocessor defines, given on the tool command line.

| Knob         | Default | Effect                                                           |
| ------------ | ------- | ---------------------------------------------------------------- |
| `XLEN`       | 32      | 32 or 64-bit core                                                |
| `DUAL_ISSUE` | 0       | single or dual issue                                             |
| `CACHE`      | 0       | no cache and OBI memory buses, or HPDcache caches on one AXI bus |
| `FPU`        | 0       | no FPU, or F at 32 bits and F and D at 64                        |
| `CVXIF`      | 0       | CV-X-IF coprocessor interface off or on                          |

Every other field is set in `rtl/top_cva6_pkg.sv`, with the value of upstream's `cv32a60x` target, and can be edited there. With the defaults the configuration is `cv32a60x` with CV-X-IF off.

## Top-level

`top_cva6` has no parameters. Its memory port, `noc_req_o` and `noc_resp_i`, carries the OBI buses of the pipeline without caches and one AXI bus with caches. Both ports are plain vectors, as wide as the struct in use (`obi_noc_req_t` or `axi_noc_req_t`, and the matching response type), to be cast on the other side. The core is instantiated as `gen_obi.cva6_top_i` or `gen_axi.cva6_top_i`.

Defining `RVFI_ENABLE` gives `rvfi_probes_o` its fields, for a testbench that traces the core.

## Use

`rtl/Flist.flat` works with any simulator or synthesis tool. Set `CVA6_FLAT_DIR` to the root of the repository.

```bash
export CVA6_FLAT_DIR=$PWD
verilator --lint-only --no-timing -DXLEN=64 -DDUAL_ISSUE=1 -f rtl/Flist.flat --top-module top_cva6
```

## Upstream updates

Merge upstream into `main`. A change to a file that was only moved follows the rename into `rtl/`. A change to a file removed here shows as a conflict: keep the file removed. A new file of the core is moved to `rtl/` and added to `rtl/Flist.flat`.

## License

The files keep their original licenses, Solderpad Hardware License and Apache-2.0, as stated in each file header.
