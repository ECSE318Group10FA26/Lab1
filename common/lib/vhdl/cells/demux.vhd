library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- one-hot decoder / demultiplexer.
--
-- Output k = d when sel = k, else all zero.
entity demux is
    generic (
        N     : positive := 1; -- data width of the input and of each output
        S     : positive := 1; -- select width: the demux has 2**S outputs
        DELAY : time     := 0 ns
    );
    port (
        d   : in  std_logic_vector(N - 1 downto 0);
        sel : in  std_logic_vector(S - 1 downto 0);
        y   : out std_logic_vector((2 ** S) * N - 1 downto 0)
    );
end entity demux;

architecture rtl of demux is
    constant OUTPUTS : positive := 2 ** S;
begin

    decode : process (all) is
    begin
        for i in 0 to OUTPUTS - 1 loop
            for b in 0 to N - 1 loop
                if sel = std_logic_vector(to_unsigned(i, S)) then
                    y(i * N + b) <= d(b) after DELAY;
                else
                    y(i * N + b) <= '0' after DELAY;
                end if;
            end loop;
        end loop;
    end process decode;

end architecture rtl;
