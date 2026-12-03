library ieee;
use ieee.std_logic_1164.all;

-- 2**A-word by N-bit structural RAM.
--
-- Storage is 2**A N-bit DFF cells. The write address and write enable are
-- decoded into one-hot per-word clock lines, so a word latches the shared
-- wdata bus when its own decoded line rises. Reads are asynchronous through
-- a packed binary-tree mux. clr asynchronously clears every word to zero
--
-- Depends: dff, demux, mux. Compiled into logical library "cells".
entity ram is
    generic (
        N     : positive := 8; -- word width in bits
        A     : positive := 4; -- address width: the RAM has 2**A words
        DELAY : time     := 0 ns
    );
    port (
        clr   : in  std_logic;
        we    : in  std_logic;
        waddr : in  std_logic_vector(A - 1 downto 0);
        wdata : in  std_logic_vector(N - 1 downto 0);
        raddr : in  std_logic_vector(A - 1 downto 0);
        rdata : out std_logic_vector(N - 1 downto 0)
    );
end entity ram;

architecture structural of ram is
    constant DEPTH : positive := 2 ** A;

    signal we_vec   : std_logic_vector(0 downto 0);
    signal word_clk : std_logic_vector(DEPTH - 1 downto 0);
    -- Every word packed for the read mux: word i = words(i*N + N - 1 downto i*N)
    signal words    : std_logic_vector(DEPTH * N - 1 downto 0);
begin

    we_vec(0) <= we;

    write_decode : entity work.demux
        generic map (N => 1, S => A, DELAY => DELAY)
        port map (
            d   => we_vec,
            sel => waddr,
            y   => word_clk
        );

    g_word : for i in 0 to DEPTH - 1 generate
        cell : entity work.dff
            generic map (N => N, DELAY => DELAY)
            port map (
                clk => word_clk(i),
                clr => clr,
                d   => wdata,
                q   => words((i + 1) * N - 1 downto i * N)
            );
    end generate g_word;

    read_mux : entity work.mux
        generic map (N => N, S => A, DELAY => DELAY)
        port map (
            d   => words,
            sel => raddr,
            y   => rdata
        );

end architecture structural;
