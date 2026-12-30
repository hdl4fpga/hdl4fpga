-- Copyright (c) 2015 Miguel Angel Sagreras                                       --
--                                                                                --
-- Permission is hereby granted, free of charge, to any person obtaining a copy   --
-- of this software and associated documentation files (the "Software"), to deal  --
-- in the Software without restriction, including without limitation the rights   --
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell      --
-- copies of the Software, and to permit persons to whom the Software is          --
-- furnished to do so, subject to the following conditions:                       --
--                                                                                --
-- The above copyright notice and this permission notice shall be included in all --
-- copies or substantial portions of the Software.                                --
--                                                                                --
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR     --
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,       --
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE    --
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER         --
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,  --
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE  --
-- SOFTWARE.                                                                      --
--                                                                                --


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library hdl4fpga;
use hdl4fpga.base.all;

entity tb_tostring is
	generic (case_id : natural := 0);
end;

architecture test of tb_tostring is
begin
	process
		variable value    : std_logic_vector(0 to 7) := "10101111";
		variable oddvec   : std_logic_vector(0 to 4) := "10101";
		variable metavec  : std_logic_vector(0 to 7) := "----10X1";
		variable uvalue   : unsigned(0 to 7) := "10101111";
		variable emptyvec : std_logic_vector(0 to -1);
		constant vt_step  : real := 1.0/2.0**16;
	begin
		case case_id is
		when 1 =>
			assert to_string(-7, 1) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when 2 =>
			assert to_string(-2147483648, 10) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when 3 =>
			assert to_string(123, 2, true) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when 4 =>
			assert to_string(value, 10) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when 5 =>
			assert to_string(value, 0) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when 6 =>
			assert ftoa(-100.0, 3) = "" severity failure;
			assert false report "negative test unexpectedly completed" severity failure;
			wait;
		when others =>
		end case;
		-- integer overloads
		assert to_string(0) = " 0"
			report "integer zero conversion failed" severity failure;
		assert to_string(7) = " 7"
			report "integer conversion failed" severity failure;
		assert to_string(-7) = "-7"
			report "negative integer conversion failed" severity failure;
		assert to_string(7, 4, true) = "0007"
			report "zero-padded integer conversion failed" severity failure;
		assert to_string(-7, 4, true) = "-007"
			report "zero-padded negative integer conversion failed" severity failure;
		assert to_string(7, 4, false) = "   7"
			report "space-padded integer conversion failed" severity failure;
		assert to_string(-7, 4, false) = "  -7"
			report "space-padded negative integer conversion failed" severity failure;
		assert to_string(-123, 4, true) = "-123"
			report "exact-width negative integer conversion failed" severity failure;
		assert to_string(2147483647) = " 2147483647"
			report "integer max conversion failed" severity failure;
		assert to_string(-2147483648) = "-2147483648"
			report "integer min conversion failed" severity failure;

		-- std_logic_vector / unsigned overloads
		assert to_string(value, 2) = "10101111"
			report "binary vector conversion failed" severity failure;
		assert to_string(value, 4) = "2233"
			report "base-4 vector conversion failed" severity failure;
		assert to_string(value, 8) = "257"
			report "octal vector conversion failed" severity failure;
		assert to_string(value, 16) = "af"
			report "hexadecimal vector conversion failed" severity failure;
		assert to_string(uvalue, 16) = "af"
			report "unsigned hex conversion failed" severity failure;
		assert to_string(oddvec, 16) = "15"
			report "non-multiple width hex conversion failed" severity failure;
		assert to_string(metavec, 16) = "-X"
			report "metavalue hex conversion failed" severity failure;
		assert to_string(metavec, 2) = "----10X1"
			report "metavalue binary conversion failed" severity failure;
		assert to_string(emptyvec, 16) = ""
			report "empty vector conversion failed" severity failure;
		assert to_hex(value) = "AF"
			report "to_hex conversion failed" severity failure;
		assert to_hex(std_logic_vector'(x"0123456789ABCDEF")) = "0123456789ABCDEF"
			report "to_hex full alphabet conversion failed" severity failure;

		-- real / ftoa overloads
		assert ftoa(0.0, 15) = "0.0000000000000"
			report "ftoa(0.0) failed" severity failure;
		assert ftoa(1.0, 15) = "1.0000000000000"
			report "ftoa(1.0) failed" severity failure;
		assert ftoa(-1.0, 15) = "-1.000000000000"
			report "ftoa(-1.0) failed" severity failure;
		assert ftoa(100.0, 10) = "100.000000"
			report "ftoa(100.0, 10) failed" severity failure;
		assert ftoa(9.999, 4) = "10.0"
			report "ftoa rounding carry failed" severity failure;
		assert to_string(0.0) = "0.0000000000000"
			report "to_string(0.0) failed" severity failure;
		assert to_string(1.0) = "1.0000000000000"
			report "to_string(1.0) failed" severity failure;
		assert to_string(-1.0) = "-1.000000000000"
			report "to_string(-1.0) failed" severity failure;
		assert to_string(vt_step) = "1.52587890625e-5"
			report "to_string(vt_step) failed" severity failure;
		assert to_string(-2.5e20) = "-2.50000000000e20"
			report "to_string(-2.5e20) failed" severity failure;

		-- boolean, std_logic, and character overloads
		assert to_string(true) = "TRUE"
			report "boolean true conversion failed" severity failure;
		assert to_string(false) = "FALSE"
			report "boolean false conversion failed" severity failure;
		assert to_string(std_logic'('U')) = "'U'"
			report "std_logic U conversion failed" severity failure;
		assert to_string(std_logic'('X')) = "'X'"
			report "std_logic X conversion failed" severity failure;
		assert to_string(std_logic'('0')) = "'0'"
			report "std_logic 0 conversion failed" severity failure;
		assert to_string(std_logic'('1')) = "'1'"
			report "std_logic 1 conversion failed" severity failure;
		assert to_string(std_logic'('Z')) = "'Z'"
			report "std_logic Z conversion failed" severity failure;
		assert to_string(std_logic'('W')) = "'W'"
			report "std_logic W conversion failed" severity failure;
		assert to_string(std_logic'('L')) = "'L'"
			report "std_logic L conversion failed" severity failure;
		assert to_string(std_logic'('H')) = "'H'"
			report "std_logic H conversion failed" severity failure;
		assert to_string(std_logic'('-')) = "'-'"
			report "std_logic - conversion failed" severity failure;
		assert to_string(LF) = "lf"
			report "control-character conversion failed" severity failure;
		assert to_string('A') = "'A'"
			report "printable-character conversion failed" severity failure;
		assert to_string(character'val(39)) = "''''"
			report "apostrophe conversion failed" severity failure;

		report "tb_tostring: all checks passed" severity note;
		wait;
	end process;
end;
