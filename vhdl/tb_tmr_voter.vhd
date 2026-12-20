library ieee;
use ieee.std_logic_1164.all;

entity tb_tmr_voter is
end entity tb_tmr_voter;

architecture sim of tb_tmr_voter is
  signal a, b, c, v : std_logic_vector(63 downto 0) := (others => '0');
  signal f : std_logic;
begin
  dut: entity work.RvTmrVoter
    generic map (DATA_W => 64)
    port map (a_i => a, b_i => b, c_i => c, voted_o => v, fault_o => f);

  stim: process
  begin
    a <= x"123456789ABCDEF0"; b <= x"123456789ABCDEF0"; c <= x"123456789ABCDEF0";
    wait for 10 ns;
    assert v = x"123456789ABCDEF0" and f = '0' report "FAIL clean vote" severity failure;

    b <= x"123456789ABCDEFF"; -- single-lane upset
    wait for 10 ns;
    assert v = x"123456789ABCDEF0" and f = '1' report "FAIL faulted vote" severity failure;

    report "PASS RvTmrVoter VHDL-2008 majority vote and fault flag verified";
    wait;
  end process;
end architecture sim;
