library ieee;
use ieee.std_logic_1164.all;

-- Controller for the direct-mapped, write-through cache.
--
-- The request is presented to the cache line store and main memory in
-- parallel
--
-- Write-back and output is muxed on the comparison of the tag in cache
entity cache_controller is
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
        Sysdata    : inout std_logic_vector(DATA_WIDTH - 1 downto 0);

        cache_write_enable : out std_logic;
        cache_write_index  : out std_logic_vector(INDEX_WIDTH - 1 downto 0);
        cache_write_data   : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        cache_write_tag    : out std_logic_vector(
            ADDR_WIDTH - INDEX_WIDTH - 1 downto 0);
        cache_read_index   : out std_logic_vector(INDEX_WIDTH - 1 downto 0);
        cache_read_data    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        cache_read_tag     : in  std_logic_vector(
            ADDR_WIDTH - INDEX_WIDTH - 1 downto 0);
        cache_read_valid   : in  std_logic
    );
end entity cache_controller;

architecture rtl of cache_controller is
    constant TAG_WIDTH : positive := ADDR_WIDTH - INDEX_WIDTH;

    type state_type is (IDLE, XFER, RESP, HOLD);
    signal state : state_type := IDLE;

    signal request_address : std_logic_vector(ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal request_data    : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal request_rw      : std_logic := '1';
    signal request_hit     : std_logic := '0';
    signal response_data   : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal wait_count      : natural range 0 to WAIT_STATES - 1 := 0;

    -- While idle, look up the incoming processor address so the hit is known
    -- on the accepting edge; during a transaction, use the latched address.
    signal lookup_address  : std_logic_vector(ADDR_WIDTH - 1 downto 0);
    signal hit             : std_logic;
    signal read_response   : std_logic_vector(DATA_WIDTH - 1 downto 0);

    signal bus_active      : std_logic;
    signal bus_last        : std_logic;
    signal fill            : std_logic;
    signal write_through   : std_logic;
begin

    assert TAG_WIDTH >= 1
        report "cache_controller: address must contain at least one tag bit"
        severity failure;

    lookup_address <= Paddress when state = IDLE else request_address;

    cache_read_index <= lookup_address(INDEX_WIDTH - 1 downto 0) after DELAY;

    hit <= '1' when cache_read_valid = '1' and
                    cache_read_tag = lookup_address(ADDR_WIDTH - 1 downto INDEX_WIDTH)
           else '0';

    bus_active    <= '1' when state = XFER else '0';
    bus_last      <= '1' when state = XFER and wait_count = WAIT_STATES - 1 else '0';
    fill          <= '1' when bus_last = '1' and request_rw = '1' and
                              request_hit = '0' else '0';
    write_through <= '1' when state = XFER and request_rw = '0' else '0';

    -- Output mux: cache data on a hit, the word returned by main memory on a
    -- miss. A write never drives Pdata (the processor supplies it).
    read_response <= cache_read_data when request_hit = '1' else response_data;

    Pdata <= read_response after DELAY when state = RESP and request_rw = '1'
             else (others => 'Z') after DELAY;

    -- Pready is high for exactly the RESP clock.
    Pready <= '1' after DELAY when state = RESP else '0' after DELAY;

    -- System bus. The same lookup address drives the cache read port and
    -- Sysaddress, so cache and main memory see the same word.
    Sysaddress <= lookup_address after DELAY;
    Sysstrobe  <= bus_active after DELAY;
    Sysrw      <= request_rw after DELAY;
    Sysdata    <= request_data after DELAY when write_through = '1'
                  else (others => 'Z') after DELAY;

    -- Cache write-back: a read miss installs the main-memory word, a write
    -- updates data and tag together with main memory (write-through).
    cache_write_enable <= (fill or write_through) after DELAY;
    cache_write_index  <= request_address(INDEX_WIDTH - 1 downto 0) after DELAY;
    cache_write_tag    <= request_address(ADDR_WIDTH - 1 downto INDEX_WIDTH) after DELAY;
    cache_write_data   <= Sysdata after DELAY when fill = '1'
                          else request_data after DELAY;

    transaction_fsm : process (clk) is
    begin
        if rising_edge(clk) then
            if reset = '1' then
                state           <= IDLE after DELAY;
                request_address <= (others => '0') after DELAY;
                request_data    <= (others => '0') after DELAY;
                request_rw      <= '1' after DELAY;
                request_hit     <= '0' after DELAY;
                response_data   <= (others => '0') after DELAY;
                wait_count      <= 0 after DELAY;
            else
                case state is
                    when IDLE =>
                        if Pstrobe = '1' then
                            request_address <= Paddress after DELAY;
                            request_rw      <= Prw after DELAY;
                            request_hit     <= hit after DELAY;
                            wait_count      <= 0 after DELAY;

                            if Prw = '0' then
                                request_data <= Pdata after DELAY;
                            end if;

                            if Prw = '1' and hit = '1' then
                                state <= RESP after DELAY;
                            else
                                state <= XFER after DELAY;
                            end if;
                        end if;

                    when XFER =>
                        if bus_last = '1' then
                            if request_rw = '1' then
                                response_data <= Sysdata after DELAY;
                            end if;
                            state <= RESP after DELAY;
                        else
                            wait_count <= wait_count + 1 after DELAY;
                        end if;

                    when RESP =>
                        state <= HOLD after DELAY;

                    when HOLD =>
                        if Pstrobe = '0' then
                            state <= IDLE after DELAY;
                        end if;
                end case;
            end if;
        end if;
    end process transaction_fsm;

end architecture rtl;
