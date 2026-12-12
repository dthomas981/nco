-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use std.env.all;

entity dds_dataset_tb is
end entity dds_dataset_tb;

architecture tb of dds_dataset_tb is
    constant ACCUMULATOR_WIDTH : integer := 24;
    constant PHASE_WIDTH       : integer := 12;
    constant OUTPUT_WIDTH      : integer := 16;
    constant SAMPLE_COUNT      : integer := (2 ** PHASE_WIDTH)*32;
    constant FCW_VALUE         : natural := 2 ** (ACCUMULATOR_WIDTH - PHASE_WIDTH);
    constant CLK_PERIOD        : time := 10 ns;

    signal clk    : std_logic := '0';
    signal sync   : std_logic := '1';
    signal fcw    : std_logic_vector(ACCUMULATOR_WIDTH - 1 downto 0) :=
        std_logic_vector(to_unsigned(FCW_VALUE*16, ACCUMULATOR_WIDTH));
    signal pcw    : std_logic_vector(ACCUMULATOR_WIDTH - 1 downto 0) := (others => '0');
    signal pulse  : std_logic;
    signal sine   : signed(OUTPUT_WIDTH - 1 downto 0);
    signal cosine : signed(OUTPUT_WIDTH - 1 downto 0);
begin
    clk <= not clk after CLK_PERIOD / 2;

    dut : entity work.dds
        generic map(
            N => ACCUMULATOR_WIDTH,
            P => PHASE_WIDTH,
            A => OUTPUT_WIDTH
        )
        port map(
            clk    => clk,
            sync   => sync,
            fcw    => fcw,
            pcw    => pcw,
            pulse  => pulse,
            sine   => sine,
            cosine => cosine
        );

    stimulus : process
        file csv_file : text open write_mode is "dds_samples.csv";
        variable row : line;
    begin
        -- The initial high sync resets the phase accumulator on this edge.
        wait until rising_edge(clk);
        wait for 1 ns;
        sync <= '0';

        -- The DDS registers phase, so the next edge presents phase zero at
        -- the asynchronous LUT output. Sample after signal updates settle.
        wait until rising_edge(clk);
        wait for 1 ns;

        write(row, string'("sample_index,sine,cosine"));
        writeline(csv_file, row);

        for sample_index in 0 to SAMPLE_COUNT - 1 loop
            write(row, sample_index);
            write(row, string'(","));
            write(row, to_integer(sine));
            write(row, string'(","));
            write(row, to_integer(cosine));
            writeline(csv_file, row);

            if sample_index < SAMPLE_COUNT - 1 then
                wait until rising_edge(clk);
                wait for 1 ns;
            end if;
        end loop;

        file_close(csv_file);
        report "Wrote " & integer'image(SAMPLE_COUNT) & " DDS samples to dds_samples.csv" severity note;
        stop(0);
        wait;
    end process;
end architecture tb;
