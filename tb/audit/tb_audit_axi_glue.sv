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
    logic a_awvalid=0, a_wvalid=0, a_wlast=0; logic [7:0] a_arlen=0;
    logic a_arvalid=0, a_arready, a_rvalid, a_rlast, a_awready, a_wready, a_bvalid, tr_req, tr_resp=0, tr_fault=0; logic [31:0] a_rdata; logic [ID_W-1:0] a_rid; logic [1:0] a_rresp, a_bresp;
    logic [ID_W-1:0] a_bid; logic [31:0] tr_vaddr; logic [1:0] tr_type; logic tr_priv;
    logic x_arvalid, x_awvalid; logic [31:0] x_araddr, x_awaddr;
    cpu_axi_adapter #(.IS_IPORT(1'b0)) u_ad (.clk, .srst,
        .cpu_awvalid(a_awvalid), .cpu_awready(a_awready), .cpu_awaddr('0), .cpu_awid('0), .cpu_awlen('0), .cpu_awsize('0), .cpu_awburst('0),
        .cpu_wvalid(a_wvalid), .cpu_wready(a_wready), .cpu_wdata('0), .cpu_wstrb('0), .cpu_wlast(a_wlast),
        .cpu_bvalid(a_bvalid), .cpu_bready(1'b1), .cpu_bid(a_bid), .cpu_bresp(a_bresp),
        .cpu_arvalid(a_arvalid), .cpu_arready(a_arready), .cpu_araddr(32'h1000), .cpu_arid('0), .cpu_arlen(a_arlen), .cpu_arsize(3'd2), .cpu_arburst(2'd1),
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

    int a_rseen = 0; logic [1:0] a_rlast_resp = 0; logic a_rlast_seen = 0, x_arvalid_seen = 0;
    always @(posedge clk) begin
        if (a_rvalid) begin a_rseen++; a_rlast_resp = a_rresp; a_rlast_seen = a_rlast; end
        if (x_arvalid && !tr_req) x_arvalid_seen = 1;
    end
    int a_bseen = 0, sram_bseen = 0, pb_regacc = 0, pb_rresp_bad = 0, pb_bseen = 0; logic [1:0] a_bresp_last = 0, sram_blast = 0, pb_bresp_last = 0; logic x_awvalid_seen = 0;
    always @(posedge clk) begin
        if (a_bvalid) begin a_bseen++; a_bresp_last = a_bresp; end
        if (x_awvalid && !tr_req) x_awvalid_seen = 1;
        if (bvalid && bready) begin sram_bseen++; sram_blast = bresp; end
        if (p_wr_en || p_rd_en) pb_regacc++;
        if (p_rvalid && p_rready && p_rresp == 2'b10) pb_rresp_bad++;
        if (p_bvalid && p_bready) begin pb_bseen++; pb_bresp_last = p_bresp; end
    end
    axi_protocol_checker #(.AW_PW(ID_W+32+8+3+2), .W_PW(32+4+1), .B_PW(ID_W+2), .AR_PW(ID_W+32+8+3+2), .R_PW(ID_W+32+2+1), .NAME("axi_sram"), .IDX(0)) chk_sram (
        .clk, .rst(srst || !chk_en), .awvalid, .awready, .awpayload({awid, awaddr, awlen, awsize, awburst}), .awlen,
        .wvalid, .wready, .wpayload({wdata, wstrb, wlast}), .wlast, .bvalid, .bready, .bpayload({bid, bresp}),
        .arvalid, .arready, .arpayload({arid, araddr, arlen, arsize, arburst}), .arlen,
        .rvalid, .rready, .rpayload({rid, rdata, rresp, rlast}), .rlast);
    axi_protocol_checker #(.AW_PW(32+8), .W_PW(32+4+1), .B_PW(ID_W+2), .AR_PW(32+8), .R_PW(ID_W+32+2+1), .NAME("periph_bridge"), .IDX(0)) chk_pb (
        .clk, .rst(srst || !chk_en), .awvalid(p_awvalid), .awready(p_awready), .awpayload({p_awaddr, p_awlen}), .awlen(p_awlen),
        .wvalid(p_wvalid), .wready(p_wready), .wpayload({p_wdata, p_wstrb, p_wlast}), .wlast(p_wlast), .bvalid(p_bvalid), .bready(p_bready), .bpayload({p_bid, p_bresp}),
        .arvalid(p_arvalid), .arready(p_arready), .arpayload({p_araddr, p_arlen}), .arlen(p_arlen),
        .rvalid(p_rvalid), .rready(p_rready), .rpayload({p_rid, p_rdata, p_rresp, p_rlast}), .rlast(p_rlast));
    logic chk_en = 0;
    int sram_rbeats = 0;
    always @(posedge clk) if (rvalid && rready) sram_rbeats++;
    // well-behaved write master for axi_sram: VALID held until READY at the clock edge
    task automatic sram_write(input logic [31:0] addr, input logic [7:0] len, input int wlast_beat, input logic [31:0] d0);
        awaddr = addr; awlen = len; awvalid = 1;
        do @(posedge clk); while (!awready); #1 awvalid = 0;
        for (int k = 0; k <= len; k++) begin
            wdata = d0 + k; wlast = (k == wlast_beat); wvalid = 1;
            do @(posedge clk); while (!wready); #1;
        end
        wvalid = 0; wlast = 0;
    endtask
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
        repeat (60) tick();
        result("adapter_fault_returns_r_response", a_rseen > 0 && a_rlast_resp == 2'b11 && a_rlast_seen && x_arvalid == 0 && !x_arvalid_seen,
               $sformatf("after a translation fault, cpu_rvalid beats = %0d, rresp=%0d, rlast=%0b, no crossbar AR issued=%0b", a_rseen, a_rlast_resp, a_rlast_seen, !x_arvalid_seen));
        // ---- cpu_axi_adapter: faulting 4-beat read -> 4 DECERR beats, RLAST on the last
        a_rseen = 0; a_arlen = 3; a_arvalid = 1; tick(); a_arvalid = 0; tick(3);
        tr_resp = 1; tr_fault = 1; tick(); tr_resp = 0; tr_fault = 0; repeat (20) tick();
        result("adapter_fault_burst_read_4_decerr_beats", a_rseen == 4 && a_rlast_resp == 2'b11 && a_rlast_seen, $sformatf("beats=%0d rresp=%0d rlast=%0b", a_rseen, a_rlast_resp, a_rlast_seen));
        // ---- cpu_axi_adapter: faulting write -> W swallowed, B = DECERR, nothing sent to the crossbar
        a_arlen = 0; a_awvalid = 1; tick(); a_awvalid = 0; tick(3);
        tr_resp = 1; tr_fault = 1; tick(); tr_resp = 0; tr_fault = 0;
        a_wvalid = 1; a_wlast = 1; tick(2); a_wvalid = 0; a_wlast = 0; tick(4);
        result("adapter_fault_write_decerr_b", a_bseen == 1 && a_bresp_last == 2'b11 && !x_awvalid_seen, $sformatf("B beats=%0d bresp=%0d crossbar AW seen=%0b", a_bseen, a_bresp_last, x_awvalid_seen));
        // ---- well-behaved masters from here on: reset, then the protocol checkers are armed ----
        srst = 1; tick(3); srst = 0; tick(2); chk_en = 1;
        // axi_sram: correct 4-beat burst -> OKAY, data in memory
        bready = 1; rready = 1; sram_bseen = 0;
        sram_write(32'h80, 3, 3, 32'h100);
        tick(3);
        result("sram_burst_write_okay", sram_bseen == 1 && sram_blast == 2'b00 && u_sram.mem[32'h80 >> 2] == 32'h100 && u_sram.mem[(32'h80 >> 2) + 3] == 32'h103, $sformatf("B=%0d bresp=%0d", sram_bseen, sram_blast));
        // axi_sram: WLAST early (a deliberate master violation) -> ends on AWLEN, SLVERR; checker is expected to see it, so it is off here
        chk_en = 0; sram_bseen = 0;
        sram_write(32'hC0, 3, 1, 32'h200);
        tick(3);
        result("sram_wlast_mismatch_slverr_after_awlen_beats", sram_bseen == 1 && sram_blast == 2'b10, $sformatf("B=%0d bresp=%0d (WLAST early, 4 beats sent)", sram_bseen, sram_blast));
        srst = 1; tick(3); srst = 0; tick(2); chk_en = 1;
        // axi_sram: read burst back (4 beats, RLAST on 4th) with the checker armed
        sram_rbeats = 0; araddr = 32'h80; arlen = 3; arvalid = 1;
        do @(posedge clk); while (!arready); #1 arvalid = 0; tick(10);
        result("sram_burst_read_4_beats", sram_rbeats == 4, $sformatf("R beats=%0d", sram_rbeats));
        // axi_periph_bridge: bursts answered with SLVERR, no register access, protocol-clean
        pb_regacc = 0; pb_rresp_bad = 0; pb_bresp_last = 0; pb_bseen = 0;
        p_araddr = 32'h2000_0010; p_arlen = 3; p_arvalid = 1; p_rready = 1;
        do @(posedge clk); while (!p_arready); #1 p_arvalid = 0; tick(10);
        p_awaddr = 32'h2000_0010; p_awlen = 3; p_awvalid = 1; p_bready = 1;
        do @(posedge clk); while (!p_awready); #1 p_awvalid = 0;
        for (int k = 0; k < 4; k++) begin
            p_wdata = k; p_wlast = (k == 3); p_wvalid = 1;
            do @(posedge clk); while (!p_wready); #1;
        end
        p_wvalid = 0; p_wlast = 0; tick(6);
        result("periph_bridge_burst_slverr_no_register_access", pb_rresp_bad == 4 && pb_bresp_last == 2'b10 && pb_bseen == 1 && pb_regacc == 0, $sformatf("R SLVERR beats=%0d B resp=%0d B=%0d register accesses=%0d", pb_rresp_bad, pb_bresp_last, pb_bseen, pb_regacc));
        result("glue_protocol_checker_clean", chk_sram.errors == 0 && chk_pb.errors == 0, $sformatf("axi_sram errors=%0d periph_bridge errors=%0d", chk_sram.errors, chk_pb.errors));
        chk_sram.report(); chk_pb.report();
        $display("fails=%0d", fails); $finish;
    end
endmodule
