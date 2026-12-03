library ieee;
use ieee.std_logic_1164.all;

-- Parameterized packed binary-tree multiplexer.
entity mux is
    generic (
        N     : positive := 1; -- data width of each input, in bits
        S     : positive := 1; -- select width: the mux has 2**S inputs
        DELAY : time     := 0 ns
    );
    port (
        d   : in  std_logic_vector((2 ** S) * N - 1 downto 0);
        sel : in  std_logic_vector(S - 1 downto 0);
        y   : out std_logic_vector(N - 1 downto 0)
    );
end entity mux;

architecture structural of mux is
begin

    g_leaf : if S = 1 generate
        -- Base case: y = sel ? d[1] : d[0]
        y <= d(N - 1 downto 0) after DELAY when sel(0) = '0'
             else d(2 * N - 1 downto N) after DELAY;
    end generate g_leaf;

    g_rec : if S > 1 generate
        constant HALF_BITS : positive := (2 ** (S - 1)) * N;
        signal lo_d, hi_d : std_logic_vector(HALF_BITS - 1 downto 0);
        signal lo, hi     : std_logic_vector(N - 1 downto 0);
    begin

        lo_d <= d(HALF_BITS - 1 downto 0);
        hi_d <= d(2 * HALF_BITS - 1 downto HALF_BITS);

        m_lo : entity work.mux
            generic map (N => N, S => S - 1, DELAY => DELAY)
            port map (
                d   => lo_d,
                sel => sel(S - 2 downto 0),
                y   => lo
            );

        m_hi : entity work.mux
            generic map (N => N, S => S - 1, DELAY => DELAY)
            port map (
                d   => hi_d,
                sel => sel(S - 2 downto 0),
                y   => hi
            );

        y <= lo after DELAY when sel(S - 1) = '0' else hi after DELAY;

    end generate g_rec;

end architecture structural;
