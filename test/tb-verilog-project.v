`timescale 1ns / 1ps

module tb_tt_um_osrodas007_3shield_dycde_v1;

    // DUT Signals
    reg  [7:0] ui_in;
    wire [7:0] uo_out;
    reg  [7:0] uio_in;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;
    reg        ena;
    reg        clk;
    reg        rst_n;

    integer idx;
    integer op_val, a_val, b_val;
    integer errors;

    reg [6:0]  exp_7seg;
    reg [15:0] exp_16seg;
    reg [7:0]  exp_alu;

    // Instantiate Device Under Test
    tt_um_osrodas007_3shield_dycde_v1 dut (
        .ui_in   (ui_in),
        .uo_out  (uo_out),
        .uio_in  (uio_in),
        .uio_out (uio_out),
        .uio_oe  (uio_oe),
        .ena     (ena),
        .clk     (clk),
        .rst_n   (rst_n)
    );

    // 20 ns clock (50 MHz)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    // Golden reference function for Mode 01 (7-segment common cathode)
    function [6:0] golden_7seg;
        input [3:0] val;
        begin
            case (val)
                4'h0: golden_7seg = 7'b1111110;
                4'h1: golden_7seg = 7'b0110000;
                4'h2: golden_7seg = 7'b1101101;
                4'h3: golden_7seg = 7'b1111001;
                4'h4: golden_7seg = 7'b0110011;
                4'h5: golden_7seg = 7'b1011011;
                4'h6: golden_7seg = 7'b1011111;
                4'h7: golden_7seg = 7'b1110000;
                4'h8: golden_7seg = 7'b1111111;
                4'h9: golden_7seg = 7'b1111011;
                4'hA: golden_7seg = 7'b1110111;
                4'hB: golden_7seg = 7'b0011111;
                4'hC: golden_7seg = 7'b1001110;
                4'hD: golden_7seg = 7'b0111101;
                4'hE: golden_7seg = 7'b1001111;
                4'hF: golden_7seg = 7'b1000111;
                default: golden_7seg = 7'b0000000;
            endcase
        end
    endfunction

    // Golden reference function for Mode 10 (16-segment common cathode)
    function [15:0] golden_16seg;
        input [3:0] val;
        begin
            case (val)
                4'h0: golden_16seg = 16'b0_0_1_0_0_1_0__0__1_1_1__1__1_1_1__1;
                4'h1: golden_16seg = 16'b0_0_1_0_0_0_0__0__0_0_0__0__1_1_0__0;
                4'h2: golden_16seg = 16'b0_0_0_0_0_0_1__1__0_1_1__1__0_1_1__1;
                4'h3: golden_16seg = 16'b0_0_0_0_0_0_1__0__0_0_1__1__1_1_1__1;
                4'h4: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_0_0__0__1_1_0__0;
                4'h5: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_0_1__1__1_0_1__1;
                4'h6: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_1_1__1__1_0_1__1;
                4'h7: golden_16seg = 16'b0_0_0_0_0_0_0__0__0_0_0__0__1_1_1__1;
                4'h8: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_1_1__1__1_1_1__1;
                4'h9: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_0_1__1__1_1_1__1;
                4'hA: golden_16seg = 16'b0_0_0_0_0_0_1__1__1_1_0__0__1_1_1__1;
                4'hB: golden_16seg = 16'b0_1_0_1_0_0_1__0__0_0_1__1__1_1_1__1;
                4'hC: golden_16seg = 16'b0_0_0_0_0_0_0__0__1_1_1__1__0_0_1__1;
                4'hD: golden_16seg = 16'b0_1_0_1_0_0_0__0__0_0_1__1__1_1_1__1;
                4'hE: golden_16seg = 16'b0_0_0_0_0_0_0__1__1_1_1__1__0_0_1__1;
                4'hF: golden_16seg = 16'b0_0_0_0_0_0_0__1__1_1_0__0__0_0_1__1;
                default: golden_16seg = 16'h0000;
            endcase
        end
    endfunction

    // Golden reference function for Mode 11 (2-Bit Basic Arithmetic Unit)
    function [7:0] golden_alu;
        input [1:0] op;
        input [1:0] a;
        input [1:0] b;
        reg [2:0] diff_tmp;
        reg [3:0] prod_tmp;
        reg [1:0] quot_tmp;
        reg [1:0] rem_tmp;
        begin
            case (op)
                2'b00: begin // SUM
                    golden_alu = {5'b00000, ({1'b0, a} + {1'b0, b})};
                end
                2'b01: begin // SUBTRACT (bit 2 = Borrow, [1:0] = Diff)
                    diff_tmp   = {1'b0, a} - {1'b0, b};
                    golden_alu = {5'b00000, diff_tmp};
                end
                2'b10: begin // MULTIPLY ([3:0] = Product)
                    prod_tmp   = {2'b00, a} * {2'b00, b};
                    golden_alu = {4'b0000, prod_tmp};
                end
                2'b11: begin // DIVIDE (bit 7 = div_err, [3:2] = rem, [1:0] = quot)
                    if (b == 2'b00) begin
                        golden_alu = 8'b1000_0000;
                    end else begin
                        quot_tmp   = a / b;
                        rem_tmp    = a % b;
                        golden_alu = {1'b0, 3'b000, rem_tmp, quot_tmp};
                    end
                end
                default: golden_alu = 8'h00;
            endcase
        end
    endfunction

    initial begin
        $dumpfile("tb_3shield_dycde_v1.vcd");
        $dumpvars(0, tb_tt_um_osrodas007_3shield_dycde_v1);

        errors = 0;
        ena    = 1'b1;
        rst_n  = 1'b0;
        ui_in  = 8'h00;
        uio_in = 8'h00;

        #20;
        rst_n = 1'b1;
        #10;

        // =====================================================================
        // TEST 0: Mode 00 (Idle / No Mode Selected)
        // =====================================================================
        $display("=== Testing Mode 00: No Mode Selected ===");
        for (idx = 0; idx < 16; idx = idx + 1) begin
            ui_in = {2'b00, idx[3:0], 2'b00};
            #10;
            if (uo_out !== 8'h00 || uio_out !== 8'h00 || uio_oe !== 8'h00) begin
                $display("[FAIL] Mode 00 | idx=%0h | uo=%b uio=%b oe=%b", idx, uo_out, uio_out, uio_oe);
                errors = errors + 1;
            end
        end

        // =====================================================================
        // TEST 1: Mode 01 (7-Segment Display Decoder, all 16 hex digits)
        // =====================================================================
        $display("=== Testing Mode 01: 7-Segment Display Decoder (0-F) ===");
        for (idx = 0; idx < 16; idx = idx + 1) begin
            ui_in    = {2'b00, idx[3:0], 2'b01};
            exp_7seg = golden_7seg(idx[3:0]);
            #10;
            if (uo_out !== {1'b0, exp_7seg} || uio_oe !== 8'h00) begin
                $display("[FAIL] Mode 01 | Hex=%0h | Expected uo=0_%b, Got uo=%b (uio_oe=%b)",
                         idx[3:0], exp_7seg, uo_out, uio_oe);
                errors = errors + 1;
            end else begin
                $display("[PASS] Mode 01 | Hex=%0h -> uo_out=%b", idx[3:0], uo_out);
            end
        end

        // =====================================================================
        // TEST 2: Mode 10 (16-Segment Display Decoder, all 16 hex digits)
        // =====================================================================
        $display("=== Testing Mode 10: 16-Segment Display Decoder (0-F) ===");
        for (idx = 0; idx < 16; idx = idx + 1) begin
            ui_in     = {2'b00, idx[3:0], 2'b10};
            exp_16seg = golden_16seg(idx[3:0]);
            #10;
            if ({uio_out, uo_out} !== exp_16seg || uio_oe !== 8'hFF) begin
                $display("[FAIL] Mode 10 | Hex=%0h | Expected=%b, Got=%b_%b (uio_oe=%b)",
                         idx[3:0], exp_16seg, uio_out, uo_out, uio_oe);
                errors = errors + 1;
            end else begin
                $display("[PASS] Mode 10 | Hex=%0h -> uio_out=%b, uo_out=%b (uio_oe=%h)",
                         idx[3:0], uio_out, uo_out, uio_oe);
            end
        end

        // =====================================================================
        // TEST 3: Mode 11 (2-Bit Basic Arithmetic Unit, all 64 combinations)
        // =====================================================================
        $display("=== Testing Mode 11: 2-Bit Basic Arithmetic Unit (All 64 Combinations) ===");
        for (op_val = 0; op_val < 4; op_val = op_val + 1) begin
            for (a_val = 0; a_val < 4; a_val = a_val + 1) begin
                for (b_val = 0; b_val < 4; b_val = b_val + 1) begin
                    // ui_in[7:6]=B, ui_in[5:4]=A, ui_in[3:2]=OP, ui_in[1:0]=2'b11
                    ui_in   = {b_val[1:0], a_val[1:0], op_val[1:0], 2'b11};
                    exp_alu = golden_alu(op_val[1:0], a_val[1:0], b_val[1:0]);
                    #10;
                    if (uo_out !== exp_alu || uio_oe !== 8'h00) begin
                        $display("[FAIL] Mode 11 | OP=%b A=%0d B=%0d | Expected=%b (%02h), Got=%b (%02h)",
                                 op_val[1:0], a_val, b_val, exp_alu, exp_alu, uo_out, uo_out);
                        errors = errors + 1;
                    end else begin
                        $display("[PASS] Mode 11 | OP=%b A=%0d B=%0d -> uo_out=%b (%02h)",
                                 op_val[1:0], a_val, b_val, uo_out, uo_out);
                    end
                end
            end
        end

        // =====================================================================
        // Summary
        // =====================================================================
        if (errors == 0)
            $display("\nALL 112 TEST VECTORS PASSED WITH 0 ERRORS!");
        else
            $display("\nTESTBENCH FINISHED WITH %0d ERROR(S).", errors);

        $finish;
    end

endmodule