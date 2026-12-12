-- Copyright (c) 2026 David Thomas
-- SPDX-License-Identifier: BSD-3-Clause

library ieee;
use ieee.std_logic_1164.all;
use ieee.math_real.all;
use work.sine_lut_pkg.all;

entity convergent_round_tb is
end entity convergent_round_tb;

architecture tb of convergent_round_tb is
begin
    stim_proc: process
        variable r : real;
        variable iv: real;
    begin
        -- tie cases (round half to even)
        r := 2.5;  iv := convergent_round(r); assert iv = 2.0  report "fail: 2.5 -> " & real'image(iv) severity failure;
        r := 3.5;  iv := convergent_round(r); assert iv = 4.0  report "fail: 3.5 -> " & real'image(iv) severity failure;
        r := -2.5; iv := convergent_round(r); assert iv = -2.0 report "fail: -2.5 -> " & real'image(iv) severity failure;
        r := -3.5; iv := convergent_round(r); assert iv = -4.0 report "fail: -3.5 -> " & real'image(iv) severity failure;

        -- non-tie cases
        r := 1.3;  iv := convergent_round(r); assert iv = 1.0  report "fail: 1.3 -> " & real'image(iv) severity failure;
        r := 1.6;  iv := convergent_round(r); assert iv = 2.0  report "fail: 1.6 -> " & real'image(iv) severity failure;
        r := -1.3; iv := convergent_round(r); assert iv = -1.0 report "fail: -1.3 -> " & real'image(iv) severity failure;
        r := -1.6; iv := convergent_round(r); assert iv = -2.0 report "fail: -1.6 -> " & real'image(iv) severity failure;

        -- rounded cases
        r := 0.0;  iv := convergent_round(r); assert iv = 0.0  report "fail: 0.0 -> " & real'image(iv) severity failure;
        r := 2.0;  iv := convergent_round(r); assert iv = 2.0  report "fail: 2.0 -> " & real'image(iv) severity failure;
        r := -2.0; iv := convergent_round(r); assert iv = -2.0 report "fail: -2.0 -> " & real'image(iv) severity failure;
        r := 3.0;  iv := convergent_round(r); assert iv = 3.0  report "fail: 3.0 -> " & real'image(iv) severity failure;
        r := -3.0; iv := convergent_round(r); assert iv = -3.0 report "fail: -3.0 -> " & real'image(iv) severity failure;

        report "convergent_round: all tests passed" severity note;
        wait;
    end process;
end tb;
