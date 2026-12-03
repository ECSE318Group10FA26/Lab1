library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

-- Primary configuration: 8-bit word address, 3-bit index (8 cache lines),
-- 5-bit tag, 32-bit words. Main memory is cleared to zero by the global clear,
-- so the required read sequence starts cold and returns zero on every miss.
entity direct_mapped_cache_tb is
end entity direct_mapped_cache_tb;

architecture tb of direct_mapped_cache_tb is
    constant DATA_WIDTH   : positive := 32;
    constant ADDR_WIDTH   : positive := 8;
    constant INDEX_WIDTH  : positive := 3;
    constant WAIT_STATES  : positive := 4;
    constant DELAY        : time     := 1 ns;
    constant CLOCK_PERIOD : time     := 100 ns;

    constant HIGH_Z : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => 'Z');
    constant ZERO   : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');

    signal clk   : std_logic := '0';
    signal reset : std_logic := '1';

    signal Paddress : std_logic_vector(ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal Pdata    : std_logic_vector(DATA_WIDTH - 1 downto 0) := HIGH_Z;
    signal Pstrobe  : std_logic := '0';
    signal Pready   : std_logic;
    signal Prw      : std_logic := '1';

    signal Sysaddress : std_logic_vector(ADDR_WIDTH - 1 downto 0);
    signal Sysstrobe  : std_logic;
    signal Sysrw      : std_logic;
    signal Sysdata    : std_logic_vector(DATA_WIDTH - 1 downto 0);
begin

    clk <= not clk after CLOCK_PERIOD / 2;

    dut : entity work.direct_mapped_cache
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
            Sysdata    => Sysdata
        );

    memory : entity work.main_memory
        generic map (
            DATA_WIDTH => DATA_WIDTH,
            ADDR_WIDTH => ADDR_WIDTH,
            DELAY      => DELAY
        )
        port map (
            clr        => reset,
            Sysaddress => Sysaddress,
            Sysstrobe  => Sysstrobe,
            Sysrw      => Sysrw,
            Sysdata    => Sysdata
        );

    stimulus : process is
        variable errors : natural := 0;

        procedure fail(message : string) is
        begin
            errors := errors + 1;
            report "FAIL: " & message severity error;
        end procedure fail;

        procedure check_bus_released(test_name : string) is
        begin
            if Sysstrobe /= '0' then
                fail(test_name & ": Sysstrobe did not deassert");
            end if;
            if Sysdata /= HIGH_Z then
                fail(test_name & ": Sysdata is not high impedance after the transaction");
            end if;
        end procedure check_bus_released;

        -- One request for both reads and writes. For a read, data is the
        -- expected value; for a write, data is the value driven on Pdata.
        -- expect_hit is meaningful only for reads.
        procedure run_request(
            constant address : in natural;
            constant data : in std_logic_vector(DATA_WIDTH - 1 downto 0);
            constant is_write : in boolean;
            constant expect_hit : in boolean;
            constant test_name : in string
        ) is
            variable cycles          : natural := 0;
            variable expected_cycles : natural;
            variable saw_bus         : boolean := false;
            variable completed       : boolean := false;
            variable address_slv     : std_logic_vector(ADDR_WIDTH - 1 downto 0);
        begin
            address_slv := std_logic_vector(to_unsigned(address, ADDR_WIDTH));

            wait until falling_edge(clk);
            if Pready /= '0' then
                fail(test_name & ": Pready was high before the request");
            end if;
            Paddress <= address_slv;
            Pstrobe  <= '1';
            if is_write then
                Prw   <= '0';
                Pdata <= data;
            else
                Prw   <= '1';
                Pdata <= HIGH_Z;
            end if;
            wait until rising_edge(clk); -- request acceptance edge

            while not completed loop
                wait until falling_edge(clk);
                cycles := cycles + 1;

                if Sysstrobe = '1' then
                    saw_bus := true;
                    if Sysaddress /= address_slv then
                        fail(test_name & ": wrong system address " & to_hstring(Sysaddress));
                    end if;
                    if is_write then
                        if Sysrw /= '0' then
                            fail(test_name & ": system transaction was not a write");
                        end if;
                        if Sysdata /= data then
                            fail(test_name & ": cache drove " & to_hstring(Sysdata)
                                & " instead of write data " & to_hstring(data));
                        end if;
                    else
                        if Sysrw /= '1' then
                            fail(test_name & ": system transaction was not a read");
                        end if;
                        if Sysdata /= data then
                            fail(test_name & ": memory drove " & to_hstring(Sysdata)
                                & ", expected " & to_hstring(data));
                        end if;
                        if Pdata /= HIGH_Z then
                            fail(test_name & ": cache drove Pdata before read completion");
                        end if;
                    end if;
                    if Pready /= '0' then
                        fail(test_name & ": Pready overlapped an active bus transaction");
                    end if;
                elsif not completed then
                    if is_write and Pready = '0' and cycles <= WAIT_STATES then
                        fail(test_name & ": system write strobe was not held for all wait states");
                    end if;
                end if;

                if Pready = '1' then
                    completed := true;
                    if not is_write then
                        if Pdata /= data then
                            fail(test_name & ": read returned " & to_hstring(Pdata)
                                & ", expected " & to_hstring(data));
                        end if;
                    end if;
                    check_bus_released(test_name);
                elsif cycles > WAIT_STATES + 1 then
                    completed := true;
                    fail(test_name & ": timed out waiting for Pready");
                end if;
            end loop;

            if is_write then
                expected_cycles := WAIT_STATES + 1;
                if not saw_bus then
                    fail(test_name & ": write-through request generated no system transaction");
                end if;
            elsif expect_hit then
                expected_cycles := 1;
                if saw_bus then
                    fail(test_name & ": expected a cache HIT but observed a bus transaction");
                end if;
            else
                expected_cycles := WAIT_STATES + 1;
                if not saw_bus then
                    fail(test_name & ": expected a cache MISS but no bus transaction occurred");
                end if;
            end if;

            if cycles /= expected_cycles then
                fail(test_name & ": Pready arrived after " & integer'image(cycles)
                    & " clocks; expected " & integer'image(expected_cycles));
            end if;

            Pstrobe <= '0';
            Prw     <= '1';
            Pdata   <= HIGH_Z;
            wait until falling_edge(clk);
            if Pready /= '0' then
                fail(test_name & ": Pready was not a single-clock acknowledgement");
            end if;
            if Pdata /= HIGH_Z then
                fail(test_name & ": processor data bus was not released");
            end if;
            check_bus_released(test_name & " release");

            if is_write then
                report test_name & ": write-through data=" & to_hstring(data)
                    & ", response clocks=" & integer'image(cycles) severity note;
            elsif expect_hit then
                report test_name & ": HIT, data=" & to_hstring(data)
                    & ", response clocks=" & integer'image(cycles) severity note;
            else
                report test_name & ": MISS, data=" & to_hstring(data)
                    & ", response clocks=" & integer'image(cycles) severity note;
            end if;
        end procedure run_request;

        type natural_array is array (natural range <>) of natural;
        type boolean_array is array (natural range <>) of boolean;
        constant READ_ADDRESSES : natural_array(0 to 7) := (
            16#12#, 16#45#, 16#76#, 16#66#,
            16#76#, 16#59#, 16#45#, 16#12#);
        -- 8 lines, 5-bit tag: 0x66 evicts 0x76 (both index 6), so the second
        -- 0x76 access is a miss. The final two accesses hit.
        constant READ_HITS : boolean_array(0 to 7) := (
            false, false, false, false, false, false, true, true);
    begin
        -- Global asynchronous clear: cache line store and main memory.
        wait until falling_edge(clk);
        wait until falling_edge(clk);
        reset <= '0';

        report "Required reads: MISS,MISS,MISS,MISS,MISS,MISS,HIT,HIT" severity note;
        for i in READ_ADDRESSES'range loop
            run_request(
                READ_ADDRESSES(i),
                ZERO,
                false,
                READ_HITS(i),
                "required read " & integer'image(i + 1));
        end loop;

        run_request(16#12#, x"5AAB1AAB", true, false, "write");
        run_request(16#12#, x"5AAB1AAB", false, true, "cache updated by write");
        run_request(16#2A#, ZERO, false, false, "tag eviction after write");
        run_request(16#12#, x"5AAB1AAB", false, false, "main memory retained write");

        run_request(16#59#, x"CAB0005E", true, false, "unused-line write");
        run_request(16#59#, x"CAB0005E", false, true, "write allocated cache line");
        run_request(16#71#, ZERO, false, false, "tag eviction after allocated write");
        run_request(16#59#, x"CAB0005E", false, false, "main memory retained allocated write");

        wait until falling_edge(clk);
        wait until falling_edge(clk);
        check_bus_released("idle bus");
        if Pready /= '0' or Pstrobe /= '0' then
            fail("processor handshake did not return to idle");
        end if;

        if errors = 0 then
            report "ALL TESTS PASSED: 14 reads, 2 writes, timing, write-through, and bus release"
                severity note;
        else
            report integer'image(errors) & " cache tests FAILED" severity failure;
        end if;

        stop;
        wait;
    end process stimulus;

    watchdog : process is
    begin
        wait for 100 us;
        report "FAIL: testbench watchdog expired" severity failure;
    end process watchdog;

end architecture tb;
