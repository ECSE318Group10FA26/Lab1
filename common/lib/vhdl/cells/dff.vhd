library ieee;
use ieee.std_logic_1164.all;

-- N-bit D flip-flop with asynchronous clear.
entity dff is
    generic (
        N     : positive := 1; -- register width in bits
        DELAY : time     := 0 ns -- clock-to-q delay
    );
    port (
        clk : in  std_logic;
        clr : in  std_logic; -- asynchronous clear
        d   : in  std_logic_vector(N - 1 downto 0);
        q   : out std_logic_vector(N - 1 downto 0)
    );
end entity dff;

architecture rtl of dff is
begin
    process (clk, clr) is
    begin
        if clr = '1' then
            q <= (others => '0') after DELAY;
        elsif rising_edge(clk) then
            q <= d after DELAY;
        end if;
    end process;
end architecture rtl;
