library ieee;
use ieee.std_logic_1164.all;

library cells;

-- Unsigned parallel (array) multiplier: p = x * y
entity parallel_multiplier is
    generic (
        N     : positive := 4;   -- operand width in bits
        DELAY : time     := 0 ns -- gate delay
    );
    port (
        x : in  std_logic_vector(N - 1 downto 0);    -- multiplicand
        y : in  std_logic_vector(N - 1 downto 0);    -- multiplier
        p : out std_logic_vector(2 * N - 1 downto 0) -- product
    );
end entity parallel_multiplier;

architecture structural of parallel_multiplier is

    -- wires between rows: sums(r)/carries(r) enter row r from the row above.
    type sum_grid is array (0 to N) of std_logic_vector(N downto 0);
    type carry_grid is array (0 to N) of std_logic_vector(N - 1 downto 0);
    signal sums    : sum_grid;
    signal carries : carry_grid;

    signal cpa_c : std_logic_vector(N - 1 downto 0); -- CPA carry chain, rippling right to left

begin

    -- nothing falls into the top row
    sums(0)    <= (others => '0');
    carries(0) <= (others => '0');

    g_rows : for r in 0 to N - 1 generate
        sums(r + 1)(N) <= '0'; -- no sum falls into a row's leftmost cell

        g_cells : for i in 0 to N - 1 generate
            u_csa : entity cells.csa
                generic map (DELAY => DELAY)
                port map (
                    a    => y(i),
                    b    => x(r),
                    sin  => sums(r)(i + 1),
                    cin  => carries(r)(i),
                    sout => sums(r + 1)(i),
                    cout => carries(r + 1)(i)
                );
        end generate g_cells;

        -- the rightmost cell of each row drops a final product bit
        p(r) <= sums(r + 1)(0);
    end generate g_rows;

    -- CPA: ripple-carry row of cas cells
    cpa_c(0) <= '0';

    g_cpa : for j in 0 to N - 2 generate
        u_cpa : entity cells.cas
            generic map (DELAY => DELAY)
            port map (
                a    => sums(N)(j + 1),
                b    => carries(N)(j),
                cin  => cpa_c(j),
                op   => '0',
                s    => p(N + j),
                cout => cpa_c(j + 1)
            );
    end generate g_cpa;

    -- leftmost CPA cell: its a is '0', so its carry-out is always '0'
    u_cpa_last : entity cells.cas
        generic map (DELAY => DELAY)
        port map (
            a    => sums(N)(N),
            b    => carries(N)(N - 1),
            cin  => cpa_c(N - 1),
            op   => '0',
            s    => p(2 * N - 1),
            cout => open
        );

end architecture structural;
