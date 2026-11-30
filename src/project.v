/*
 * Copyright (c) 2026 osrodas007
 * SPDX-License-Identifier: Apache-2.0
 *
 * Top Module: tt_um_osrodas007_3shield_dycde_v1
 * Description: 3-Mode Multi-Shield IC for Tiny Tapeout
 *   - 00: Idle / No shield selected
 *   - 01: Mode 1 - Common-Cathode 7-Segment Display Decoder (0-F)
 *   - 10: Mode 2 - Common-Cathode 16-Segment Display Decoder (0-F)
 *   - 11: Mode 3 - 2-Bit Full Adder (with optional Carry-In on ui_in[6])
 */

`default_nettype none

module tt_um_osrodas007_3shield_dycde_v1 (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // will go high when the design is enabled
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

    // =========================================================================
    // Mode Selection Decode (ui_in[1:0])
    // =========================================================================
    localparam [1:0] MODE_NONE   = 2'b00;
    localparam [1:0] MODE_7SEG   = 2'b01;
    localparam [1:0] MODE_16SEG  = 2'b10;
    localparam [1:0] MODE_ADDER  = 2'b11;

    wire [1:0] mode_sel = ui_in[1:0];

    // 3rd to 6th inputs of ui_in -> ui_in[5:2]
    wire [3:0] hex_num  = ui_in[5:2];

    // =========================================================================
    // MODE 1: Common-Cathode 7-Segment Display Decoder
    //   - Input:  hex_num = ui_in[5:2] (3rd to 6th input)
    //   - Output: uo_out[6:0] = {a, b, c, d, e, f, g}, uo_out[7] = 0
    // =========================================================================
    reg [6:0] seg7_cc;

    always @(*) begin
        case (hex_num)
            4'h0: seg7_cc = 7'b1111110; // 0
            4'h1: seg7_cc = 7'b0110000; // 1
            4'h2: seg7_cc = 7'b1101101; // 2
            4'h3: seg7_cc = 7'b1111001; // 3
            4'h4: seg7_cc = 7'b0110011; // 4
            4'h5: seg7_cc = 7'b1011011; // 5
            4'h6: seg7_cc = 7'b1011111; // 6
            4'h7: seg7_cc = 7'b1110000; // 7
            4'h8: seg7_cc = 7'b1111111; // 8
            4'h9: seg7_cc = 7'b1111011; // 9
            4'hA: seg7_cc = 7'b1110111; // A
            4'hB: seg7_cc = 7'b0011111; // b
            4'hC: seg7_cc = 7'b1001110; // C
            4'hD: seg7_cc = 7'b0111101; // d
            4'hE: seg7_cc = 7'b1001111; // E
            4'hF: seg7_cc = 7'b1000111; // F
            default: seg7_cc = 7'b0000000;
        endcase
    end

    wire [7:0] mode1_uo_out  = {1'b0, seg7_cc};
    wire [7:0] mode1_uio_out = 8'b0000_0000;
    wire [7:0] mode1_uio_oe  = 8'b0000_0000;

    // =========================================================================
    // MODE 2: Common-Cathode 16-Segment Display Decoder (0-F)
    //   - Input:   hex_num = ui_in[5:2] (3rd to 6th input)
    //   - Outputs:
    //       uo_out[7:0]  = {f, e, d2, d1, c, b, a2, a1} (Outer 8 segments)
    //       uio_out[7:0] = {m, l, k, j, i, h, g2, g1}   (Inner 8 segments)
    //       uio_oe[7:0]  = 8'hFF (All 8 bidirectional pins enabled as outputs)
    // =========================================================================
    reg [15:0] seg16_cc; // {m,l,k,j,i,h,g2,g1, f,e,d2,d1,c,b,a2,a1}

    always @(*) begin
        case (hex_num)
            //                         m_l_k_j_i_h_g2_g1  f_e_d2_d1_c_b_a2_a1
            4'h0: seg16_cc = 16'b0_0_1_0_0_1_0__0__1_1_1__1__1_1_1__1; // 0 (outer loop + slash)
            4'h1: seg16_cc = 16'b0_0_1_0_0_0_0__0__0_0_0__0__1_1_0__0; // 1 (b, c, k)
            4'h2: seg16_cc = 16'b0_0_0_0_0_0_1__1__0_1_1__1__0_1_1__1; // 2 (a1,a2,b,g1,g2,e,d1,d2)
            4'h3: seg16_cc = 16'b0_0_0_0_0_0_1__0__0_0_1__1__1_1_1__1; // 3 (a1,a2,b,c,d1,d2,g2)
            4'h4: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_0_0__0__1_1_0__0; // 4 (f,g1,g2,b,c)
            4'h5: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_0_1__1__1_0_1__1; // 5 (a1,a2,f,g1,g2,c,d1,d2)
            4'h6: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_1_1__1__1_0_1__1; // 6 (a1,a2,f,e,d1,d2,c,g1,g2)
            4'h7: seg16_cc = 16'b0_0_0_0_0_0_0__0__0_0_0__0__1_1_1__1; // 7 (a1,a2,b,c)
            4'h8: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_1_1__1__1_1_1__1; // 8 (all outer + g1,g2)
            4'h9: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_0_1__1__1_1_1__1; // 9 (a1,a2,b,c,d1,d2,f,g1,g2)
            4'hA: seg16_cc = 16'b0_0_0_0_0_0_1__1__1_1_0__0__1_1_1__1; // A (a1,a2,b,c,e,f,g1,g2)
            4'hB: seg16_cc = 16'b0_1_0_1_0_0_1__0__0_0_1__1__1_1_1__1; // B (a1,a2,b,c,d1,d2,j,l,g2)
            4'hC: seg16_cc = 16'b0_0_0_0_0_0_0__0__1_1_1__1__0_0_1__1; // C (a1,a2,f,e,d1,d2)
            4'hD: seg16_cc = 16'b0_1_0_1_0_0_0__0__0_0_1__1__1_1_1__1; // D (a1,a2,b,c,d1,d2,j,l)
            4'hE: seg16_cc = 16'b0_0_0_0_0_0_0__1__1_1_1__1__0_0_1__1; // E (a1,a2,f,e,d1,d2,g1)
            4'hF: seg16_cc = 16'b0_0_0_0_0_0_0__1__1_1_0__0__0_0_1__1; // F (a1,a2,f,e,g1)
            default: seg16_cc = 16'h0000;
        endcase
    end

    wire [7:0] mode2_uo_out  = seg16_cc[7:0];   // First 8 segments
    wire [7:0] mode2_uio_out = seg16_cc[15:8];  // Remaining 8 segments
    wire [7:0] mode2_uio_oe  = 8'b1111_1111;    // Enable uio[7:0] as outputs

    // =========================================================================
    // MODE 3: 2-Bit Full Adder
    //   - First 2-bit operand (A):  ui_in[3:2] (3rd and 4th inputs)
    //   - Second 2-bit operand (B): ui_in[5:4] (5th and 6th inputs)
    //   - Carry-In (Cin):           ui_in[6]   (7th input, 0 when unused)
    //   - Output (uo_out):
    //       uo_out[1:0] = 2-bit Sum (S[1:0])
    //       uo_out[2]   = Carry-Out (Cout)
    //       uo_out[7:3] = 5'b00000
    // =========================================================================
    wire [1:0] adder_a   = ui_in[3:2];
    wire [1:0] adder_b   = ui_in[5:4];
    wire       adder_cin = ui_in[6];

    // Bit 0 Full Adder
    wire sum0  = adder_a[0] ^ adder_b[0] ^ adder_cin;
    wire c1    = (adder_a[0] & adder_b[0]) | (adder_cin & (adder_a[0] ^ adder_b[0]));

    // Bit 1 Full Adder
    wire sum1  = adder_a[1] ^ adder_b[1] ^ c1;
    wire cout  = (adder_a[1] & adder_b[1]) | (c1 & (adder_a[1] ^ adder_b[1]));

    wire [7:0] mode3_uo_out  = {5'b00000, cout, sum1, sum0};
    wire [7:0] mode3_uio_out = 8'b0000_0000;
    wire [7:0] mode3_uio_oe  = 8'b0000_0000;

    // =========================================================================
    // Top-Level Output Multiplexer (Gated by ena)
    // =========================================================================
    reg [7:0] uo_out_mux;
    reg [7:0] uio_out_mux;
    reg [7:0] uio_oe_mux;

    always @(*) begin
        if (!ena) begin
            uo_out_mux  = 8'b0000_0000;
            uio_out_mux = 8'b0000_0000;
            uio_oe_mux  = 8'b0000_0000;
        end else begin
            case (mode_sel)
                MODE_NONE: begin
                    uo_out_mux  = 8'b0000_0000;
                    uio_out_mux = 8'b0000_0000;
                    uio_oe_mux  = 8'b0000_0000;
                end
                MODE_7SEG: begin
                    uo_out_mux  = mode1_uo_out;
                    uio_out_mux = mode1_uio_out;
                    uio_oe_mux  = mode1_uio_oe;
                end
                MODE_16SEG: begin
                    uo_out_mux  = mode2_uo_out;
                    uio_out_mux = mode2_uio_out;
                    uio_oe_mux  = mode2_uio_oe;
                end
                MODE_ADDER: begin
                    uo_out_mux  = mode3_uo_out;
                    uio_out_mux = mode3_uio_out;
                    uio_oe_mux  = mode3_uio_oe;
                end
                default: begin
                    uo_out_mux  = 8'b0000_0000;
                    uio_out_mux = 8'b0000_0000;
                    uio_oe_mux  = 8'b0000_0000;
                end
            endcase
        end
    end

    assign uo_out  = uo_out_mux;
    assign uio_out = uio_out_mux;
    assign uio_oe  = uio_oe_mux;

    // Tie off unused inputs cleanly for OpenLane/LibreLane lint compliance
    wire _unused = &{1'b0, ui_in[7], uio_in, clk, rst_n, 1'b0};

endmodule