# CVA6 pipeline, flat and trimmed

A fork of [CVA6](https://github.com/openhwgroup/cva6) reduced to the RTL of the pipeline, in one flat folder. The `main` branch is upstream's history up to commit `90790e9`, followed by the commits that trim, flatten and clean the tree. The behaviour of the pipeline is unchanged.

## Layout

```
rtl/                           the pipeline, flat: every source file and header
rtl/top_esa_core.sv            the top-level
rtl/top_esa_core_pkg.sv        the configuration and its knobs
rtl/top_esa_core_types_pkg.sv  the built configuration and the types of the ports
rtl/Flist.flat                 file list of top_esa_core, in compile order
```

## What is and is not here

`top_esa_core` wraps `cva6_pipeline`: the whole CPU from fetch to commit, with its CSRs, and the MMU and PMP when enabled. It is the block meant to be synthesized and optimized.

Everything else comes from its own repository and is not copied here:

| Part                                          | Repository                         | Needed by the pipeline  |
| --------------------------------------------- | ---------------------------------- | ----------------------- |
| Library cells                                 | `pulp-platform/common_cells`       | always                  |
| OBI package                                   | `pulp-platform/obi`                | always                  |
| Memory cells                                  | `pulp-platform/tech_cells_generic` | with the MMU            |
| FPU                                           | `openhwgroup/cvfpu`                | with `FPU=1`            |
| Caches                                        | `openhwgroup/cv-hpdcache`          | no, they sit next to it |
| Cache glue, RVFI helper, system, verification | `openhwgroup/cva6`                 | no                      |

The repository therefore does not compile alone: the libraries must be on the tool's search path. The revisions upstream CVA6 uses at `90790e9` are the reference.

## Top-level

`top_esa_core` has no parameters. Besides clock, reset, boot address, hart ID, interrupts and the debug request, its ports are the cut between the pipeline and the caches:

- six request and response buses: `ypb_fetch`, `ypb_load`, `ypb_store`, `ypb_amo`, `ypb_mmu_ptw` and `ypb_zcmt`;
- the cache control and status signals, `icache_*` and `dcache_*`.

The port types are in `top_esa_core_types_pkg`. Defining `RVFI_ENABLE` gives `rvfi_probes_o` its fields, for a testbench that traces the core. The module that builds the RVFI trace from those probes, `cva6_rvfi`, is a testbench helper and stays in upstream's repository.

## Configuration

Four knobs are preprocessor defines, given on the tool command line.

| Knob         | Default | Effect                                    |
| ------------ | ------- | ----------------------------------------- |
| `XLEN`       | 32      | 32 or 64-bit core                         |
| `DUAL_ISSUE` | 0       | single or dual issue                      |
| `FPU`        | 0       | no FPU, or F at 32 bits and F and D at 64 |
| `CVXIF`      | 0       | CV-X-IF coprocessor interface off or on   |

Every other field is set in `rtl/top_esa_core_pkg.sv` and can be edited there. The values start from upstream's `cv32a60x` target, changed for an embedded, bare-metal core with caches next to it: machine mode only, atomics, the cycle and instruction counters and debug support on. The memory regions in the package (cacheable, executable, never accessed speculatively) describe the memory map of the system the core sits in, and must be kept in step with it.

## Changes from upstream

- **Trimmed to the pipeline**: the caches, the FPU, the library copies, the lockstep wrapper, the no-cache memory adapter and everything outside the core are removed.
- **Flattened**: every file sits in `rtl/`, which is the only include directory of the repository. The moves are git renames, so `git log --follow` reaches upstream's history of a file.
- **One configuration package and one top-level**: `top_esa_core_pkg` replaces the 36 per-target packages, and `top_esa_core` replaces `cva6_top`, `cva6` and the `cva6_example_*` top-levels.
- **Names aligned**: every file holds one module or package named after the file, and every package name ends in `_pkg` (`riscv` became `riscv_pkg`).

## Use

`rtl/Flist.flat` lists the files of this repository in compile order. Set `CVA6_FLAT_DIR` to the root of the repository, and give the tool the library files as well, with `cf_math_pkg` and `obi_pkg` before the list.

## Upstream updates

Merge upstream into `main`. A change to a file that was only moved follows the rename into `rtl/`. A change to a file removed here shows as a conflict: keep the file removed. A new file of the pipeline is moved to `rtl/` and added to `rtl/Flist.flat`.

## License

The files keep their original licenses, Solderpad Hardware License and Apache-2.0, as stated in each file header.
