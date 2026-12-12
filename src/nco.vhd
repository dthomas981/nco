-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

-- -----------------------------------------------------------------------------
-- Entity: nco
-- -----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- sync can be pulsed to synchronize the output of multiple NCOs.
-- if not used, set to '0'
--
-- pcw is an optional phase control word.
-- if unused, set to (others => '0')

entity nco is
    generic(
        N : integer := 24               -- accumulator width
    );
    port(
        clk   : in  std_logic;
        sync  : in  std_logic;
        fcw   : in  unsigned(N - 1 downto 0);
        pcw   : in  unsigned(N - 1 downto 0);
        phase : out unsigned(N - 1 downto 0)
    );
end entity;

architecture behavioral of nco is
    component phase_accumulator
        generic(
            N : integer := 24           -- accumulator width
        );
        port(
            clk   : in  std_logic;
            sync  : in  std_logic;
            fcw   : in  unsigned(N - 1 downto 0);
            phase : out unsigned(N - 1 downto 0)
        );
    end component;

    signal accumulated_phase : unsigned(N - 1 downto 0);

begin

    u_phase_accumulator : phase_accumulator
        generic map(
            N => N
        )
        port map(
            clk   => clk,
            sync  => sync,
            fcw   => fcw,
            phase => accumulated_phase
        );

    -- register the phase addition to break up timing
    phase_offset_register : process(clk)
    begin
        if (rising_edge(clk)) then
            phase <= accumulated_phase + pcw;
        end if;
    end process;

end behavioral;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- sync can be pulsed to synchronize the output of multiple phase accumulators.
-- if not used, set to '0'
entity phase_accumulator is
    generic(
        N : integer := 24               -- accumulator width
    );
    port(
        clk   : in  std_logic;
        sync  : in  std_logic;
        fcw   : in  unsigned(N - 1 downto 0);
        phase : out unsigned(N - 1 downto 0)
    );
end entity;

architecture behavioral of phase_accumulator is
    signal accumulator : unsigned(N - 1 downto 0);
begin

    process(clk)
    begin
        if (rising_edge(clk)) then
            if (sync = '1') then
                accumulator <= (others => '0');
            else
                accumulator <= accumulator + fcw;
            end if;
        end if;
    end process;

    phase <= accumulator;

end behavioral;

library ieee;
use ieee.std_logic_1164.all;

entity binary_pac is                    -- phase amplitude converter
    generic(
        N : integer := 24               -- accumulator width
    );
    port(
        clk       : in  std_logic;
        phase     : in  std_logic_vector(N - 1 downto 0);
        amplitude : out std_logic
    );
end entity;

architecture rtl of binary_pac is

begin

    amplitude <= phase(N - 1);

end rtl;
