-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

-- functions and components used internally by sine_lut
package sine_lut_pkg is
    type lut_t is array (natural range <>) of signed;

    function convergent_round(x : real) return real;
    function str_equal(str1 : STRING; str2 : STRING) return BOOLEAN;
    function generate_lut(
        depth_bits       : integer;
        sample_count     : integer;
        word_bits        : integer;
        rounding_method  : string;
        use_phase_offset : boolean
    ) return lut_t;
    function sine_addr_to_cosine_addr(phase : std_logic_vector) return unsigned;

    component sine_lut
        generic(
            ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
            USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
            INPUT_REGISTER   : boolean := false; -- input register
            OUTPUT_REGISTER  : boolean := false; -- output register
            RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
            LUT_TYPE         : string  := "FULL"; -- FULL, HALF, QUARTER
            PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
            OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
        );
        port(
            clk    : in  std_logic;
            phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
            sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
            cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
        );
    end component;

    component sine_full_wave_lut
        generic(
            ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
            USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
            INPUT_REGISTER   : boolean := false; -- input register
            OUTPUT_REGISTER  : boolean := false; -- output register
            RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
            PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
            OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
        );
        port(
            clk    : in  std_logic;
            phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
            sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
            cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
        );
    end component;

    component sine_half_wave_lut
        generic(
            ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
            USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
            INPUT_REGISTER   : boolean := false; -- input register
            OUTPUT_REGISTER  : boolean := false; -- output register
            RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
            PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
            OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
        );
        port(
            clk    : in  std_logic;
            phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
            sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
            cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
        );
    end component;

    component sine_quarter_wave_lut
        generic(
            ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
            USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
            INPUT_REGISTER   : boolean := false; -- input register
            OUTPUT_REGISTER  : boolean := false; -- output register
            RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
            PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
            OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
        );
        port(
            clk    : in  std_logic;
            phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
            sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
            cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
        );
    end component;

end package sine_lut_pkg;

package body sine_lut_pkg is

    function convergent_round(x : real) return real is
        variable ip        : real;
        variable frac_part : real;
    begin
        ip        := floor(x);
        frac_part := x - ip;

        if frac_part > 0.5 then
            return ip + 1.0;
        elsif frac_part < 0.5 then
            return ip;
        else
            if (integer(abs (ip)) mod 2 = 0) then
                return ip;              -- tie, round to even (keep lower even integer)
            else
                return ip + 1.0;        -- tie, round up to make even
            end if;
        end if;
    end function convergent_round;

    -- Function to safely compare strings of unequal length
    function str_equal(str1 : STRING; str2 : STRING) return BOOLEAN is
    begin
        if str1'length /= str2'length then
            return FALSE;
        else
            -- This uses the built-in '=' operator for equal-length strings
            return (str1 = str2);
        end if;
    end function str_equal;

    -- Generate the requested prefix of a full-wave sine or cosine table.
    -- depth_bits always describes the full-cycle phase resolution, even when
    -- sample_count requests only a half- or quarter-wave table.
    function generate_lut(
        depth_bits       : integer;
        sample_count     : integer;
        word_bits        : integer;
        rounding_method  : string;
        use_phase_offset : boolean
    ) return lut_t is
        variable ret_real     : real;
        variable ret_int      : integer;
        variable ret_lut      : lut_t(0 to sample_count - 1)(word_bits - 1 downto 0);
        variable phase_offset : real;
    begin
        if use_phase_offset then
            phase_offset := 0.5;
        else
            phase_offset := 0.0;
        end if;

        for i in 0 to sample_count - 1 loop
            ret_real := sin(MATH_2_PI * (real(i) + phase_offset) / real(2 ** depth_bits));
            ret_real := (2.0 ** (word_bits - 1) - 1.0) * ret_real;

            if rounding_method = "ROUND" then
                ret_int := integer(round(ret_real));
            elsif rounding_method = "CONVERGENT" then
                ret_int := integer(convergent_round(ret_real));
            end if;

            ret_lut(i) := to_signed(ret_int, word_bits);
        end loop;

        return ret_lut;
    end function generate_lut;

    -- Cosine is sine advanced by one quarter-cycle in phase-address space.
    function sine_addr_to_cosine_addr(phase : std_logic_vector) return unsigned is
        variable mapped_phase  : unsigned(phase'range) := unsigned(phase);
        variable quarter_cycle : unsigned(phase'range) := (others => '0');
    begin
        quarter_cycle(phase'length - 2) := '1';
        mapped_phase                    := mapped_phase + quarter_cycle;
        return mapped_phase;
    end function sine_addr_to_cosine_addr;

end package body sine_lut_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use work.sine_lut_pkg.all;

--
-- GENERICS:
-- -----------------------------------------------------------------------------
--
-- ROUNDING_METHOD selects between ROUND (round half away from zero) and
-- CONVERGENT (round half to nearest even). Due to the numerics involved in
-- generating the lut values, it's unlikely that this will ever matter. This
-- only affects compile-time performance and adds no synthesis complexity.
--
-- USE_PHASE_OFFSET adds a 0.5 lsb phase offset to the input phase in order to
-- reduce distortion at the quadrant boundaries. This offset is enabled by
-- default in all implementations in order to achieve consistent behavior.
-- However, the offset is not necessary for the full wave or half wave
-- implementations and they achieve lower distortion without it. To disable the
-- offset, set USE_PHASE_OFFSET to false. It should generally be used with the
-- quarter wave implementation.
--
-- The LUT returns sine and cosine samples for the same input phase.
--
-- INPUT_REGISTER and OUTPUT_REGISTER add optional registers to the input and
-- output of the lut. RAM_TYPE selects between asynchronous and synchronous ram
-- implementation of the lut. Total latency though the component is
-- INPUT_REGISTER + OUTPUT_REGISTER + (1 if SYNC RAM else 0)
--
-- LUT_TYPE selects between FULL, HALF, and QUARTER wave implementations. The
-- different types exploit waveform symmetry to reduce memory usage at the cost
-- of additional logic. FULL is a straightforward lut implementation. HALF uses
-- half as much memory by storing only the first half of the waveform and
-- inverting the output in the appropriate quadrants. QUARTER uses a quarter as
-- much memory by storing only the first quarter of the waveform and manipulating
-- both the lut address and output based on the quadrant. The added logic is not
-- significant compared to the memory savings at large lut sizes (> several BRAM
-- primitives). Most applications will likely benefit from using the QUARTER
-- implementation unless the lut size is very small (< 1 BRAM).
--
-- PHASE_WIDTH sets the lut depth and phase resolution. It operates indepdently
-- of LUT_TYPE; for a given PHASE_WIDTH, all three lut types have the same phase
-- resolution but will use different amounts of memory internally.
--
-- OUTPUT_WIDTH sets the waveform output width. This should be set according to
-- the desired output resolution and the capabilities of the downstream DAC or
-- processing logic.
--
--
-- INPUT PORTS:
-- -----------------------------------------------------------------------------
--   clk: system clock
--   phase: phase input to the lut. Range is 0 to 2^PHASE_WIDTH - 1
--
-- OUTPUT PORTS:
-- -----------------------------------------------------------------------------
--   sine, cosine: sinusoidal output waveforms in 2's complement format in the range of
--           -2^(OUTPUT_WIDTH-1)+1 to +2^(OUTPUT_WIDTH-1)-1
--           Can be used as signed integer or Q0.(OUTPUT_WIDTH-1) fixed point
--
-- -----------------------------------------------------------------------------
entity sine_lut is
    generic(
        ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
        USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
        INPUT_REGISTER   : boolean := true; -- input register
        OUTPUT_REGISTER  : boolean := true; -- output register
        RAM_TYPE         : string  := "SYNC"; -- RAM type: "ASYNC" or "SYNC"
        LUT_TYPE         : string  := "FULL"; -- FULL, HALF, QUARTER
        PHASE_WIDTH      : integer := 8; -- LUT depth (2**PHASE_WIDTH)
        OUTPUT_WIDTH     : integer := 8 -- LUT width (2**OUTPUT_WIDTH)
    );
    port(
        clk    : in  std_logic;
        phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
        sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
        cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
    );
end entity;

architecture rtl of sine_lut is

begin

    g_full : if str_equal(LUT_TYPE, "FULL") generate
        dut_full : sine_full_wave_lut
            generic map(
                ROUNDING_METHOD  => ROUNDING_METHOD,
                USE_PHASE_OFFSET => USE_PHASE_OFFSET,
                INPUT_REGISTER   => INPUT_REGISTER,
                OUTPUT_REGISTER  => OUTPUT_REGISTER,
                RAM_TYPE         => RAM_TYPE,
                PHASE_WIDTH      => PHASE_WIDTH,
                OUTPUT_WIDTH     => OUTPUT_WIDTH
            )
            port map(
                clk    => clk,
                phase  => phase,
                sine   => sine,
                cosine => cosine
            );
    elsif str_equal(LUT_TYPE, "HALF") generate
        dut_half : sine_half_wave_lut
            generic map(
                ROUNDING_METHOD  => ROUNDING_METHOD,
                USE_PHASE_OFFSET => USE_PHASE_OFFSET,
                INPUT_REGISTER   => INPUT_REGISTER,
                OUTPUT_REGISTER  => OUTPUT_REGISTER,
                RAM_TYPE         => RAM_TYPE,
                PHASE_WIDTH      => PHASE_WIDTH,
                OUTPUT_WIDTH     => OUTPUT_WIDTH
            )
            port map(
                clk    => clk,
                phase  => phase,
                sine   => sine,
                cosine => cosine
            );
    else generate                       -- QUARTER
        dut_quarter : sine_quarter_wave_lut
            generic map(
                ROUNDING_METHOD  => ROUNDING_METHOD,
                USE_PHASE_OFFSET => USE_PHASE_OFFSET,
                INPUT_REGISTER   => INPUT_REGISTER,
                OUTPUT_REGISTER  => OUTPUT_REGISTER,
                RAM_TYPE         => RAM_TYPE,
                PHASE_WIDTH      => PHASE_WIDTH,
                OUTPUT_WIDTH     => OUTPUT_WIDTH
            )
            port map(
                clk    => clk,
                phase  => phase,
                sine   => sine,
                cosine => cosine
            );
    end generate;

end rtl;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use work.sine_lut_pkg.all;

-- full wave lut implementation
entity sine_full_wave_lut is
    generic(
        ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
        USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
        INPUT_REGISTER   : boolean := false; -- input register
        OUTPUT_REGISTER  : boolean := false; -- output register
        RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
        PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
        OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
    );
    port(
        clk    : in  std_logic;
        phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
        sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
        cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
    );
end entity;

architecture rtl of sine_full_wave_lut is

    -- Keep the generated table as a signal to support ROM inference for
    -- dual-address reads during synthesis.
    signal sine_lut : lut_t(0 to 2 ** PHASE_WIDTH - 1)(OUTPUT_WIDTH - 1 downto 0) := generate_lut(PHASE_WIDTH, 2 ** PHASE_WIDTH, OUTPUT_WIDTH,
                                                                                                  ROUNDING_METHOD, USE_PHASE_OFFSET);

    signal phase_inreg    : std_logic_vector(phase'range);
    signal sin_addr       : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal cos_addr       : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal lut_sin_output : signed(OUTPUT_WIDTH - 1 downto 0);
    signal lut_cos_output : signed(OUTPUT_WIDTH - 1 downto 0);

begin

    g_inreg : if INPUT_REGISTER generate
        p_inreg : process(clk)
        begin
            if (rising_edge(clk)) then
                phase_inreg <= phase;
            end if;
        end process;
    else generate
        phase_inreg <= phase;
    end generate;

    sin_addr <= unsigned(phase_inreg(PHASE_WIDTH - 1 downto 0));
    cos_addr <= sine_addr_to_cosine_addr(phase_inreg(PHASE_WIDTH - 1 downto 0));

    g_lut : if str_equal(RAM_TYPE, "ASYNC") generate
        lut_sin_output <= sine_lut(to_integer(sin_addr));
        lut_cos_output <= sine_lut(to_integer(cos_addr));
    else generate                       -- SYNC RAM
        process(clk)
        begin
            if rising_edge(clk) then
                lut_sin_output <= sine_lut(to_integer(sin_addr));
                lut_cos_output <= sine_lut(to_integer(cos_addr));
            end if;
        end process;
    end generate;

    g_outreg : if OUTPUT_REGISTER generate
        p_outreg : process(clk)
        begin
            if (rising_edge(clk)) then
                sine   <= lut_sin_output;
                cosine <= lut_cos_output;
            end if;
        end process;
    else generate
        sine   <= lut_sin_output;
        cosine <= lut_cos_output;
    end generate;

end rtl;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use work.sine_lut_pkg.all;

-- half wave lut implementation
entity sine_half_wave_lut is
    generic(
        ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
        USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
        INPUT_REGISTER   : boolean := false; -- input register
        OUTPUT_REGISTER  : boolean := false; -- output register
        RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
        PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
        OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
    );
    port(
        clk    : in  std_logic;
        phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
        sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
        cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
    );
end entity;

architecture rtl of sine_half_wave_lut is

    -- Keep the generated table as a signal to support ROM inference for
    -- dual-address reads during synthesis.
    signal sine_lut : lut_t(0 to 2 ** (PHASE_WIDTH - 1) - 1)(OUTPUT_WIDTH - 1 downto 0) := generate_lut(PHASE_WIDTH, 2 ** (PHASE_WIDTH - 1), OUTPUT_WIDTH,
                                                                                                        ROUNDING_METHOD, USE_PHASE_OFFSET);

    signal phase_inreg         : std_logic_vector(phase'range);
    signal sin_addr            : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal cos_addr            : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal lut_sin_addr        : unsigned(PHASE_WIDTH - 2 downto 0) := (others => '0');
    signal lut_cos_addr        : unsigned(PHASE_WIDTH - 2 downto 0) := (others => '0');
    signal lut_sin_output      : signed(OUTPUT_WIDTH - 1 downto 0);
    signal lut_cos_output      : signed(OUTPUT_WIDTH - 1 downto 0);
    signal sin_half            : std_logic;
    signal cos_half            : std_logic;
    signal lut_sin_output_half : std_logic;
    signal lut_cos_output_half : std_logic;
    signal sine_wavegen        : signed(OUTPUT_WIDTH - 1 downto 0);
    signal cosine_wavegen      : signed(OUTPUT_WIDTH - 1 downto 0);

begin

    g_inreg : if INPUT_REGISTER generate
        p_inreg : process(clk)
        begin
            if (rising_edge(clk)) then
                phase_inreg <= phase;
            end if;
        end process;
    else generate
        phase_inreg <= phase;
    end generate;

    sin_addr <= unsigned(phase_inreg);
    cos_addr <= sine_addr_to_cosine_addr(phase_inreg);

    sin_half <= sin_addr(PHASE_WIDTH - 1);
    cos_half <= cos_addr(PHASE_WIDTH - 1);

    lut_sin_addr <= sin_addr(PHASE_WIDTH - 2 downto 0);
    lut_cos_addr <= cos_addr(PHASE_WIDTH - 2 downto 0);

    g_lut : if str_equal(RAM_TYPE, "ASYNC") generate
        lut_sin_output      <= sine_lut(to_integer(lut_sin_addr));
        lut_cos_output      <= sine_lut(to_integer(lut_cos_addr));
        lut_sin_output_half <= sin_half;
        lut_cos_output_half <= cos_half;
    else generate                       -- SYNC RAM
        process(clk)
        begin
            if rising_edge(clk) then
                lut_sin_output      <= sine_lut(to_integer(lut_sin_addr));
                lut_cos_output      <= sine_lut(to_integer(lut_cos_addr));
                lut_sin_output_half <= sin_half;
                lut_cos_output_half <= cos_half;
            end if;
        end process;
    end generate;

    -- exploit half wave symmetry
    sine_wavegen   <= lut_sin_output when lut_sin_output_half = '0' else
                      -lut_sin_output;
    cosine_wavegen <= lut_cos_output when lut_cos_output_half = '0' else
                      -lut_cos_output;

    g_outreg : if OUTPUT_REGISTER generate
        p_outreg : process(clk)
        begin
            if (rising_edge(clk)) then
                sine   <= sine_wavegen;
                cosine <= cosine_wavegen;
            end if;
        end process;
    else generate
        sine   <= sine_wavegen;
        cosine <= cosine_wavegen;
    end generate;

end rtl;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use work.sine_lut_pkg.all;

-- quarter wave lut implementation
entity sine_quarter_wave_lut is
    generic(
        ROUNDING_METHOD  : string  := "CONVERGENT"; -- ROUND or CONVERGENT
        USE_PHASE_OFFSET : boolean := true; -- add 0.5 lsb phase offset to reduce distortion at quadrant boundaries
        INPUT_REGISTER   : boolean := false; -- input register
        OUTPUT_REGISTER  : boolean := false; -- output register
        RAM_TYPE         : string  := "ASYNC"; -- RAM type: "ASYNC" or "SYNC"
        PHASE_WIDTH      : integer := 8; -- LUT depth (2**P)
        OUTPUT_WIDTH     : integer := 8 -- LUT width (2**A)
    );
    port(
        clk    : in  std_logic;
        phase  : in  std_logic_vector(PHASE_WIDTH - 1 downto 0);
        sine   : out signed(OUTPUT_WIDTH - 1 downto 0);
        cosine : out signed(OUTPUT_WIDTH - 1 downto 0)
    );
end entity;

architecture rtl of sine_quarter_wave_lut is

    -- Keep the generated table as a signal to support ROM inference for
    -- dual-address reads during synthesis.
    signal sine_lut : lut_t(0 to 2 ** (PHASE_WIDTH - 2) - 1)(OUTPUT_WIDTH - 1 downto 0) := generate_lut(PHASE_WIDTH, 2 ** (PHASE_WIDTH - 2), OUTPUT_WIDTH,
                                                                                                        ROUNDING_METHOD, USE_PHASE_OFFSET);

    signal phase_inreg      : std_logic_vector(phase'range);
    signal sin_addr         : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal cos_addr         : unsigned(PHASE_WIDTH - 1 downto 0) := (others => '0');
    signal lut_sin_addr     : unsigned(PHASE_WIDTH - 3 downto 0) := (others => '0');
    signal lut_cos_addr     : unsigned(PHASE_WIDTH - 3 downto 0) := (others => '0');
    signal sin_quadrant     : unsigned(1 downto 0)               := (others => '0');
    signal cos_quadrant     : unsigned(1 downto 0)               := (others => '0');
    signal lut_sin_quadrant : unsigned(1 downto 0)               := (others => '0');
    signal lut_cos_quadrant : unsigned(1 downto 0)               := (others => '0');
    signal lut_sin_output   : signed(OUTPUT_WIDTH - 1 downto 0);
    signal lut_cos_output   : signed(OUTPUT_WIDTH - 1 downto 0);
    signal sine_wavegen     : signed(OUTPUT_WIDTH - 1 downto 0);
    signal cosine_wavegen   : signed(OUTPUT_WIDTH - 1 downto 0);

begin

    g_inreg : if INPUT_REGISTER generate
        p_inreg : process(clk)
        begin
            if (rising_edge(clk)) then
                phase_inreg <= phase;
            end if;
        end process;
    else generate
        phase_inreg <= phase;
    end generate;

    sin_addr <= unsigned(phase_inreg);
    cos_addr <= sine_addr_to_cosine_addr(phase_inreg);

    sin_quadrant <= sin_addr(PHASE_WIDTH - 1 downto PHASE_WIDTH - 2);
    cos_quadrant <= cos_addr(PHASE_WIDTH - 1 downto PHASE_WIDTH - 2);

    lut_sin_addr <= sin_addr(PHASE_WIDTH - 3 downto 0) when sin_quadrant = "00" else
                    not sin_addr(PHASE_WIDTH - 3 downto 0) when sin_quadrant = "01" else
                    sin_addr(PHASE_WIDTH - 3 downto 0) when sin_quadrant = "10" else
                    not sin_addr(PHASE_WIDTH - 3 downto 0);
    lut_cos_addr <= cos_addr(PHASE_WIDTH - 3 downto 0) when cos_quadrant = "00" else
                    not cos_addr(PHASE_WIDTH - 3 downto 0) when cos_quadrant = "01" else
                    cos_addr(PHASE_WIDTH - 3 downto 0) when cos_quadrant = "10" else
                    not cos_addr(PHASE_WIDTH - 3 downto 0);

    g_lut : if str_equal(RAM_TYPE, "ASYNC") generate
        lut_sin_output   <= sine_lut(to_integer(lut_sin_addr));
        lut_cos_output   <= sine_lut(to_integer(lut_cos_addr));
        lut_sin_quadrant <= sin_quadrant;
        lut_cos_quadrant <= cos_quadrant;
    else generate                       -- SYNC RAM
        process(clk)
        begin
            if rising_edge(clk) then
                lut_sin_output   <= sine_lut(to_integer(lut_sin_addr));
                lut_cos_output   <= sine_lut(to_integer(lut_cos_addr));
                lut_sin_quadrant <= sin_quadrant;
                lut_cos_quadrant <= cos_quadrant;
            end if;
        end process;
    end generate;

    -- exploit quarter-wave sine symmetry for both phase addresses
    sine_wavegen   <= lut_sin_output when lut_sin_quadrant(1) = '0' else
                      -lut_sin_output;
    cosine_wavegen <= lut_cos_output when lut_cos_quadrant(1) = '0' else
                      -lut_cos_output;

    g_outreg : if OUTPUT_REGISTER generate
        p_outreg : process(clk)
        begin
            if (rising_edge(clk)) then
                sine   <= sine_wavegen;
                cosine <= cosine_wavegen;
            end if;
        end process;
    else generate
        sine   <= sine_wavegen;
        cosine <= cosine_wavegen;
    end generate;

end rtl;
