-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity sine_lut_tb is
end entity sine_lut_tb;

architecture tb of sine_lut_tb is
    constant USE_PHASE_OFFSET : boolean := true;
    constant ROUNDING_METHOD  : string  := "CONVERGENT";
    constant INPUT_REGISTER   : boolean := true;
    constant OUTPUT_REGISTER  : boolean := true;
    constant RAM_TYPE         : string  := "ASYNC";
    constant PHASE_WIDTH      : integer := 8;
    constant OUTPUT_WIDTH     : integer := 8;

    constant CLK_PERIOD : time := 10 ns;

    signal clk                          : std_logic                                  := '0';
    signal phase                        : std_logic_vector(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal sine_full, cosine_full       : signed(OUTPUT_WIDTH - 1 downto 0);
    signal sine_half, cosine_half       : signed(OUTPUT_WIDTH - 1 downto 0);
    signal sine_quarter, cosine_quarter : signed(OUTPUT_WIDTH - 1 downto 0);
begin

    dut_full : entity work.sine_lut
        generic map(
            ROUNDING_METHOD  => ROUNDING_METHOD,
            USE_PHASE_OFFSET => USE_PHASE_OFFSET,
            LUT_TYPE         => "FULL",
            INPUT_REGISTER   => INPUT_REGISTER,
            OUTPUT_REGISTER  => OUTPUT_REGISTER,
            PHASE_WIDTH      => PHASE_WIDTH,
            OUTPUT_WIDTH     => OUTPUT_WIDTH,
            RAM_TYPE         => RAM_TYPE
        )
        port map(
            clk    => clk,
            phase  => phase,
            sine   => sine_full,
            cosine => cosine_full
        );

    dut_half : entity work.sine_lut
        generic map(
            ROUNDING_METHOD  => ROUNDING_METHOD,
            USE_PHASE_OFFSET => USE_PHASE_OFFSET,
            LUT_TYPE         => "HALF",
            INPUT_REGISTER   => INPUT_REGISTER,
            OUTPUT_REGISTER  => OUTPUT_REGISTER,
            PHASE_WIDTH      => PHASE_WIDTH,
            OUTPUT_WIDTH     => OUTPUT_WIDTH,
            RAM_TYPE         => RAM_TYPE
        )
        port map(
            clk    => clk,
            phase  => phase,
            sine   => sine_half,
            cosine => cosine_half
        );

    dut_quarter : entity work.sine_lut
        generic map(
            ROUNDING_METHOD  => ROUNDING_METHOD,
            USE_PHASE_OFFSET => USE_PHASE_OFFSET,
            LUT_TYPE         => "QUARTER",
            INPUT_REGISTER   => INPUT_REGISTER,
            OUTPUT_REGISTER  => OUTPUT_REGISTER,
            PHASE_WIDTH      => PHASE_WIDTH,
            OUTPUT_WIDTH     => OUTPUT_WIDTH,
            RAM_TYPE         => RAM_TYPE
        )
        port map(
            clk    => clk,
            phase  => phase,
            sine   => sine_quarter,
            cosine => cosine_quarter
        );

    clk_proc : process
    begin
        wait for CLK_PERIOD/2;
        clk <= '1';
        wait for CLK_PERIOD/2;
        clk <= '0';
    end process clk_proc;

    stim_proc : process
        variable test_passed : boolean := true;
    begin
        wait for 20 ns;                 -- allow initial transients

        report "STARTING STIMULUS";

        -- Run for two cycles to check for oddities at the cycle transition
        for rep in 1 to 2 loop
            for i in 0 to 2 ** PHASE_WIDTH - 1 loop
                phase <= std_logic_vector(to_unsigned(i, PHASE_WIDTH));
                wait until rising_edge(clk);
                -- report "phase=" & integer'image(i) &
                --        " sine=" & integer'image(to_integer(sine_full)) &
                --        " cosine=" & integer'image(to_integer(cosine_full)) &
                --        " sinehalf=" & integer'image(to_integer(sine_half)) &
                --        " cosinehalf=" & integer'image(to_integer(cosine_half)) &
                --        " sinequart=" & integer'image(to_integer(sine_quarter)) &
                --        " cosinequart=" & integer'image(to_integer(cosine_quarter));
                assert (sine_full = sine_half) report "sine half wave mismatch at phase " & integer'image(i) severity error;
                if(sine_full /= sine_half) then test_passed := false; end if;
                assert (cosine_full = cosine_half) report "cosine half wave mismatch at phase " & integer'image(i) severity error;
                if(cosine_full /= cosine_half) then test_passed := false; end if;
                assert (sine_full = sine_quarter) report "sine quarter wave mismatch at phase " & integer'image(i) severity error;
                if(sine_full /= sine_quarter) then test_passed := false; end if;
                assert (cosine_full = cosine_quarter) report "cosine quarter wave mismatch at phase " & integer'image(i) severity error;
                if(cosine_full /= cosine_quarter) then test_passed := false; end if;
            end loop;
        end loop;

        wait for 20 ns;

        if(test_passed) then
            report "Testbench completed successfully" severity note;
            std.env.stop(0);
        else
            report "Testbench failed one or more tests" severity note;
            std.env.stop(1);
        end if;
        wait;

    end process stim_proc;

end architecture tb;
