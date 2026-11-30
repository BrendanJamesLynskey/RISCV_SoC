#!/bin/bash
# From the repo root: bash tb/audit/run_audit.sh   (uses the sibling MMU repo for mmu_pkg)
cd "$(dirname "$0")/../.."
iverilog -g2012 -o /tmp/soc_glue_audit.vvp rtl/soc_pkg.sv ../MMU/rtl/mmu_pkg.sv rtl/axi_sram.sv rtl/axi_periph_bridge.sv rtl/cpu_axi_adapter.sv tb/common/axi_protocol_checker.sv tb/audit/axi_chan_mon.sv tb/audit/tb_audit_axi_glue.sv && vvp /tmp/soc_glue_audit.vvp
