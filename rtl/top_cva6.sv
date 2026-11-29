// -----------------------------------------------------------------------------
// Copyright 2025 Thales DIS France SAS
// Author: Simone Machetti
// SPDX-License-Identifier: Apache-2.0 WITH SHL-2.0
//
// Description: Top-level of the CVA6 core. It builds the configuration from
// top_cva6_pkg and the types that depend on it, and instantiates cva6_top. It
// replaces the cva6_example_obi and cva6_example_axi top-levels of the CVA6
// repository, from which the type declarations are taken.
//
// The memory port follows the CACHE knob. Without caches, noc_req_o and
// noc_resp_i carry the OBI buses of the pipeline (obi_noc_req_t,
// obi_noc_resp_t); with caches, one AXI bus (axi_noc_req_t, axi_noc_resp_t).
// Both are plain vectors, as wide as the type in use, because the type of a
// port cannot depend on a constant: cast them to the type on the other side.
//
// Parameters: none. The configuration comes from top_cva6_pkg, which is set by
// its knobs (the defines XLEN, DUAL_ISSUE, CACHE, FPU and CVXIF). Defining
// RVFI_ENABLE gives rvfi_probes_o its fields; otherwise it is two unused bits,
// which keeps more than a thousand ports out of an implementation run.
// -----------------------------------------------------------------------------

`include "rvfi_types.svh"
`include "cvxif_types.svh"
`include "obi_typedef.svh"
`include "axi_types.svh"

module top_cva6
  import ariane_pkg::*;
#(
    // CVA6 config
    localparam config_pkg::cva6_cfg_t CVA6Cfg = build_config_pkg::build_config(
        top_cva6_pkg::cva6_cfg
    ),

    // RVFI PROBES
    localparam type rvfi_probes_instr_t = `RVFI_PROBES_INSTR_T(CVA6Cfg),
    localparam type rvfi_probes_csr_t = `RVFI_PROBES_CSR_T(CVA6Cfg),
    localparam type rvfi_probes_t = struct packed {
`ifdef RVFI_ENABLE
      rvfi_probes_csr_t csr;
      rvfi_probes_instr_t instr;
`else
      logic csr;
      logic instr;
`endif
    },

    //OBI Fetch Types
    localparam type obi_fetch_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiFetchbusCfg),
    localparam type obi_fetch_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiFetchbusCfg, obi_fetch_a_optional_t),
    localparam type obi_fetch_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_fetch_a_chan_t),
    localparam type obi_fetch_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiFetchbusCfg),
    localparam type obi_fetch_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiFetchbusCfg, obi_fetch_r_optional_t),
    localparam type obi_fetch_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_fetch_r_chan_t),

    //OBI Store Types
    localparam type obi_store_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiStorebusCfg),
    localparam type obi_store_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiStorebusCfg, obi_store_a_optional_t),
    localparam type obi_store_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_store_a_chan_t),
    localparam type obi_store_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiStorebusCfg),
    localparam type obi_store_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiStorebusCfg, obi_store_r_optional_t),
    localparam type obi_store_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_store_r_chan_t),

    //OBI Amo Types
    localparam type obi_amo_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiAmobusCfg),
    localparam type obi_amo_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiAmobusCfg, obi_amo_a_optional_t),
    localparam type obi_amo_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_amo_a_chan_t),
    localparam type obi_amo_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiAmobusCfg),
    localparam type obi_amo_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiAmobusCfg, obi_amo_r_optional_t),
    localparam type obi_amo_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_amo_r_chan_t),

    //OBI Load Types
    localparam type obi_load_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiLoadbusCfg),
    localparam type obi_load_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiLoadbusCfg, obi_load_a_optional_t),
    localparam type obi_load_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_load_a_chan_t),
    localparam type obi_load_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiLoadbusCfg),
    localparam type obi_load_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiLoadbusCfg, obi_load_r_optional_t),
    localparam type obi_load_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_load_r_chan_t),

    //OBI Mmu Ptw Types
    localparam type obi_mmu_ptw_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiMmuPtwbusCfg),
    localparam type obi_mmu_ptw_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiMmuPtwbusCfg, obi_mmu_ptw_a_optional_t),
    localparam type obi_mmu_ptw_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_mmu_ptw_a_chan_t),
    localparam type obi_mmu_ptw_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiMmuPtwbusCfg),
    localparam type obi_mmu_ptw_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiMmuPtwbusCfg, obi_mmu_ptw_r_optional_t),
    localparam type obi_mmu_ptw_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_mmu_ptw_r_chan_t),

    //OBI Zcmt Types
    localparam type obi_zcmt_a_optional_t = `OBI_CFG_ALL_A_OPTIONAL_T(CVA6Cfg.ObiZcmtbusCfg),
    localparam type obi_zcmt_a_chan_t =
    `OBI_CFG_A_CHAN_T(CVA6Cfg.ObiZcmtbusCfg, obi_zcmt_a_optional_t),
    localparam type obi_zcmt_req_t = `OBI_CFG_INTEGRITY_REQ_T(obi_zcmt_a_chan_t),
    localparam type obi_zcmt_r_optional_t = `OBI_CFG_ALL_R_OPTIONAL_T(CVA6Cfg.ObiZcmtbusCfg),
    localparam type obi_zcmt_r_chan_t =
    `OBI_CFG_R_CHAN_T(CVA6Cfg.ObiZcmtbusCfg, obi_zcmt_r_optional_t),
    localparam type obi_zcmt_rsp_t = `OBI_CFG_INTEGRITY_RSP_T(obi_zcmt_r_chan_t),

    localparam type obi_noc_req_t = struct packed {
      obi_fetch_req_t   obi_fetch_req;
      obi_store_req_t   obi_store_req;
      obi_load_req_t    obi_load_req;
      obi_amo_req_t     obi_amo_req;
      obi_mmu_ptw_req_t obi_mmu_ptw_req;
      obi_zcmt_req_t    obi_zcmt_req;
    },
    localparam type obi_noc_resp_t = struct packed {
      obi_fetch_rsp_t   obi_fetch_rsp;
      obi_store_rsp_t   obi_store_rsp;
      obi_load_rsp_t    obi_load_rsp;
      obi_amo_rsp_t     obi_amo_rsp;
      obi_mmu_ptw_rsp_t obi_mmu_ptw_rsp;
      obi_zcmt_rsp_t    obi_zcmt_rsp;
    },

    // AXI Types
    localparam type axi_ar_chan_t = `AXI_AR_CHAN_T(CVA6Cfg),
    localparam type axi_aw_chan_t = `AXI_AW_CHAN_T(CVA6Cfg),
    localparam type axi_w_chan_t = `AXI_W_CHAN_T(CVA6Cfg),
    localparam type axi_b_chan_t = `AXI_B_CHAN_T(CVA6Cfg),
    localparam type axi_r_chan_t = `AXI_R_CHAN_T(CVA6Cfg),
    localparam type axi_noc_req_t = `AXI_REQ_T(CVA6Cfg),
    localparam type axi_noc_resp_t = `AXI_RSP_T(CVA6Cfg),

    // Memory port: the OBI buses without caches, the AXI bus with caches
    localparam bit Cache = (CVA6Cfg.MemSubsystem != config_pkg::MEM_OBI),
    localparam int unsigned NocReqWidth = Cache ? $bits(axi_noc_req_t) : $bits(obi_noc_req_t),
    localparam int unsigned NocRespWidth = Cache ? $bits(axi_noc_resp_t) : $bits(obi_noc_resp_t),

    // CVXIF Types
    localparam type readregflags_t = `READREGFLAGS_T(CVA6Cfg),
    localparam type writeregflags_t = `WRITEREGFLAGS_T(CVA6Cfg),
    localparam type id_t = `ID_T(CVA6Cfg),
    localparam type hartid_t = `HARTID_T(CVA6Cfg),
    localparam type x_compressed_req_t = `X_COMPRESSED_REQ_T(CVA6Cfg, hartid_t),
    localparam type x_compressed_resp_t = `X_COMPRESSED_RESP_T(CVA6Cfg),
    localparam type x_issue_req_t = `X_ISSUE_REQ_T(CVA6Cfg, hartid_t, id_t),
    localparam type x_issue_resp_t = `X_ISSUE_RESP_T(CVA6Cfg, writeregflags_t, readregflags_t),
    localparam type x_register_t = `X_REGISTER_T(CVA6Cfg, hartid_t, id_t, readregflags_t),
    localparam type x_commit_t = `X_COMMIT_T(CVA6Cfg, hartid_t, id_t),
    localparam type x_result_t = `X_RESULT_T(CVA6Cfg, hartid_t, id_t, writeregflags_t),
    localparam type cvxif_req_t =
    `CVXIF_REQ_T(CVA6Cfg, x_compressed_req_t, x_issue_req_t, x_register_t, x_commit_t),
    localparam type cvxif_resp_t =
    `CVXIF_RESP_T(CVA6Cfg, x_compressed_resp_t, x_issue_resp_t, x_result_t)
) (
    // Subsystem Clock - SUBSYSTEM
    input logic clk_i,
    // Asynchronous reset active low - SUBSYSTEM
    input logic rst_ni,
    // Reset boot address - SUBSYSTEM
    input logic [CVA6Cfg.VLEN-1:0] boot_addr_i,
    // Hard ID reflected as CSR - SUBSYSTEM
    input logic [CVA6Cfg.XLEN-1:0] hart_id_i,
    // Level sensitive (async) interrupts - SUBSYSTEM
    input logic [1:0] irq_i,
    // Inter-processor (async) interrupt - SUBSYSTEM
    input logic ipi_i,
    // Timer (async) interrupt - SUBSYSTEM
    input logic time_irq_i,
    // Debug (async) request - SUBSYSTEM
    input logic debug_req_i,
    // Probes to build RVFI, can be left open when not used - RVFI
    output rvfi_probes_t rvfi_probes_o,
    // CVXIF request - SUBSYSTEM
    output cvxif_req_t cvxif_req_o,
    // CVXIF response - SUBSYSTEM
    input cvxif_resp_t cvxif_resp_i,
    // Memory request: OBI buses or AXI bus, see the description - SUBSYSTEM
    output logic [NocReqWidth-1:0] noc_req_o,
    // Memory response: OBI buses or AXI bus, see the description - SUBSYSTEM
    input logic [NocRespWidth-1:0] noc_resp_i,
    // DCLS Alarms on core outputs & common modules inputs - DCLS
    output logic [3:0] dcls_alarm_o
);

  if (!(top_cva6_pkg::Xlen inside {32, 64})) begin : gen_bad_xlen
    $fatal(1, "XLEN must be 32 or 64");
  end

  if (!Cache) begin : gen_obi

    obi_noc_req_t  noc_req;
    obi_noc_resp_t noc_resp;

    assign noc_req_o = noc_req;
    assign noc_resp  = noc_resp_i;

    cva6_top #(
        .CVA6Cfg      (CVA6Cfg),
        .rvfi_probes_t(rvfi_probes_t),
        .noc_req_t    (obi_noc_req_t),
        .noc_resp_t   (obi_noc_resp_t)
    ) i_cva6_top (
        .clk_i        (clk_i),
        .rst_ni       (rst_ni),
        .boot_addr_i  (boot_addr_i),
        .hart_id_i    (hart_id_i),
        .irq_i        (irq_i),
        .ipi_i        (ipi_i),
        .time_irq_i   (time_irq_i),
        .debug_req_i  (debug_req_i),
        .rvfi_probes_o(rvfi_probes_o),
        .cvxif_req_o  (cvxif_req_o),
        .cvxif_resp_i (cvxif_resp_i),
        .noc_req_o    (noc_req),
        .noc_resp_i   (noc_resp),
        .dcls_alarm_o (dcls_alarm_o)
    );

  end else begin : gen_axi

    axi_noc_req_t  noc_req;
    axi_noc_resp_t noc_resp;

    assign noc_req_o = noc_req;
    assign noc_resp  = noc_resp_i;

    cva6_top #(
        .CVA6Cfg      (CVA6Cfg),
        .rvfi_probes_t(rvfi_probes_t),
        .noc_req_t    (axi_noc_req_t),
        .noc_resp_t   (axi_noc_resp_t)
    ) i_cva6_top (
        .clk_i        (clk_i),
        .rst_ni       (rst_ni),
        .boot_addr_i  (boot_addr_i),
        .hart_id_i    (hart_id_i),
        .irq_i        (irq_i),
        .ipi_i        (ipi_i),
        .time_irq_i   (time_irq_i),
        .debug_req_i  (debug_req_i),
        .rvfi_probes_o(rvfi_probes_o),
        .cvxif_req_o  (cvxif_req_o),
        .cvxif_resp_i (cvxif_resp_i),
        .noc_req_o    (noc_req),
        .noc_resp_i   (noc_resp),
        .dcls_alarm_o (dcls_alarm_o)
    );

  end

endmodule
