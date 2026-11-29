// -----------------------------------------------------------------------------
// Copyright 2022 Thales DIS design services SAS
// Author: Simone Machetti
// SPDX-License-Identifier: Apache-2.0 WITH SHL-2.0
//
// Description: Configuration of the CVA6 core. One package replaces the
// per-target configuration packages of the CVA6 repository: every field holds
// the value of its cv32a60x target, except the few driven by the knobs below
// and the CV-X-IF interface, which is off by default. Any field can be edited
// here; to switch one per run, add a knob for it.
//
// Knobs: preprocessor defines, set on the tool command line (-DXLEN=64).
//   XLEN        32 (default) or 64: width of the core.
//   DUAL_ISSUE  0 (default) or 1: single or dual issue.
//   CACHE       0 (default) or 1: no cache and OBI memory buses, or instruction
//               and data caches (HPDcache) on one AXI bus.
//   FPU         0 (default) or 1: no FPU, or F at 32 bits and F and D at 64.
//   CVXIF       0 (default) or 1: CV-X-IF coprocessor interface off or on.
// -----------------------------------------------------------------------------

`ifndef XLEN
`define XLEN 32
`endif
`ifndef DUAL_ISSUE
`define DUAL_ISSUE 0
`endif
`ifndef CACHE
`define CACHE 0
`endif
`ifndef FPU
`define FPU 0
`endif
`ifndef CVXIF
`define CVXIF 0
`endif

package top_cva6_pkg;

  // ---------------------------------------------------------------------------
  // Knobs
  // ---------------------------------------------------------------------------
  localparam int unsigned Xlen = `XLEN;
  localparam bit DualIssue = `DUAL_ISSUE;
  localparam bit Cache = `CACHE;
  localparam bit Fpu = `FPU;
  localparam bit Cvxif = `CVXIF;

  // ---------------------------------------------------------------------------
  // Constants the packages of the core read from this one
  // ---------------------------------------------------------------------------
  localparam CVA6ConfigXlen = Xlen;
  localparam CVA6ConfigDataUserWidth = Xlen;

  localparam CVA6ConfigAxiIdWidth = 5;
  localparam CVA6ConfigAxiAddrWidth = 64;
  localparam CVA6ConfigAxiDataWidth = 64;

  // ---------------------------------------------------------------------------
  // Configuration
  // ---------------------------------------------------------------------------
  localparam config_pkg::cva6_user_cfg_t cva6_cfg = '{
      // ----------------------------------------------------------------------
      // Basics
      // ----------------------------------------------------------------------
      // General Purpose Register Size (in bits)
      // Knob XLEN
      XLEN: unsigned'(Xlen),
      // Virtual address Size (in bits)
      // Knob XLEN
      VLEN: unsigned'(Xlen),
      // ----------------------------------------------------------------------
      // Technology
      // ----------------------------------------------------------------------
      // Is FPGA optimization of CV32A6 for Xilinx and Altera
      FpgaEn: bit'(0),
      // Is FPGA optimization for Altera FPGA
      FpgaAlteraEn: bit'(0),
      // Is Techno Cut instantiated
      TechnoCut: bit'(1),
      // ----------------------------------------------------------------------
      // Pipeline
      // ----------------------------------------------------------------------
      // Enable superscalar* with 2 issue ports and 2 commit ports.
      // Knob DUAL_ISSUE
      SuperscalarEn: bit'(DualIssue),
      // Enable ALU-ALU bypass (superscalar mode only)
      ALUBypass: bit'(0),
      // Number of commit ports. Forced to 2 if SuperscalarEn.
      NrCommitPorts: unsigned'(1),
      // Scoreboard length
      // Knob DUAL_ISSUE
      NrScoreboardEntries: unsigned'(DualIssue ? 8 : 4),
      // Load buffer entry buffer
      NrLoadBufEntries: unsigned'(2),
      // Load cycle latency number
      NrLoadPipeRegs: int'(0),
      // Store cycle latency number
      NrStorePipeRegs: int'(0),
      // Depth of the store buffer FIFO tracking the stores granted but not yet
      // acknowledged, so that a colliding load waits for them. 0 disables the tracking,
      // which is only safe when nothing buffers the accesses between the store bus and the
      // memory.
      NrStoreInFlight: unsigned'(0),
      // Maximum number of outstanding stores
      MaxOutstandingStores: unsigned'(7),
      // ----------------------------------------------------------------------
      // Branch prediction
      // ----------------------------------------------------------------------
      // Branch predictor type
      BPType: config_pkg::BHT,
      // Branch history entries
      BHTEntries: unsigned'(32),
      // Branch history bits
      BHTHist: unsigned'(3),
      // Branch target buffer entries
      BTBEntries: unsigned'(0),
      // Return address stack depth
      RASDepth: unsigned'(2),
      // ----------------------------------------------------------------------
      // Instruction-set extensions
      // ----------------------------------------------------------------------
      // Atomic RISC-V extension
      RVA: bit'(0),
      // Bit manipulation RISC-V extension
      RVB: bit'(1),
      // Compress RISC-V extension
      RVC: bit'(1),
      // Zcb RISC-V extension
      RVZCB: bit'(1),
      // Zcmp RISC-V extension
      RVZCMP: bit'(0),
      // Zcmt RISC-V extension
      RVZCMT: bit'(0),
      // Zicond RISC-V extension
      RVZiCond: bit'(0),
      // Zicbom RISC-V extension (cache management / CBO)
      RVZiCbom: bit'(0),
      // Zicntr RISC-V extension
      RVZicntr: bit'(0),
      // Zifencei RISC-V extension
      RVZifencei: bit'(1),
      // Zihpm RISC-V extension
      RVZihpm: bit'(0),
      // Scalar Cryptography RISC-V extension
      ZKN: bit'(0),
      // Vector RISC-V extension
      RVV: bit'(0),
      // Hypervisor RISC-V extension
      RVH: bit'(0),
      // Big endian data accesses: mstatus.MBE, SBE and UBE are writable
      BigEndianEn: bit'(0),
      // Floating Point
      // Knob FPU
      RVF: bit'(Fpu),
      // Floating Point
      // Knob FPU
      RVD: bit'(Fpu && Xlen == 64),
      // Non standard 16bits Floating Point extension
      XF16: bit'(0),
      // Non standard 16bits Floating Point Alt extension
      XF16ALT: bit'(0),
      // Non standard 8bits Floating Point extension
      XF8: bit'(0),
      // Non standard Vector Floating Point extension
      XFVec: bit'(0),
      // ----------------------------------------------------------------------
      // Coprocessor interface (CV-X-IF)
      // ----------------------------------------------------------------------
      // CV-X-IF coprocessor interface enable
      // Knob CVXIF
      CvxifEn: bit'(Cvxif),
      // Coprocessor type
      CoproType: config_pkg::COPRO_NONE,
      // ----------------------------------------------------------------------
      // Privilege and system
      // ----------------------------------------------------------------------
      // Supervisor mode
      RVS: bit'(0),
      // User mode
      RVU: bit'(0),
      // MMU
      MmuPresent: bit'(0),
      // Software interrupts are enabled
      SoftwareInterruptEn: bit'(0),
      // Perf counters
      PerfCounterEn: bit'(0),
      // Tval Support Enable
      TvalEn: bit'(0),
      // MTVEC CSR supports only direct mode
      DirectVecOnly: bit'(1),
      // ----------------------------------------------------------------------
      // Fixed addresses
      // ----------------------------------------------------------------------
      // Address to jump when halt request
      HaltAddress: 64'h800,
      // Address to jump when exception
      ExceptionAddress: 64'h808,
      // Base address of the debug module
      DmBaseAddress: 64'h0,
      // ----------------------------------------------------------------------
      // Debug and triggers
      // ----------------------------------------------------------------------
      // Debug support
      DebugEn: bit'(0),
      // Trigger Module Sdtrig Extension
      Sdtrig: bit'(0),
      SdtrigMcontrol6: bit'(0),
      SdtrigMcontrol6ExecAddr: bit'(0),
      SdtrigMcontrol6ExecData: bit'(0),
      SdtrigMcontrol6Store: bit'(0),
      SdtrigMcontrol6LoadAddr: bit'(0),
      SdtrigMcontrol6LoadData: bit'(0),
      SdtrigIcount: bit'(0),
      SdtrigEtrigger: bit'(0),
      SdtrigItrigger: bit'(0),
      SdtrigNrTriggers: int'(4),
      SdtrigTriggerChaining: bit'(0),
      SdtrigSupportedActions: 2'b01,
      SdtrigSupportedMatch: 10'b00_0000_0001,
      SdtrigSupportTextra: bit'(0),
      // ----------------------------------------------------------------------
      // Physical memory protection (PMP)
      // ----------------------------------------------------------------------
      // PMP entries number
      NrPMPEntries: unsigned'(0),
      // PMP CSR configuration reset values
      PMPCfgRstVal: {64{64'h0}},
      // PMP CSR address reset values
      PMPAddrRstVal: {64{64'h0}},
      // PMP CSR read-only bits
      PMPEntryReadOnly: 64'd0,
      // PMP NA4 and NAPOT mode enable
      PMPNapotEn: bit'(0),
      // ----------------------------------------------------------------------
      // Memory regions
      // ----------------------------------------------------------------------
      // PMA non idempotent rules number
      NrNonIdempotentRules: unsigned'(0),
      // PMA NonIdempotent region base address
      NonIdempotentAddrBase: 1024'({64'b0, 64'b0}),
      // PMA NonIdempotent region length
      NonIdempotentLength: 1024'({64'b0, 64'b0}),
      // PMA regions with execute rules number
      NrExecuteRegionRules: unsigned'(0),
      // PMA Execute region base address
      ExecuteRegionAddrBase: 1024'({64'h8000_0000, 64'h1_0000, 64'h0}),
      // PMA Execute region address base
      ExecuteRegionLength: 1024'({64'h40000000, 64'h10000, 64'h1000}),
      // PMA regions with cache rules number
      NrCachedRegionRules: unsigned'(1),
      // PMA cache region base address
      CachedRegionAddrBase: 1024'({64'h8000_0000}),
      // PMA cache region rules
      CachedRegionLength: 1024'({64'h40000000}),
      // PMA regions with bufferable rules number
      NrBufferableRegionRules: unsigned'(0),
      // PMA bufferable region base address
      BufferableRegionAddrBase: 1024'({64'b0}),
      // PMA bufferable region length
      BufferableRegionLength: 1024'({64'b0}),
      // ----------------------------------------------------------------------
      // Memory subsystem and caches
      // ----------------------------------------------------------------------
      // Memory subsystem between the pipeline and the system bus
      // Knob CACHE
      MemSubsystem: Cache ? config_pkg::MEM_HPDCACHE_AXI : config_pkg::MEM_OBI,
      // Write policy of the data cache
      CacheWritePolicy: config_pkg::CACHE_WT,
      // Instruction cache size (in bytes)
      // Knob CACHE
      IcacheByteSize: unsigned'(Cache ? 16384 : 2048),
      // Instruction cache associativity (number of ways)
      // Knob CACHE
      IcacheSetAssoc: unsigned'(Cache ? 4 : 2),
      // Instruction cache line width
      IcacheLineWidth: unsigned'(128),
      // Data cache size (in bytes)
      // Knob CACHE
      DcacheByteSize: unsigned'(Cache ? 8192 : 2048),
      // Data cache associativity (number of ways)
      // Knob CACHE
      DcacheSetAssoc: unsigned'(Cache ? 4 : 2),
      // Data cache line width
      DcacheLineWidth: unsigned'(128),
      // Data cache ID
      // Knob CACHE
      DcacheIdWidth: int'(Cache ? 3 : 1),
      // three configurations for cache coherency after flush: DcacheFlushOnFence causes
      // dcache flush for every fence instruction DcacheFlushOnFenceI causes dcache flush
      // for every fence.I instruction DcacheInvalidateOnFlush causes dcache to also be
      // invalidated when flushed
      DcacheFlushOnFence: bit'(0),
      DcacheFlushOnFenceI: bit'(0),
      DcacheInvalidateOnFlush: bit'(0),
      // Is Error Detection and Correction enabled in the L1D ?
      DcacheEccEnable: bit'(0),
      // Is Error Detection and Correction scrubber integrated in the L1D ?
      DcacheEccScrubberEnable: bit'(0),
      // Write-through data cache write buffer depth
      WtDcacheWbufDepth: int'(8),
      // ----------------------------------------------------------------------
      // Bus
      // ----------------------------------------------------------------------
      // AXI address width
      AxiAddrWidth: unsigned'(CVA6ConfigAxiAddrWidth),
      // AXI data width
      AxiDataWidth: unsigned'(CVA6ConfigAxiDataWidth),
      // AXI ID width
      AxiIdWidth: unsigned'(CVA6ConfigAxiIdWidth),
      // AXI User width
      // Knob XLEN
      AxiUserWidth: unsigned'(CVA6ConfigDataUserWidth),
      // AXI burst in write
      AxiBurstWriteEn: bit'(0),
      // User field on data bus enable
      DataUserEn: bit'(1),
      // User field on fetch bus enable
      FetchUserEn: bit'(1),
      // Width of fetch user field
      // Knob XLEN
      FetchUserWidth: unsigned'(Xlen),
      // ----------------------------------------------------------------------
      // MMU
      // ----------------------------------------------------------------------
      // MMU instruction TLB entries
      InstrTlbEntries: int'(2),
      // MMU data TLB entries
      DataTlbEntries: int'(2),
      // MMU option to use shared TLB
      UseSharedTlb: bit'(1),
      // MMU depth of shared TLB
      SharedTlbDepth: int'(64),
      // Option to enable Svnapot extension
      SvnapotEn: bit'(0),
      // ----------------------------------------------------------------------
      // Lockstep (DCLS)
      // ----------------------------------------------------------------------
      // DCLS parameters
      DclsEn: bit'(0),
      // Number of cycles o
      DclsDelay: unsigned'(1),
      DclsCommonRegfile: bit'(0),
      DclsCommonBHT: bit'(0)
  };

endpackage
