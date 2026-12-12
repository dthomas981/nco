-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

-- -----------------------------------------------------------------------------
-- Entity: dds
-- -----------------------------------------------------------------------------
--
-- N sets the width of the phase accumulator. this determines the frequency
-- precision as
--   f_precision = f_clk / 2^N
--
-- P sets the depth of the PAC lut:
--   lut_depth = 2^P
--
-- A sets the width of the sine/cosine output word (and width of the PAC lut).
-- rule of thumb: set this to two bits wider than the DAC
--
-- sync can be pulsed to synchronize the output of multiple DDS.
-- if not used, set to '0'
--
-- pcw is an optional phase control word and is added to the phase accumulator
-- output. this can be used to set a fixed phase offset on the output waveform.
-- if unused, set to (others => '0')
--
-- fcw sets the phase increment on each tick of clk. to set a desired frequency,
-- set fcw to:
--   fcw = f_out / f_clk * 2^N
--
-- pulse is an optional output that pulses high for one clock cycle when the
-- phase accumulator rolls over. this can be used as a clock enable at the
-- output frequency to control downstream digital logic. note that this output
-- has +/- t_clk amount of jitter on it and may not be suitable if a low jitter
-- clock is required.
--
-- sine, cosine: these output a sinusoidal waveform in 2's complement format

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dds is
    generic(
        N : integer := 24;              -- accumulator width
        P : integer := 8;               -- phase output width
        A : integer := 8                -- amplitude width
    );
    port(
        clk    : in  std_logic;
        sync   : in  std_logic;
        fcw    : in  std_logic_vector(N - 1 downto 0);
        pcw    : in  std_logic_vector(N - 1 downto 0);
        pulse  : out std_logic;
        sine   : out signed(A - 1 downto 0);
        cosine : out signed(A - 1 downto 0)
    );
end entity;

architecture behavioral of dds is
    component nco
        generic(
            N : integer := 24           -- accumulator width
        );
        port(
            clk   : in  std_logic;
            sync  : in  std_logic;
            fcw   : in  unsigned(N - 1 downto 0);
            pcw   : in  unsigned(N - 1 downto 0);
            phase : out unsigned(N - 1 downto 0)
        );
    end component;

    signal phase           : unsigned(N - 1 downto 0);
    signal previous_phase  : unsigned(N - 1 downto 0);

begin

    u_phase_nco : nco
        generic map(
            N => N
        )
        port map(
            clk   => clk,
            sync  => sync,
            fcw   => unsigned(fcw),
            pcw   => unsigned(pcw),
            phase => phase
        );

    u_sine_lut : entity work.sine_lut
        generic map(
            ROUNDING_METHOD  => "ROUND",
            USE_PHASE_OFFSET => true,
            LUT_TYPE         => "FULL",
            INPUT_REGISTER   => false,
            OUTPUT_REGISTER  => false,
            PHASE_WIDTH      => P,
            OUTPUT_WIDTH     => A,
            RAM_TYPE         => "ASYNC"
        )
        port map(
            clk    => clk,
            phase  => std_logic_vector(phase(N - 1 downto N - P)),
            sine   => sine,
            cosine => cosine
        );

    pulse_generation : process(clk)
    begin
        if (rising_edge(clk)) then
            previous_phase <= phase;
            if (phase < previous_phase) then
                pulse <= '1';
            else
                pulse <= '0';
            end if;
        end if;
    end process;

end behavioral;
