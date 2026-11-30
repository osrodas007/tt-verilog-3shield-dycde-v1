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
        dut._log.info(f"[PASS] Mode 10 | Hex={idx:#x} -> uio_out={uio_val:08b}, uo_out={uo_val:08b} (uio_oe={oe_val:#04x})")

    # =========================================================================
    # TEST 3: Mode 11 (2-Bit Full Adder, all 32 A/B/Cin combinations)
    # =========================================================================
    dut._log.info("=== Testing Mode 11: 2-Bit Full Adder (All 32 Combinations) ===")
    for cin_val in range(2):
        for a_val in range(4):
            for b_val in range(4):
                dut.ui_in.value = (cin_val << 6) | (b_val << 4) | (a_val << 2) | 0b11
                exp_sum = a_val + b_val + cin_val
                await ClockCycles(dut.clk, 1)

                uo_val = int(dut.uo_out.value)
                oe_val = int(dut.uio_oe.value)
                assert uo_val == exp_sum and oe_val == 0x00, (
                    f"[FAIL] Mode 11 | A={a_val} B={b_val} Cin={cin_val} | "
                    f"Expected={exp_sum} ({exp_sum:03b}), Got={uo_val & 0x7:03b}"
                )
                cout_bit = (uo_val >> 2) & 0x1
                sum_bits = uo_val & 0x3
                dut._log.info(
                    f"[PASS] Mode 11 | A={a_val} + B={b_val} + Cin={cin_val} = {exp_sum} "
                    f"(Cout={cout_bit}, Sum={sum_bits:02b})"
                )

    dut._log.info("ALL TESTS PASSED WITH 0 ERRORS!")