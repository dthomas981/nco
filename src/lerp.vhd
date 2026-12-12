-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

-- Linear Interpolation Module
-- This module performs linear interpolation between two values y0 and y1 based
-- on a fractional input t. Performs the operation: y = y0 + t * (y1 - y0)
--
-- t is expected to be a fixed-point number in the range [0, 1)
-- y0 and y1 are the two values to interpolate between
--
-- Logic is combinational, with optional input and output registers for\
-- pipelining.

-- TODO: Look at how this synthesizes in terms of DSP usage. Usually want at
-- least one register on the output of a multiplier, but we might be OK with the
-- output register on the final output.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity lerp is
    generic(
        INPUT_REGISTER   : boolean := false;
        OUTPUT_REGISTER  : boolean := false;
        FRACTIONAL_WIDTH : integer := 16;
        DATA_WIDTH       : integer := 16
    );
    port(
        clk : in  std_logic;
        t   : in  unsigned(FRACTIONAL_WIDTH - 1 downto 0);
        y0  : in  signed(DATA_WIDTH - 1 downto 0);
        y1  : in  signed(DATA_WIDTH - 1 downto 0);
        y   : out signed(DATA_WIDTH + 1 downto 0)
    );
end entity lerp;

architecture RTL of lerp is

    signal t_input               : unsigned(FRACTIONAL_WIDTH - 1 downto 0);
    signal y0_input              : signed(DATA_WIDTH - 1 downto 0);
    signal y1_input              : signed(DATA_WIDTH - 1 downto 0);
    signal delta_y               : signed(DATA_WIDTH downto 0);
    signal t_signed              : signed(FRACTIONAL_WIDTH downto 0);
    signal t_mult_delta_y        : signed(DATA_WIDTH + FRACTIONAL_WIDTH + 1 downto 0);
    signal t_mult_delta_y_scaled : signed(DATA_WIDTH + 1 downto 0);
    signal y_comb                : signed(DATA_WIDTH + 2 downto 0);

begin

    inreg : if INPUT_REGISTER generate
        process(clk)
        begin
            if rising_edge(clk) then
                t_input  <= t;
                y0_input <= y0;
                y1_input <= y1;
            end if;
        end process;
    else generate
        t_input  <= t;
        y0_input <= y0;
        y1_input <= y1;
    end generate;

    -- Compute y1 - y0, allowing for bit growth to avoid overflow
    -- Bit Growth: +1
    delta_y <= resize(y1_input, delta_y'length) - resize(y0_input, delta_y'length);

    -- Convert t to signed, requires an extra bit for the sign. This is just to
    -- make the signed multiplication work correctly. Because t is in [0, 1), we
    -- don't actually count it as true bit growth in the end result.
    -- Bit Growth: +0
    t_signed <= signed(resize(t_input, t_signed'length));

    -- Perform the multiplication t * (y1 - y0)
    -- Bit Growth: +FRACTIONAL_WIDTH
    t_mult_delta_y <= t_signed * delta_y;

    -- And scale it back down by the fractional width (divide by 2^FRACTIONAL_WIDTH).
    -- Because t is in [0, 1), the result will never be wider than DATA_WIDTH.
    -- Bit Growth: -FRACTIONAL_WIDTH
    t_mult_delta_y_scaled <= t_mult_delta_y(t_mult_delta_y'high downto FRACTIONAL_WIDTH);

    -- Finally, compute the interpolated value, y = y0 + t * (y1 - y0)
    -- Bit Growth: +1
    y_comb <= y0_input + resize(t_mult_delta_y_scaled, y_comb'length);

    -- Intermediate value y_comb is DATA_WIDTH + 2 bits wide, but the output
    -- only needs to be DATA_WIDTH + 1 bits wide.
    outreg : if OUTPUT_REGISTER generate
        process(clk)
        begin
            if rising_edge(clk) then
                y <= resize(y_comb, y'length);
            end if;
        end process;
    else generate
        y <= resize(y_comb, y'length);
    end generate;

end architecture RTL;
