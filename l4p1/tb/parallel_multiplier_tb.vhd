library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

library arith;

-- Tries every x, y pair and compares against numeric_std
entity parallel_multiplier_tb is
end entity parallel_multiplier_tb;

architecture tb of parallel_multiplier_tb is
    constant N : positive := 4;

    signal x, y : std_logic_vector(N - 1 downto 0) := (others => '0');
    signal p    : std_logic_vector(2 * N - 1 downto 0);
begin

    dut : entity arith.parallel_multiplier
        generic map (N => N)
        port map (
            x => x,
            y => y,
            p => p
        );

    stimulus : process is
        variable expected : unsigned(2 * N - 1 downto 0);
        variable n_errors : natural := 0;
    begin
        for xi in 0 to 2**N - 1 loop
            x <= std_logic_vector(to_unsigned(xi, N));
            for yi in 0 to 2**N - 1 loop
                y <= std_logic_vector(to_unsigned(yi, N));
                wait for 1 ns; -- let the combinational logic settle

                expected := to_unsigned(xi * yi, 2 * N);
                if unsigned(p) /= expected then
                    n_errors := n_errors + 1;
                    report "FAIL: " & integer'image(xi) & " * " & integer'image(yi)
                        & " = " & integer'image(to_integer(unsigned(p)))
                        & " (expected " & integer'image(xi * yi) & ")"
                        severity error;
                elsif (xi = 2 and yi = 4) or (xi = 15 and yi = 3) then
                    report integer'image(xi) & " * " & integer'image(yi) & " = "
                        & integer'image(to_integer(unsigned(p)));
                end if;
            end loop;
        end loop;

        report "vectors tested: " & integer'image(2**(2 * N)) severity note;
        if n_errors = 0 then
            report "ALL TESTS PASSED" severity note;
        else
            report integer'image(n_errors) & " vectors FAILED" severity error;
        end if;

        stop;
        wait;
    end process stimulus;

end architecture tb;
