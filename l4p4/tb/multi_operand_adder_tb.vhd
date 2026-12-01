library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

library arith;

-- Exercises two nontrivial balanced trees and the one-/two-word base cases.
entity multi_operand_adder_tb is
end entity multi_operand_adder_tb;

architecture tb of multi_operand_adder_tb is
    constant N   : positive := 8;
    constant M10 : positive := 10;
    constant M8  : positive := 8;
    constant W10 : positive := N + 4;
    constant W8  : positive := N + 3;
    constant W2  : positive := N + 1;

    type word_array is array (natural range <>) of natural;

    signal in_vecs_10 : std_logic_vector(N * M10 - 1 downto 0) := (others => '0');
    signal result_10  : std_logic_vector(W10 - 1 downto 0);
    signal in_vecs_8  : std_logic_vector(N * M8 - 1 downto 0) := (others => '0');
    signal result_8   : std_logic_vector(W8 - 1 downto 0);

    signal in_vec_1  : std_logic_vector(N - 1 downto 0) := (others => '0');
    signal result_1  : std_logic_vector(N - 1 downto 0);
    signal in_vecs_2 : std_logic_vector(2 * N - 1 downto 0) := (others => '0');
    signal result_2  : std_logic_vector(W2 - 1 downto 0);
begin

    dut_10 : entity arith.multi_operand_adder
        generic map (N => N, M => M10)
        port map (in_vecs => in_vecs_10, result => result_10);

    dut_8 : entity arith.multi_operand_adder
        generic map (N => N, M => M8)
        port map (in_vecs => in_vecs_8, result => result_8);

    dut_1 : entity arith.multi_operand_adder
        generic map (N => N, M => 1)
        port map (in_vecs => in_vec_1, result => result_1);

    dut_2 : entity arith.multi_operand_adder
        generic map (N => N, M => 2)
        port map (in_vecs => in_vecs_2, result => result_2);

    stimulus : process is
        variable errors : natural := 0;

        procedure run10(
            constant values   : word_array;
            constant expected : natural;
            constant test_name : string
        ) is
        begin
            assert values'length = M10
                report "M=10 test vector has the wrong length"
                severity failure;
            for k in 0 to M10 - 1 loop
                in_vecs_10((k + 1) * N - 1 downto k * N) <=
                    std_logic_vector(to_unsigned(values(values'low + k), N));
            end loop;
            wait for 1 ns;

            if unsigned(result_10) /= to_unsigned(expected, W10) then
                errors := errors + 1;
                report "FAIL: M=10 " & test_name & ": got "
                    & integer'image(to_integer(unsigned(result_10)))
                    & ", expected " & integer'image(expected)
                    severity error;
            else
                report "M=10 " & test_name & " = " & integer'image(expected);
            end if;
        end procedure run10;

        procedure run8(
            constant values   : word_array;
            constant expected : natural;
            constant test_name : string
        ) is
        begin
            assert values'length = M8
                report "M=8 test vector has the wrong length"
                severity failure;
            for k in 0 to M8 - 1 loop
                in_vecs_8((k + 1) * N - 1 downto k * N) <=
                    std_logic_vector(to_unsigned(values(values'low + k), N));
            end loop;
            wait for 1 ns;

            if unsigned(result_8) /= to_unsigned(expected, W8) then
                errors := errors + 1;
                report "FAIL: M=8 " & test_name & ": got "
                    & integer'image(to_integer(unsigned(result_8)))
                    & ", expected " & integer'image(expected)
                    severity error;
            else
                report "M=8 " & test_name & " = " & integer'image(expected);
            end if;
        end procedure run8;

        procedure run1(constant value : natural) is
        begin
            in_vec_1 <= std_logic_vector(to_unsigned(value, N));
            wait for 1 ns;
            if unsigned(result_1) /= to_unsigned(value, N) then
                errors := errors + 1;
                report "FAIL: M=1 passthrough of " & integer'image(value)
                    severity error;
            end if;
        end procedure run1;

        procedure run2(constant a, b : natural) is
            constant expected : natural := a + b;
        begin
            in_vecs_2(N - 1 downto 0)     <= std_logic_vector(to_unsigned(a, N));
            in_vecs_2(2 * N - 1 downto N) <= std_logic_vector(to_unsigned(b, N));
            wait for 1 ns;
            if unsigned(result_2) /= to_unsigned(expected, W2) then
                errors := errors + 1;
                report "FAIL: M=2 " & integer'image(a) & " + " & integer'image(b)
                    & ": got " & integer'image(to_integer(unsigned(result_2)))
                    & ", expected " & integer'image(expected)
                    severity error;
            end if;
        end procedure run2;
    begin

        run10((0, 0, 0, 0, 0, 0, 0, 0, 0, 0), 0, "zeros");
        run10((1, 2, 3, 4, 5, 6, 7, 8, 9, 10), 55, "1 through 10");
        run10((255, 255, 255, 255, 255, 255, 255, 255, 255, 255),
              2550, "all 255");
        run10((255, 1, 0, 0, 0, 0, 0, 0, 0, 0), 256, "cross-word carry");
        run10((128, 128, 128, 128, 128, 128, 128, 128, 128, 128),
              1280, "repeated high-bit carries");
        run10((1, 2, 4, 8, 16, 32, 64, 128, 255, 255),
              765, "mixed bit weights");

        run8((0, 0, 0, 0, 0, 0, 0, 0), 0, "zeros");
        run8((1, 2, 3, 4, 5, 6, 7, 8), 36, "1 through 8");
        run8((3, 4, 5, 6, 7, 8, 9, 10), 52, "3 through 10");
        run8((255, 255, 255, 255, 255, 255, 255, 255), 2040, "all 255");
        run8((255, 1, 0, 0, 0, 0, 0, 0), 256, "cross-word carry");
        run8((128, 128, 128, 128, 128, 128, 128, 128),
             1024, "repeated high-bit carries");
        run8((1, 2, 4, 8, 16, 32, 64, 128), 255, "one-hot words");
        run8((254, 253, 252, 251, 250, 249, 248, 247),
             2004, "dense descending carries");

        run1(0);
        run1(255);
        run1(165);
        run2(0, 0);
        run2(255, 255);
        run2(255, 1);
        run2(127, 1);

        if errors = 0 then
            report "ALL TESTS PASSED" severity note;
        else
            report integer'image(errors) & " test cases FAILED" severity error;
        end if;

        stop;
        wait;
    end process stimulus;

end architecture tb;
