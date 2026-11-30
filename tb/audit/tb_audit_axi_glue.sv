// tb_audit_axi_glue.sv -- class 4 checks on the SoC glue: axi_sram, axi_periph_bridge, cpu_axi_adapter.
`timescale 1ns/1ps
module tb_audit_axi_glue;
    import soc_pkg::*;
    logic clk = 0, srst = 1; always #5 clk = ~clk;
    int fails = 0;
    task automatic result(input string n, input bit ok, input string d);
        $display("%s %s %s", ok ? "[PASS]" : "[FAIL]", n, d); if (!ok) fails++;
    endtask

    // ------------------------------------------------------------ axi_sram
    logic awvalid=0, awready, wvalid=0, wready, wlast=0, bvalid, bready=0, arvalid=0, arready, rvalid, rready=0, rlast;
    logic [31:0] awaddr=0, araddr=0, wdata=0, rdata; logic [3:0] wstrb=4'hF;
    logic [ID_W-1:0] awid=0, arid=0, bid, rid; logic [7:0] awlen=0, arlen=0; logic [2:0] awsize=3'd2, arsize=3'd2; logic [1:0] awburst=1, arburst=1, bresp, rresp;
    axi_sram #(.DEPTH(256), .ID_W(ID_W)) u_sram (.clk, .srst, .awvalid, .awready, .awaddr, .awid, .awlen, .awsize, .awburst,
        .wvalid, .wready, .wdata, .wstrb, .wlast, .bvalid, .bready, .bid, .bresp, .arvalid, .arready, .araddr, .arid, .arlen, .arsize, .arburst,
        .rvalid, .rready, .rdata, .rid, .rresp, .rlast);
    axi_chan_mon #(.W(32+ID_W+2+1), .NAME("axi_sram R")) mon_sr (.clk, .rst(srst), .valid(rvalid), .ready(rready), .payload({rdata, rid, rresp, rlast}));
    axi_chan_mon #(.W(ID_W+2), .NAME("axi_sram B")) mon_sb (.clk, .rst(srst), .valid(bvalid), .ready(bready), .payload({bid, bresp}));
    int sram_wbeats = 0;
    always @(posedge clk) if (wvalid && wready) sram_wbeats++;

    // ------------------------------------------------------------ axi_periph_bridge
    logic p_awvalid=0, p_awready, p_wvalid=0, p_wready, p_wlast=0, p_bvalid, p_bready=0, p_arvalid=0, p_arready, p_rvalid, p_rready=0, p_rlast;
    logic [31:0] p_awaddr=0, p_araddr=0, p_wdata=0, p_rdata; logic [3:0] p_wstrb=4'hF; logic [ID_W-1:0] p_bid, p_rid; logic [1:0] p_bresp, p_rresp;
    logic p_wr_en, p_rd_en; logic [31:0] p_addr, p_pwdata, p_prdata = 32'hF00D_0001; logic [3:0] p_pwstrb;
    logic [7:0] p_awlen=0, p_arlen=0;
    axi_periph_bridge #(.ID_W(ID_W)) u_pb (.clk, .srst, .awvalid(p_awvalid), .awready(p_awready), .awaddr(p_awaddr), .awid('0), .awlen(p_awlen), .awsize(3'd2), .awburst(2'd1),
        .wvalid(p_wvalid), .wready(p_wready), .wdata(p_wdata), .wstrb(p_wstrb), .wlast(p_wlast), .bvalid(p_bvalid), .bready(p_bready), .bid(p_bid), .bresp(p_bresp),
        .arvalid(p_arvalid), .arready(p_arready), .araddr(p_araddr), .arid('0), .arlen(p_arlen), .arsize(3'd2), .arburst(2'd1),
        .rvalid(p_rvalid), .rready(p_rready), .rdata(p_rdata), .rid(p_rid), .rresp(p_rresp), .rlast(p_rlast),
        .periph_wr_en(p_wr_en), .periph_rd_en(p_rd_en), .periph_addr(p_addr), .periph_wdata(p_pwdata), .periph_wstrb(p_pwstrb), .periph_rdata(p_prdata));
    int pb_rbeats = 0, pb_wbeats = 0;
    always @(posedge clk) begin if (p_rvalid && p_rready) pb_rbeats++; if (p_wvalid && p_wready) pb_wbeats++; end
    axi_chan_mon #(.W(32+ID_W+2+1), .NAME("periph_bridge R")) mon_pr (.clk, .rst(srst), .valid(p_rvalid), .ready(p_rready), .payload({p_rdata, p_rid, p_rresp, p_rlast}));

    // ------------------------------------------------------------ cpu_axi_adapter (translation fault)
    logic a_arvalid=0, a_arready, a_rvalid, a_rlast, a_awready, a_wready, a_bvalid, tr_req, tr_resp=0, tr_fault=0; logic [31:0] a_rdata; logic [ID_W-1:0] a_rid; logic [1:0] a_rresp, a_bresp;
    logic [ID_W-1:0] a_bid; logic [31:0] tr_vaddr; logic [1:0] tr_type; logic tr_priv;
    logic x_arvalid, x_awvalid; logic [31:0] x_araddr, x_awaddr;
    cpu_axi_adapter #(.IS_IPORT(1'b0)) u_ad (.clk, .srst,
        .cpu_awvalid(1'b0), .cpu_awready(a_awready), .cpu_awaddr('0), .cpu_awid('0), .cpu_awlen('0), .cpu_awsize('0), .cpu_awburst('0),
        .cpu_wvalid(1'b0), .cpu_wready(a_wready), .cpu_wdata('0), .cpu_wstrb('0), .cpu_wlast(1'b0),
        .cpu_bvalid(a_bvalid), .cpu_bready(1'b1), .cpu_bid(a_bid), .cpu_bresp(a_bresp),
        .cpu_arvalid(a_arvalid), .cpu_arready(a_arready), .cpu_araddr(32'h1000), .cpu_arid('0), .cpu_arlen('0), .cpu_arsize(3'd2), .cpu_arburst(2'd1),
        .cpu_rvalid(a_rvalid), .cpu_rready(1'b1), .cpu_rdata(a_rdata), .cpu_rid(a_rid), .cpu_rresp(a_rresp), .cpu_rlast(a_rlast),
        .trans_req_valid(tr_req), .trans_vaddr(tr_vaddr), .trans_access_type(tr_type), .trans_priv_mode(tr_priv),
        .trans_resp_valid(tr_resp), .trans_paddr(32'h0), .trans_fault(tr_fault), .trans_fault_type(2'd1),
        .ptw_arvalid(1'b0), .ptw_arready(), .ptw_araddr('0), .ptw_arid('0), .ptw_arlen('0), .ptw_arsize('0), .ptw_arburst('0),
        .ptw_rvalid(), .ptw_rready(1'b0), .ptw_rdata(), .ptw_rid(), .ptw_rresp(), .ptw_rlast(),
        .xbar_awvalid(x_awvalid), .xbar_awready(1'b1), .xbar_awaddr(x_awaddr), .xbar_awid(), .xbar_awlen(), .xbar_awsize(), .xbar_awburst(),
        .xbar_wvalid(), .xbar_wready(1'b1), .xbar_wdata(), .xbar_wstrb(), .xbar_wlast(),
        .xbar_bvalid(1'b0), .xbar_bready(), .xbar_bid('0), .xbar_bresp('0),
        .xbar_arvalid(x_arvalid), .xbar_arready(1'b1), .xbar_araddr(x_araddr), .xbar_arid(), .xbar_arlen(), .xbar_arsize(), .xbar_arburst(),
        .xbar_rvalid(1'b0), .xbar_rready(), .xbar_rdata('0), .xbar_rid('0), .xbar_rresp('0), .xbar_rlast(1'b0));

    task automatic tick(input int n = 1); repeat (n) @(posedge clk); #1; endtask

    initial begin
        tick(3); srst = 0; tick();
        // ---- axi_sram: AWLEN=3 (4 beats) with WLAST on beat 2
        awaddr = 32'h40; awlen = 3; awvalid = 1; tick(); awvalid = 0;
        wdata = 32'h11; wvalid = 1; wlast = 0; tick(); wdata = 32'h22; wlast = 1; tick(); wvalid = 0; wlast = 0; tick(2);
        result("sram_wlast_checked_against_awlen", !(bvalid && sram_wbeats == 2),
               $sformatf("AWLEN=3 but WLAST on beat 2: B response issued after %0d W beats (4 expected)", sram_wbeats));
        bready = 1; tick(2); bready = 0;
        // ---- axi_sram: R and B hold while READY low (B held above for 2+ cycles with bready=0)
        arvalid = 0; araddr = 32'h40; arlen = 1; arvalid = 1; tick(); arvalid = 0; rready = 0; tick(5);
        rready = 1; tick(4); rready = 0;
        result("sram_rvalid_bvalid_stable", mon_sr.drops == 0 && mon_sr.changes == 0 && mon_sb.drops == 0 && mon_sb.changes == 0,
               $sformatf("R drops=%0d changes=%0d, B drops=%0d changes=%0d", mon_sr.drops, mon_sr.changes, mon_sb.drops, mon_sb.changes));
        // ---- axi_periph_bridge: ARLEN=3 / AWLEN=3
        p_araddr = 32'h2000_0000; p_arlen = 3; p_arvalid = 1; p_rready = 1; tick(); p_arvalid = 0; tick(10);
        result("periph_bridge_burst_read_arlen3", pb_rbeats == 4, $sformatf("ARLEN=3: %0d R beat(s) returned (4 expected)", pb_rbeats));
        p_awaddr = 32'h2000_0000; p_awlen = 3; p_awvalid = 1; tick(); p_awvalid = 0; p_bready = 1;
        for (int k = 0; k < 4; k++) begin p_wdata = k; p_wlast = (k == 3); p_wvalid = 1; tick(3); end
        p_wvalid = 0; tick(4);
        result("periph_bridge_burst_write_awlen3", pb_wbeats == 4, $sformatf("AWLEN=3: %0d W beat(s) accepted (4 expected)", pb_wbeats));
        // ---- cpu_axi_adapter: translation fault must still end with an R response (SLVERR/DECERR)
        a_arvalid = 1; tick(); a_arvalid = 0; tick(3);
        tr_resp = 1; tr_fault = 1; tick(); tr_resp = 0; tr_fault = 0;
        begin int seen = 0; repeat (60) begin tick(); if (a_rvalid) seen++; end
        result("adapter_fault_returns_r_response", seen > 0 && x_arvalid == 0, $sformatf("after a translation fault, cpu_rvalid cycles = %0d (0 means the CPU is never answered)", seen)); end
        $display("fails=%0d", fails); $finish;
    end
endmodule
