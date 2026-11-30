# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


def golden_7seg(val: int) -> int:
    """Golden reference for Mode 01 (7-segment common cathode: {a,b,c,d,e,f,g})."""
    table = {
        0x0: 0b1111110,
        0x1: 0b0110000,
        0x2: 0b1101101,
        0x3: 0b1111001,
        0x4: 0b0110011,
        0x5: 0b1011011,
        0x6: 0b1011111,
        0x7: 0b1110000,
        0x8: 0b1111111,
        0x9: 0b1111011,
        0xA: 0b1110111,
        0xB: 0b0011111,
        0xC: 0b1001110,
        0xD: 0b0111101,
        0xE: 0b1001111,
        0xF: 0b1000111,
    }
    return table.get(val & 0xF, 0b0000000)


def golden_16seg(val: int) -> int:
    """Golden reference for Mode 10 (16-segment common cathode: {uio_out[7:0], uo_out[7:0]})."""
    table = {
        0x0: 0b00100100_11111111,
        0x1: 0b00100000_00001100,
        0x2: 0b00000011_01110111,
        0x3: 0b00000010_00111111,
        0x4: 0b00000011_10001100,
        0x5: 0b00000011_10111011,
        0x6: 0b00000011_11111011,
        0x7: 0b00000000_00001111,
        0x8: 0b00000011_11111111,
        0x9: 0b00000011_10111111,
        0xA: 0b00000011_11001111,
        0xB: 0b01010010_00111111,
        0xC: 0b00000000_11110011,
        0xD: 0b01010000_00111111,
        0xE: 0b00000001_11110011,
        0xF: 0b00000001_11000011,
    }
    return table.get(val & 0xF, 0x0000)


def golden_alu(op: int, a_val: int, b_val: int) -> int:
    """Golden reference for Mode 11 (2-Bit Basic Arithmetic Unit)."""
    a = a_val & 0x3
    b = b_val & 0x3
    op = op & 0x3

    if op == 0b00:  # SUM: [2:0] = A + B
        return (a + b) & 0x07
    elif op == 0b01:  # SUBTRACT: bit 2 = Borrow (A < B), [1:0] = (A - B) & 0x3
        return (a - b) & 0x07
    elif op == 0b10:  # MULTIPLY: [3:0] = 4-bit product (A * B)
        return (a * b) & 0x0F
    elif op == 0b11:  # DIVIDE: bit 7 = div_by_zero, [3:2] = rem, [1:0] = quot
        if b == 0:
            return 0x80
        quot = (a // b) & 0x03
        rem = (a % b) & 0x03
        return (rem << 2) | quot
    return 0x00


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # Set the clock period to 20 ns (50 MHz)
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 1)

    # =========================================================================
    # TEST 0: Mode 00 (Idle / No Mode Selected)
    # =========================================================================
    dut._log.info("=== Testing Mode 00: No Mode Selected ===")
    for idx in range(16):
        dut.ui_in.value = (idx << 2) | 0b00
        await ClockCycles(dut.clk, 1)

        assert int(dut.uo_out.value) == 0x00, (
            f"[FAIL] Mode 00 | idx={idx:#x} | Expected uo_out=0x00, got {int(dut.uo_out.value):#04x}"
        )
        assert int(dut.uio_out.value) == 0x00, (
            f"[FAIL] Mode 00 | idx={idx:#x} | Expected uio_out=0x00, got {int(dut.uio_out.value):#04x}"
        )
        assert int(dut.uio_oe.value) == 0x00, (
            f"[FAIL] Mode 00 | idx={idx:#x} | Expected uio_oe=0x00, got {int(dut.uio_oe.value):#04x}"
        )

    # =========================================================================
    # TEST 1: Mode 01 (7-Segment Display Decoder, all 16 hex digits)
    # =========================================================================
    dut._log.info("=== Testing Mode 01: 7-Segment Display Decoder (0-F) ===")
    for idx in range(16):
        dut.ui_in.value = (idx << 2) | 0b01
        exp_7seg = golden_7seg(idx)
        await ClockCycles(dut.clk, 1)

        uo_val = int(dut.uo_out.value)
        oe_val = int(dut.uio_oe.value)
        assert uo_val == exp_7seg and oe_val == 0x00, (
            f"[FAIL] Mode 01 | Hex={idx:#x} | Expected uo={exp_7seg:08b}, Got uo={uo_val:08b} (uio_oe={oe_val:08b})"
        )
        dut._log.info(f"[PASS] Mode 01 | Hex={idx:#x} -> uo_out={uo_val:08b}")

    # =========================================================================
    # TEST 2: Mode 10 (16-Segment Display Decoder, all 16 hex digits)
    # =========================================================================
    dut._log.info("=== Testing Mode 10: 16-Segment Display Decoder (0-F) ===")
    for idx in range(16):
        dut.ui_in.value = (idx << 2) | 0b10
        exp_16seg = golden_16seg(idx)
        await ClockCycles(dut.clk, 1)

        uo_val = int(dut.uo_out.value)
        uio_val = int(dut.uio_out.value)
        oe_val = int(dut.uio_oe.value)
        combined = (uio_val << 8) | uo_val

        assert combined == exp_16seg and oe_val == 0xFF, (
            f"[FAIL] Mode 10 | Hex={idx:#x} | Expected={exp_16seg:016b}, "
            f"Got={uio_val:08b}_{uo_val:08b} (uio_oe={oe_val:08b})"
        )
        dut._log.info(
            f"[PASS] Mode 10 | Hex={idx:#x} -> uio_out={uio_val:08b}, uo_out={uo_val:08b} (uio_oe={oe_val:#04x})"
        )

    # =========================================================================
    # TEST 3: Mode 11 (2-Bit Basic Arithmetic Unit, all 64 op/A/B combinations)
    # =========================================================================
    dut._log.info("=== Testing Mode 11: 2-Bit Basic Arithmetic Unit (All 64 Combinations) ===")
    op_names = ["SUM", "SUB", "MUL", "DIV"]
    for op in range(4):
        for a_val in range(4):
            for b_val in range(4):
                # ui_in[7:6]=B, ui_in[5:4]=A, ui_in[3:2]=OP, ui_in[1:0]=2'b11
                dut.ui_in.value = (b_val << 6) | (a_val << 4) | (op << 2) | 0b11
                exp_alu = golden_alu(op, a_val, b_val)
                await ClockCycles(dut.clk, 1)

                uo_val = int(dut.uo_out.value)
                oe_val = int(dut.uio_oe.value)
                assert uo_val == exp_alu and oe_val == 0x00, (
                    f"[FAIL] Mode 11 ({op_names[op]}) | A={a_val} B={b_val} | "
                    f"Expected={exp_alu:08b} ({exp_alu:#04x}), Got={uo_val:08b} ({uo_val:#04x})"
                )
                dut._log.info(
                    f"[PASS] Mode 11 ({op_names[op]}) | A={a_val}, B={b_val} -> uo_out={uo_val:08b} ({uo_val:#04x})"
                )

    # =========================================================================
    # TEST 4: Enable Gating Check (ena = 0 forces outputs & uio_oe low)
    # =========================================================================
    dut._log.info("=== Testing Enable Gating (ena = 0) ===")
    dut.ena.value = 0
    dut.ui_in.value = 0b0010_0010  # Mode 10 (16-segment)
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0x00 and int(dut.uio_out.value) == 0x00 and int(dut.uio_oe.value) == 0x00, (
        "[FAIL] Expected all outputs and uio_oe to be 0 when ena=0"
    )
    dut.ena.value = 1
    await ClockCycles(dut.clk, 1)

    dut._log.info("ALL 113 TEST VECTORS PASSED WITH 0 ERRORS!")