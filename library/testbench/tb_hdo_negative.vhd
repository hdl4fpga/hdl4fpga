library ieee;
use ieee.std_logic_1164.all;
library hdl4fpga;
use hdl4fpga.hdo.all;

entity tb_hdo_negative is
 generic (case_id : natural := 0);
end;

architecture negative of tb_hdo_negative is
begin
 process
  variable value : integer;
 begin
  case case_id is
  when 1 =>
   -- Mismatched closing delimiter: expected simulator assertion failure.
   value := "{items:[1,2}"**".items[0]";
  when 2 =>
   -- Unterminated quoted value: expected simulator assertion failure.
   value := "{text:'unterminated}"**".text";
  when 3 =>
   -- Invalid hexadecimal digit: expected simulator assertion failure.
   value := "{value:0x1g}"**".value";
  when 4 =>
   -- Out-of-range array index: expected bounds/assertion failure.
   value := "{items:[1]}"**".items[4]";
  when others =>
   assert false
    report "Select case_id 1..4 for a negative HDO test"
    severity failure;
  end case;
  assert false report "negative test unexpectedly completed" severity failure;
  wait;
 end process;
end;
