-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity lerp_tb is
end entity lerp_tb;

architecture tb of lerp_tb is
    constant FRACTIONAL_WIDTH : integer := 4;
    constant DATA_WIDTH       : integer := 8;

    signal clk : std_logic                               := '0';
    signal t   : unsigned(FRACTIONAL_WIDTH - 1 downto 0) := (others => '0');
    signal y0  : signed(DATA_WIDTH - 1 downto 0)         := (others => '0');
    signal y1  : signed(DATA_WIDTH - 1 downto 0)         := (others => '0');
    signal y   : signed(DATA_WIDTH + 1 downto 0);
begin
    dut : entity work.lerp
        generic map(
            FRACTIONAL_WIDTH => FRACTIONAL_WIDTH,
            DATA_WIDTH       => DATA_WIDTH
        )
        port map(
            clk => clk,
            t   => t,
            y0  => y0,
            y1  => y1,
            y   => y
        );

    stim_proc : process
        procedure check_case(
            constant t_value        : in natural;
            constant y0_value       : in integer;
            constant y1_value       : in integer;
            constant expected_value : in integer
        ) is
        begin
            t  <= to_unsigned(t_value, FRACTIONAL_WIDTH);
            y0 <= to_signed(y0_value, DATA_WIDTH);
            y1 <= to_signed(y1_value, DATA_WIDTH);
            wait for 1 ns;
            assert y = to_signed(expected_value, y'length)
            report "lerp mismatch: t=" & integer'image(t_value) & ", y0=" & integer'image(y0_value) & ", y1=" & integer'image(y1_value) & ", expected=" & integer'image(expected_value) & ", got=" & integer'image(to_integer(y))
            severity failure;
        end procedure;
    begin
        -- t = 0 must return y0, including at the signed data limits.
        check_case(0, -128, 127, -128);
        check_case(0, 127, -128, 127);

        -- The largest representable t is just below 1. Check both directions
        -- across the full signed range.
        check_case(15, -128, 127, 111);
        check_case(15, 127, -128, -113);

        -- Midpoint, equal endpoints, and one fractional step in either direction.
        check_case(8, -128, 127, -1);
        check_case(8, 127, -128, -1);
        check_case(15, -128, -128, -128);
        check_case(15, 127, 127, 127);
        check_case(1, 0, 127, 7);
        check_case(1, 127, 0, 119);

        report "lerp interpolation tests passed" severity note;
        stop(0);
        wait;
    end process;
end architecture tb;
