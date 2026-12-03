library ieee;
use ieee.std_logic_1164.all;

library cells;

-- Word-addressed main memory on the system bus. The bus address is a word
-- address; a word is fetched or written as a whole.
--
-- A global clear zeroes the whole memory
entity main_memory is
    generic (
        DATA_WIDTH : positive := 32;
        ADDR_WIDTH : positive := 8;
        DELAY      : time     := 1 ns
    );
    port (
        clr        : in    std_logic;
        Sysaddress : in    std_logic_vector(ADDR_WIDTH - 1 downto 0);
        Sysstrobe  : in    std_logic;
        Sysrw      : in    std_logic; -- 1: read, 0: write
        Sysdata    : inout std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity main_memory;

architecture structural of main_memory is
    signal read_data    : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal write_enable : std_logic;
begin

    write_enable <= Sysstrobe and not Sysrw;

    store : entity cells.ram
        generic map (
            N     => DATA_WIDTH,
            A     => ADDR_WIDTH,
            DELAY => DELAY
        )
        port map (
            clr   => clr,
            we    => write_enable,
            waddr => Sysaddress,
            wdata => Sysdata,
            raddr => Sysaddress,
            rdata => read_data
        );

    Sysdata <= read_data when Sysstrobe = '1' and Sysrw = '1'
               else (others => 'Z');

end architecture structural;
