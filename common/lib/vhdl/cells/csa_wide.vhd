library ieee;
use ieee.std_logic_1164.all;

-- Wide N-bit carry-save adder (3:2 compressor): per bit,
--   s = x ^ y ^ z ; c = majority(x, y, z)
entity csa_wide is
    generic (
        N     : positive := 1;   -- word width in bits
        DELAY : time     := 0 ns -- gate delay
    );
    port (
        x : in  std_logic_vector(N - 1 downto 0);
        y : in  std_logic_vector(N - 1 downto 0);
        z : in  std_logic_vector(N - 1 downto 0);
        s : out std_logic_vector(N - 1 downto 0); -- sums (same weight)
        c : out std_logic_vector(N - 1 downto 0)  -- carries (one weight up)
    );
end entity csa_wide;

architecture structural of csa_wide is
begin

    g_bit : for i in 0 to N - 1 generate
        fa : entity work.full_adder
            generic map (DELAY => DELAY)
            port map (
                a    => x(i),
                b    => y(i),
                cin  => z(i),
                sum  => s(i),
                cout => c(i)
            );
    end generate g_bit;

end architecture structural;
