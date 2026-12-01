library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

library arith;

-- Runs the lab cases (2*4, 15*3), then every 4-bit product
entity shift_add_multiplier_tb is
end entity shift_add_multiplier_tb;

architecture tb of shift_add_multiplier_tb is
    constant N : positive := 4;

    signal clk          : std_logic := '0';
    signal clear        : std_logic := '1';
    signal start        : std_logic := '0';
    signal multiplicand : std_logic_vector(N - 1 downto 0) := (others => '0');
    signal multiplier   : std_logic_vector(N - 1 downto 0) := (others => '0');
    signal product      : std_logic_vector(2 * N - 1 downto 0);
    signal done         : std_logic;
begin

    clk <= not clk after 5 ns;

    dut : entity arith.shift_add_multiplier
        generic map (N => N)
        port map (
            clk          => clk,
            clear        => clear,
            start        => start,
            multiplicand => multiplicand,
            multiplier   => multiplier,
            product      => product,
            done         => done
        );

    stimulus : process is
        variable errors : natural := 0;

        procedure run(mcand, mplier : natural; show : boolean) is
            variable r      : natural;
            variable clocks : natural := 1;
        begin
            wait until falling_edge(clk);
            multiplicand <= std_logic_vector(to_unsigned(mcand, N));
            multiplier   <= std_logic_vector(to_unsigned(mplier, N));
            start        <= '1';
            wait until falling_edge(clk);
            start <= '0';
            while done /= '1' and clocks < 20 loop
                wait until falling_edge(clk);
                clocks := clocks + 1;
            end loop;

            r := to_integer(unsigned(product));
            -- 1 load clock, then N shift-add clocks
            if r /= mcand * mplier or clocks /= N + 1 then
                errors := errors + 1;
                report "FAIL: " & integer'image(mcand) & " * " & integer'image(mplier)
                    & " gave " & integer'image(r)
                    & " in " & integer'image(clocks) & " clocks" severity error;
            elsif show then
                report integer'image(mcand) & " * " & integer'image(mplier) & " = "
                    & integer'image(r)
                    & " (" & integer'image(clocks) & " clocks)";
            end if;
        end procedure run;

    begin
        wait until falling_edge(clk);
        wait until falling_edge(clk);
        clear <= '0';

        run(2, 4, true);
        run(15, 3, true);

        for mcand in 0 to 2**N - 1 loop
            for mplier in 0 to 2**N - 1 loop
                run(mcand, mplier, false);
            end loop;
        end loop;

        if errors = 0 then
            report "ALL TESTS PASSED";
        else
            report integer'image(errors) & " products FAILED" severity error;
        end if;
        stop;
        wait;
    end process stimulus;

end architecture tb;
