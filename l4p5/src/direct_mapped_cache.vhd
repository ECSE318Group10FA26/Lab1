library ieee;
use ieee.std_logic_1164.all;

-- Structural top for the cache.
entity direct_mapped_cache is
    generic (
        DATA_WIDTH  : positive := 32;
        ADDR_WIDTH  : positive := 8;
        INDEX_WIDTH : positive := 3;
        WAIT_STATES : positive := 4;
        DELAY       : time     := 1 ns
    );
    port (
        clk        : in    std_logic;
        reset      : in    std_logic;
        Paddress   : in    std_logic_vector(ADDR_WIDTH - 1 downto 0);
        Pdata      : inout std_logic_vector(DATA_WIDTH - 1 downto 0);
        Pstrobe    : in    std_logic;
        Pready     : out   std_logic;
        Prw        : in    std_logic; -- 1: read, 0: write
        Sysaddress : out   std_logic_vector(ADDR_WIDTH - 1 downto 0);
        Sysstrobe  : out   std_logic;
        Sysrw      : out   std_logic; -- 1: read, 0: write
        Sysdata    : inout std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity direct_mapped_cache;

architecture structural of direct_mapped_cache is
    constant TAG_WIDTH : positive := ADDR_WIDTH - INDEX_WIDTH;

    signal cache_write_enable : std_logic;
    signal cache_write_index  : std_logic_vector(INDEX_WIDTH - 1 downto 0);
    signal cache_write_data   : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal cache_write_tag    : std_logic_vector(TAG_WIDTH - 1 downto 0);
    signal cache_read_index   : std_logic_vector(INDEX_WIDTH - 1 downto 0);
    signal cache_read_data    : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal cache_read_tag     : std_logic_vector(TAG_WIDTH - 1 downto 0);
    signal cache_read_valid   : std_logic;
begin

    assert ADDR_WIDTH > INDEX_WIDTH
        report "Address must contain at least one tag bit" severity failure;

    cache : entity work.cache_ram
        generic map (
            DATA_WIDTH  => DATA_WIDTH,
            TAG_WIDTH   => TAG_WIDTH,
            INDEX_WIDTH => INDEX_WIDTH,
            DELAY       => DELAY
        )
        port map (
            clr          => reset,
            write_enable => cache_write_enable,
            write_index  => cache_write_index,
            write_data   => cache_write_data,
            write_tag    => cache_write_tag,
            read_index   => cache_read_index,
            read_data    => cache_read_data,
            read_tag     => cache_read_tag,
            read_valid   => cache_read_valid
        );

    controller : entity work.cache_controller
        generic map (
            DATA_WIDTH  => DATA_WIDTH,
            ADDR_WIDTH  => ADDR_WIDTH,
            INDEX_WIDTH => INDEX_WIDTH,
            WAIT_STATES => WAIT_STATES,
            DELAY       => DELAY
        )
        port map (
            clk        => clk,
            reset      => reset,
            Paddress   => Paddress,
            Pdata      => Pdata,
            Pstrobe    => Pstrobe,
            Pready     => Pready,
            Prw        => Prw,
            Sysaddress => Sysaddress,
            Sysstrobe  => Sysstrobe,
            Sysrw      => Sysrw,
            Sysdata    => Sysdata,

            cache_write_enable => cache_write_enable,
            cache_write_index  => cache_write_index,
            cache_write_data   => cache_write_data,
            cache_write_tag    => cache_write_tag,
            cache_read_index   => cache_read_index,
            cache_read_data    => cache_read_data,
            cache_read_tag     => cache_read_tag,
            cache_read_valid   => cache_read_valid
        );

end architecture structural;
