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
  variable rvalue : real;
  variable bits : std_logic_vector(0 to 0);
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
  when 5 =>
   -- Unterminated nested container: expected simulator assertion failure.
   value := "{items:[1,2"**".items[0]";
  when 6 =>
   -- Nesting depth 33 exceeds parse_value 32-level stack: expected assertion failure.
   value := "{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{v:33}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}"**".v";
  when 7 =>
   -- Invalid binary digit: expected simulator assertion failure.
   value := "{value:0b102}"**".value";
  when 8 =>
   -- Empty bracket path domain: expected simulator assertion failure.
   value := "{items:[1]}"**".items[]";
  when 9 =>
   -- Mismatched closing delimiter inside path: expected simulator assertion failure.
   value := "{items:[1]}"**".items[0}";
  when 10 =>
   -- Unterminated quoted key in path: expected simulator assertion failure.
   value := "{a:1}"**".'unterminated";
  when 11 =>
   -- Invalid character in real literal: expected simulator assertion failure.
   rvalue := "{ratio:1.2x}"**".ratio";
  when 12 =>
   -- Empty string passed to to_stdlogicvector(): expected simulator assertion failure.
   bits := to_stdlogicvector(string'(""));
  when 13 =>
   -- Missing object key for integer lookup without default: expected assertion failure.
   value := "{a:1}"**".missing";
  when 14 =>
   -- Invalid digit in to_stdlogicvector(): expected assertion failure.
   bits := to_stdlogicvector(string'("0b2"));
  when 15 =>
   -- Invalid character in to_real() exponent: expected assertion failure.
   rvalue := "{ratio:1e2x}"**".ratio";
  when 16 =>
   -- Missing exponent in to_real(): expected assertion failure.
   rvalue := "{ratio:1e}"**".ratio";
  when 17 =>
   -- Unclosed bracket path token at EOF: expected assertion failure.
   value := "{items:[1]}"**".items[0";
  when 18 =>
   -- Invalid hex digit 'g' in direct base-16 lookup: expected assertion failure.
   bits := to_stdlogicvector(string'("0x1g"));
  when 19 =>
   -- Lowercase 'z' is invalid in base-16 lookup (unlike meta 'Z'): expected assertion failure.
   bits := to_stdlogicvector(string'("0xz"));
  when 20 =>
   -- Lowercase 'x' is invalid in base-2 lookup (unlike meta 'X'): expected assertion failure.
   bits := to_stdlogicvector(string'("0b10_x"));
  when 21 =>
   -- Invalid digit after underscores in single-loop to_bin: expected assertion failure.
   bits := to_stdlogicvector(string'("0x__?"));
  when 22 =>
   -- Missing object key after embedded path hit: expected assertion failure.
   value := hdo'("{a:{b:1}}.a")**".missing";
  when 23 =>
   -- Missing object key after embedded path miss without default: expected assertion failure.
   value := hdo'("{a:1,b:2}.missing")**".y";
  when others =>
   assert false
    report "Select case_id 1..23 for a negative HDO test"
    severity failure;
  end case;
  assert false report "negative test unexpectedly completed" severity failure;
  wait;
 end process;
end;
