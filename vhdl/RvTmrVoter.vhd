library ieee;
use ieee.std_logic_1164.all;

-- Parameterized VHDL-2008 TMR majority voter with fault-flag output for safety lockstep.
entity RvTmrVoter is
  generic (
    DATA_W : positive := 64
  );
  port (
    a_i     : in  std_logic_vector(DATA_W - 1 downto 0);
    b_i     : in  std_logic_vector(DATA_W - 1 downto 0);
    c_i     : in  std_logic_vector(DATA_W - 1 downto 0);
    voted_o : out std_logic_vector(DATA_W - 1 downto 0);
    fault_o : out std_logic
  );
end entity RvTmrVoter;

architecture rtl of RvTmrVoter is
  signal maj : std_logic_vector(DATA_W - 1 downto 0);
begin
  maj <= (a_i and b_i) or (b_i and c_i) or (a_i and c_i);
  voted_o <= maj;
  fault_o <= '1' when (a_i /= b_i) or (b_i /= c_i) else '0';
end architecture rtl;
