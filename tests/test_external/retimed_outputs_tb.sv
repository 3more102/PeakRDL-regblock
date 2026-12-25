// SPDX-License-Identifier: LGPL-3.0-or-later
`timescale 1ns/1ps
module retimed_outputs_tb;
    logic clk = 0;
    always #5 clk = ~clk;
    logic rst = 1;
    logic s_cpuif_req = 0, s_cpuif_req_is_wr = 0;
    logic [6:0] s_cpuif_addr = '0;
    logic [31:0] s_cpuif_wr_data = '0, s_cpuif_wr_biten = '0;
    logic s_cpuif_req_stall_wr, s_cpuif_req_stall_rd;
    logic s_cpuif_rd_ack, s_cpuif_rd_err, s_cpuif_wr_ack, s_cpuif_wr_err;
    logic [31:0] s_cpuif_rd_data;
    top_pkg::top__in_t hwif_in;
    top_pkg::top__out_t hwif_out;

    top dut (.*);

    task automatic issue_req(
        input logic wr, input logic [6:0] addr,
        input logic [31:0] data, input logic [31:0] biten
    );
        @(negedge clk);
        if ((wr && s_cpuif_req_stall_wr) || (!wr && s_cpuif_req_stall_rd))
            $fatal(1, "Unexpected request stall");
        s_cpuif_req = 1;
        s_cpuif_req_is_wr = wr;
        s_cpuif_addr = addr;
        s_cpuif_wr_data = data;
        s_cpuif_wr_biten = biten;
        #1;
        if (hwif_out.ereg.req || hwif_out.emem.req)
            $fatal(1, "External request must be retimed, not combinational");
        @(posedge clk);
        #1;
    endtask

    initial begin
        hwif_in.ereg.rd_ack = 0;
        hwif_in.ereg.rd_data = '0;
        hwif_in.ereg.wr_ack = 0;
        hwif_in.emem.rd_ack = 0;
        hwif_in.emem.rd_data = '0;
        hwif_in.emem.wr_ack = 0;
        repeat (2) @(posedge clk);
        #1;
        if (hwif_out.ereg.req || hwif_out.emem.req || hwif_out.ireg.f.value != 0)
            $fatal(1, "Initial reset failed");
        @(negedge clk); rst = 0;

        issue_req(1, 0, 32'h55667788, 32'hffffffff);
        if (hwif_out.ireg.f.value != 32'h55667788 || hwif_out.ereg.req || hwif_out.emem.req)
            $fatal(1, "Internal write failed or leaked to external interface");
        @(negedge clk); s_cpuif_req = 0;

        issue_req(1, 4, 32'h12345678, 32'h00ffff00);
        if (!hwif_out.ereg.req || !hwif_out.ereg.req_is_wr || hwif_out.emem.req ||
            hwif_out.ereg.wr_data != 32'h12345678 ||
            hwif_out.ereg.wr_biten != 32'h00ffff00)
            $fatal(1, "Retimed external register output mismatch");
        @(negedge clk); s_cpuif_req = 0; hwif_in.ereg.wr_ack = 1;
        #1;
        if (!s_cpuif_wr_ack || s_cpuif_wr_err) $fatal(1, "External write response lost");
        @(posedge clk); #1;
        if (hwif_out.ereg.req) $fatal(1, "External register request did not clear");
        @(negedge clk); hwif_in.ereg.wr_ack = 0;

        issue_req(0, 7'h24, 0, 0);
        if (!hwif_out.emem.req || hwif_out.emem.req_is_wr || hwif_out.ereg.req ||
            hwif_out.emem.addr != 5'd4)
            $fatal(1, "Retimed external memory read output mismatch");
        @(negedge clk); s_cpuif_req = 0; hwif_in.emem.rd_data = 32'hcafebabe; hwif_in.emem.rd_ack = 1;
        #1;
        if (!s_cpuif_rd_ack || s_cpuif_rd_err || s_cpuif_rd_data != 32'hcafebabe)
            $fatal(1, "External read response lost");
        @(posedge clk); #1;
        if (hwif_out.emem.req) $fatal(1, "External memory request did not clear");
        @(negedge clk); hwif_in.emem.rd_ack = 0;

        issue_req(1, 7'h28, 32'hdeadbeef, 32'hffff0000);
        if (!hwif_out.emem.req || !hwif_out.emem.req_is_wr ||
            hwif_out.emem.addr != 5'd8 || hwif_out.emem.wr_data != 32'hdeadbeef ||
            hwif_out.emem.wr_biten != 32'hffff0000)
            $fatal(1, "Retimed external memory write output mismatch");
        @(negedge clk); rst = 1; s_cpuif_req = 0;
        @(posedge clk); #1;
        if (hwif_out.ereg.req || hwif_out.emem.req || hwif_out.emem.req_is_wr ||
            hwif_out.emem.addr != 0 || hwif_out.emem.wr_data != 0 ||
            hwif_out.emem.wr_biten != 0 || hwif_out.ireg.f.value != 0)
            $fatal(1, "Reset did not clear retimed outputs");
        $display("PASS retimed external register/memory writes, read, response, reset");
        $finish;
    end
    initial begin #1000; $fatal(1, "timeout"); end
endmodule
