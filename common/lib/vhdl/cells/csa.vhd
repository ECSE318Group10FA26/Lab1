library ieee;
use ieee.std_logic_1164.all;

-- CSA: carry-save adder cell of an unsigned array multiplier
--   pp = a & b ;  {cout, sout} = pp + sin + cin
entity csa is
    generic (
        DELAY : time := 0 ns -- gate delay
    );
    port (
        a    : in  std_logic; -- multiplier bit (from the diagonals)
        b    : in  std_logic; -- multiplicand bit (from the horizontal lines)
        sin  : in  std_logic; -- sum in, from the cell above (same weight)
        cin  : in  std_logic; -- saved carry in, from the row above (one weight down)
        sout : out std_logic; -- sum out, down to the next row (same weight)
        cout : out std_logic  -- carry out, saved down-left into the next row (one weight up)
    );
end entity csa;

architecture structural of csa is
    signal pp : std_logic; -- a & b (partial-product bit)
begin
    pp <= a and b after DELAY;

    -- op = '0': always add
    add : entity work.cas
        generic map (DELAY => DELAY)
        port map (
            a    => sin,
            b    => pp,
            cin  => cin,
            op   => '0',
            s    => sout,
            cout => cout
        );
end architecture structural;
