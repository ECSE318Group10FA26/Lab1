library ieee;
use ieee.std_logic_1164.all;

library cells;

-- Recursive balanced carry-save reduction on IN_W-bit words. IN_W is the
-- width of the words arriving at this level and W is the final result width.
-- IN_W starts at the operand width and grows by one bit per reduction level
-- (a carry word is worth one extra bit) until it reaches W
entity multi_operand_adder_tree is
    generic (
        IN_W  : positive := 1;
        W     : positive := 1;
        M     : positive := 1;
        DELAY : time     := 0 ns
    );
    port (
        in_vecs : in  std_logic_vector(IN_W * M - 1 downto 0);
        result  : out std_logic_vector(W - 1 downto 0)
    );
end entity multi_operand_adder_tree;

architecture structural of multi_operand_adder_tree is

    function min_nat(a, b : natural) return natural is
    begin
        if a < b then
            return a;
        else
            return b;
        end if;
    end function min_nat;

    -- Zero-extend a vector to a wider result. Requires width >= v'length.
    function zero_extend(v : std_logic_vector; width : natural)
        return std_logic_vector is
        variable r : std_logic_vector(width - 1 downto 0) := (others => '0');
    begin
        r(v'length - 1 downto 0) := v;
        return r;
    end function zero_extend;

begin

    g_one : if M = 1 generate
        result <= zero_extend(in_vecs, W);
    end generate g_one;

    g_two : if M = 2 generate
        constant ADDER_W : natural := min_nat(IN_W + 1, W);
        signal a_word   : std_logic_vector(ADDER_W - 1 downto 0);
        signal b_word   : std_logic_vector(ADDER_W - 1 downto 0);
        signal sum_word : std_logic_vector(ADDER_W - 1 downto 0);
        signal carry    : std_logic_vector(ADDER_W downto 0);
    begin
        a_word <= zero_extend(in_vecs(IN_W - 1 downto 0), ADDER_W);
        b_word <= zero_extend(in_vecs(2 * IN_W - 1 downto IN_W), ADDER_W);
        carry(0) <= '0';

        g_bit : for i in 0 to ADDER_W - 1 generate
            fa : entity cells.full_adder
                generic map (DELAY => DELAY)
                port map (
                    a    => a_word(i),
                    b    => b_word(i),
                    cin  => carry(i),
                    sum  => sum_word(i),
                    cout => carry(i + 1)
                );
        end generate g_bit;

        result <= zero_extend(sum_word, W);
    end generate g_two;

    g_reduce : if M >= 3 generate
        constant GROUPS    : natural := M / 3;
        constant LEFTOVERS : natural := M mod 3;
        constant NEXT_M    : natural := 2 * GROUPS + LEFTOVERS;
        constant NEXT_W    : natural := min_nat(IN_W + 1, W);
        signal next_vecs   : std_logic_vector(NEXT_W * NEXT_M - 1 downto 0);
    begin

        g_triple : for i in 0 to GROUPS - 1 generate
            signal sum_word   : std_logic_vector(IN_W - 1 downto 0);
            signal carry_word : std_logic_vector(IN_W - 1 downto 0);
        begin
            compressor : entity cells.csa_wide
                generic map (N => IN_W, DELAY => DELAY)
                port map (
                    x => in_vecs((3 * i + 1) * IN_W - 1 downto (3 * i) * IN_W),
                    y => in_vecs((3 * i + 2) * IN_W - 1 downto (3 * i + 1) * IN_W),
                    z => in_vecs((3 * i + 3) * IN_W - 1 downto (3 * i + 2) * IN_W),
                    s => sum_word,
                    c => carry_word
                );

            -- Sum words keep their weight and are zero-extended to NEXT_W.
            next_vecs((i + 1) * NEXT_W - 1 downto i * NEXT_W) <=
                zero_extend(sum_word, NEXT_W);

            -- Carry words are worth one extra bit, so they are shifted left.
            -- Sized (NEXT_W = IN_W + 1)
            g_carry_fits : if NEXT_W > IN_W generate
                next_vecs((GROUPS + LEFTOVERS + i + 1) * NEXT_W - 1
                          downto (GROUPS + LEFTOVERS + i) * NEXT_W) <=
                    zero_extend(carry_word & '0', NEXT_W);
            end generate g_carry_fits;

            g_carry_capped : if NEXT_W = IN_W generate
                next_vecs((GROUPS + LEFTOVERS + i + 1) * NEXT_W - 1
                          downto (GROUPS + LEFTOVERS + i) * NEXT_W) <=
                    carry_word(IN_W - 2 downto 0) & '0';
            end generate g_carry_capped;
        end generate g_triple;

        -- Words that do not fill a triple pass into the next level unchanged,
        -- zero-extended to NEXT_W.
        g_leftover : for i in 0 to LEFTOVERS - 1 generate
            next_vecs((GROUPS + i + 1) * NEXT_W - 1
                      downto (GROUPS + i) * NEXT_W) <=
                zero_extend(
                    in_vecs((3 * GROUPS + i + 1) * IN_W - 1
                            downto (3 * GROUPS + i) * IN_W),
                    NEXT_W);
        end generate g_leftover;

        child : entity work.multi_operand_adder_tree
            generic map (IN_W => NEXT_W, W => W, M => NEXT_M, DELAY => DELAY)
            port map (in_vecs => next_vecs, result => result);
    end generate g_reduce;

end architecture structural;


library ieee;
use ieee.std_logic_1164.all;

library util;
use util.util_pkg.all;

-- Unsigned sum of M packed N-bit words. Word k occupies
-- in_vecs((k+1)*N-1 downto k*N). W is derived and should not be overridden.
entity multi_operand_adder is
    generic (
        N     : positive := 8;
        M     : positive := 10;
        DELAY : time     := 0 ns;
        W     : positive := N + clog2(M)
    );
    port (
        in_vecs : in  std_logic_vector(N * M - 1 downto 0);
        result  : out std_logic_vector(W - 1 downto 0)
    );
end entity multi_operand_adder;

architecture structural of multi_operand_adder is
begin

    assert W >= N + clog2(M)
        report "multi_operand_adder: W is too small for the input sum"
        severity failure;

    -- The tree widens each level internally
    tree : entity work.multi_operand_adder_tree
        generic map (IN_W => N, W => W, M => M, DELAY => DELAY)
        port map (in_vecs => in_vecs, result => result);

end architecture structural;
