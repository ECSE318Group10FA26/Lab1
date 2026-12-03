library ieee;
use ieee.std_logic_1164.all;

library cells;

-- Combined cache line store: 2**INDEX_WIDTH lines, each {valid, tag, data}.
--
-- A global clear zeroes every line, which invalidates the cache because the
-- valid bit is stored in the top bit of each word.
entity cache_ram is
    generic (
        DATA_WIDTH  : positive := 32;
        TAG_WIDTH   : positive := 5;
        INDEX_WIDTH : positive := 3;
        DELAY       : time     := 1 ns
    );
    port (
        clr          : in  std_logic;
        write_enable : in  std_logic;
        write_index  : in  std_logic_vector(INDEX_WIDTH - 1 downto 0);
        write_data   : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        write_tag    : in  std_logic_vector(TAG_WIDTH - 1 downto 0);
        read_index   : in  std_logic_vector(INDEX_WIDTH - 1 downto 0);
        read_data    : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        read_tag     : out std_logic_vector(TAG_WIDTH - 1 downto 0);
        read_valid   : out std_logic
    );
end entity cache_ram;

architecture structural of cache_ram is
    constant LINE_WIDTH : positive := DATA_WIDTH + TAG_WIDTH + 1;

    -- Layout: {valid, tag, data}
    signal write_word : std_logic_vector(LINE_WIDTH - 1 downto 0);
    signal read_word  : std_logic_vector(LINE_WIDTH - 1 downto 0);
begin

    write_word <= '1' & write_tag & write_data;

    store : entity cells.ram
        generic map (
            N     => LINE_WIDTH,
            A     => INDEX_WIDTH,
            DELAY => DELAY
        )
        port map (
            clr   => clr,
            we    => write_enable,
            waddr => write_index,
            wdata => write_word,
            raddr => read_index,
            rdata => read_word
        );

    read_data  <= read_word(DATA_WIDTH - 1 downto 0);
    read_tag   <= read_word(DATA_WIDTH + TAG_WIDTH - 1 downto DATA_WIDTH);
    read_valid <= read_word(LINE_WIDTH - 1);

end architecture structural;
