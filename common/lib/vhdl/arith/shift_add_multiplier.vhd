library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library util;
use util.util_pkg.all;
library cells;

-- Sequential shift-add unsigned multiplier
--
-- B holds the multiplicand, A is loaded with the multiplier, and P and
-- the carry-out flip-flop start at 0. {carry-out, P, A}
entity shift_add_multiplier is
    generic (
        N     : positive := 4;   -- operand width in bits
        DELAY : time     := 0 ns -- cell delay
    );
    port (
        clk          : in  std_logic;
        clear        : in  std_logic; -- synchronous clear
        start        : in  std_logic; -- load operands and run
        multiplicand : in  std_logic_vector(N - 1 downto 0);     -- B
        multiplier   : in  std_logic_vector(N - 1 downto 0);     -- A
        product      : out std_logic_vector(2 * N - 1 downto 0); -- {P, A}
        done         : out std_logic
    );
end entity shift_add_multiplier;

architecture structural of shift_add_multiplier is

    constant CW : positive := maximum(1, clog2(N));

    type state_t is (S_IDLE, S_ITER);
    signal state  : state_t;
    signal cnt    : unsigned(CW - 1 downto 0);
    signal done_q : std_logic;
    signal load   : std_logic;
    signal iter   : std_logic;

    -- Figure registers and their next-state inputs.
    signal c_q, c_d : std_logic;
    signal p_q, p_d : std_logic_vector(N - 1 downto 0);
    signal a_q, a_d : std_logic_vector(N - 1 downto 0);
    signal b_q, b_d : std_logic_vector(N - 1 downto 0);

    -- Combinational partial-product row and carry-propagate adder.
    signal b_masked : std_logic_vector(N - 1 downto 0);
    signal add_c    : std_logic_vector(N downto 0);
    signal add_sum  : std_logic_vector(N - 1 downto 0);

begin

    load <= '1' when state = S_IDLE and start = '1' else '0';
    iter <= '1' when state = S_ITER else '0';

    -- Controller: one load cycle followed by N shift-add iterations.
    control : process (clk) is
    begin
        if rising_edge(clk) then
            if clear = '1' then
                state  <= S_IDLE;
                cnt    <= (others => '0');
                done_q <= '0';
            else
                case state is
                    when S_IDLE =>
                        if start = '1' then
                            cnt    <= to_unsigned(N - 1, CW);
                            done_q <= '0';
                            state  <= S_ITER;
                        end if;

                    when S_ITER =>
                        if cnt = 0 then
                            state  <= S_IDLE;
                            done_q <= '1';
                        else
                            cnt <= cnt - 1;
                        end if;
                end case;
            end if;
        end if;
    end process control;

    -- Every bit of B is ANDed with the multiplier bit about to be shifted out.
    g_mask : for i in 0 to N - 1 generate
        b_masked(i) <= b_q(i) and a_q(0) after DELAY;
    end generate g_mask;

    -- N-bit structural adder: P + (B AND A(0)).
    add_c(0) <= '0';
    g_adder : for i in 0 to N - 1 generate
        fa : entity cells.full_adder
            generic map (DELAY => DELAY)
            port map (
                a    => p_q(i),
                b    => b_masked(i),
                cin  => add_c(i),
                sum  => add_sum(i),
                cout => add_c(i + 1)
            );
    end generate g_adder;

    -- Register input muxes. During an iteration, the adder's N+1-bit
    -- result is shifted into {P, A}; sum(0) enters A's most-significant bit.
    c_d <= '0'        when load = '1' else
           add_c(N)   when iter = '1' else
           c_q;
    p_d <= (others => '0')                    when load = '1' else
           add_c(N) & add_sum(N - 1 downto 1) when iter = '1' else
           p_q;
    a_d <= multiplier                         when load = '1' else
           add_sum(0) & a_q(N - 1 downto 1)   when iter = '1' else
           a_q;
    b_d <= multiplicand when load = '1' else b_q;

    reg_c : entity cells.dff_sc
        generic map (N => 1, DELAY => DELAY)
        port map (
            clk   => clk,
            clear => clear,
            d(0)  => c_d,
            q(0)  => c_q
        );

    reg_p : entity cells.dff_sc
        generic map (N => N, DELAY => DELAY)
        port map (clk => clk, clear => clear, d => p_d, q => p_q);

    reg_a : entity cells.dff_sc
        generic map (N => N, DELAY => DELAY)
        port map (clk => clk, clear => clear, d => a_d, q => a_q);

    reg_b : entity cells.dff_sc
        generic map (N => N, DELAY => DELAY)
        port map (clk => clk, clear => clear, d => b_d, q => b_q);

    product <= p_q & a_q;
    done    <= done_q;

end architecture structural;
