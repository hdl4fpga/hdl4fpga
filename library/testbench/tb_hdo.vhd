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
use hdl4fpga.hdo.all;

architecture tb_hdo of testbench is
	constant document : string :=
		"{outer:{items:[{value:1},{value:2}],gear:2,enabled:true}," &
		"bits:0b1010,hex:0x2a,ratio:3.5}";
	constant square_items : string := "{items:[1,2,3]}";
	constant brace_items  : string := "{items:{1,2,3}}";
	constant keyed_items  : string := "{items:[value:1,2]}";
	constant stress_document : string :=
		"{a:{b:[{c:{d:{e:42}}}]}," &
		"signed:-17,zero:0,flags:0b1010," &
		"keys:{'4':'001','6':'010','14':'110'}," &
		"duplicate:{x:1,x:2},empty:{},large:[0,1,2,3,4,5,6,7]}";
	constant mixed_document : string := "{root:[{v:{n:9}},{v:[8,7]}]}";
begin
	process
		constant item : hdo := document**".outer.items[1]";
		variable bits : std_logic_vector(0 to 3);
		variable keybits : std_logic_vector(0 to 2);
		variable ubits : unsigned(0 to 3);
		variable ubit : std_ulogic;
		variable ivalue : integer;
		variable bvalue : boolean;
		variable rvalue : real;
	begin
		ivalue := document**".outer.items[0].value";
		assert ivalue = 1 report "nested item 0 lookup failed" severity failure;
		ivalue := document**".outer.items[1].value";
		assert ivalue = 2 report "nested item 1 lookup failed" severity failure;
		ivalue := document**".outer.gear";
		assert ivalue = 2 report "nested scalar lookup failed" severity failure;
		bvalue := document**".outer.enabled";
		assert bvalue report "boolean lookup failed" severity failure;

		ivalue := item**".value";
		assert ivalue = 2 report "object-valued lookup failed" severity failure;
		ivalue := document**".hex";
		assert ivalue = 16#2a# report "hexadecimal conversion failed" severity failure;
		rvalue := document**".ratio";
		assert rvalue = 3.5 report "real conversion failed" severity failure;
		bits := document**".bits";
		assert bits = "1010" report "binary conversion failed" severity failure;
		ubits := document**".bits";
		assert ubits = "1010" report "unsigned conversion failed" severity failure;
		ubit := document**".bits";
		assert ubit = '0' report "std_ulogic conversion failed" severity failure;

		ivalue := square_items**".items[0]";
		assert ivalue = 1 report "square index 0 failed" severity failure;
		ivalue := square_items**".items[2]";
		assert ivalue = 3 report "square index 2 failed" severity failure;
		ivalue := brace_items**".items[1]";
		assert ivalue = 2 report "brace index 1 failed" severity failure;
		ivalue := keyed_items**".items.value";
		assert ivalue = 1 report "keyed lookup failed" severity failure;
		ivalue := keyed_items**".items[1]";
		assert ivalue = 2 report "mixed lookup failed" severity failure;

		assert length(square_items) = 1 report "length() failed" severity failure;
		assert escaped("'a\\\\b'") = "a\\b"
			report "escaped() failed" severity failure;

		-- Deep nesting, mixed delimiters, signed values, and zero.
		ivalue := stress_document**".a.b[0].c.d.e";
		assert ivalue = 42 report "deep nesting failed" severity failure;
		ivalue := mixed_document**".root[0].v.n";
		assert ivalue = 9 report "mixed nesting failed" severity failure;
		ivalue := mixed_document**".root[1].v[0]";
		assert ivalue = 8 report "nested array failed" severity failure;
		ivalue := stress_document**".signed";
		assert ivalue = -17 report "signed integer failed" severity failure;
		ivalue := stress_document**".zero";
		assert ivalue = 0 report "zero conversion failed" severity failure;
		ivalue := stress_document**".missing=7";
		assert ivalue = 7 report "default value failed" severity failure;

		-- Quoted numeric keys are distinct from positional indexes.
		keybits := stress_document**".keys.'4'";
		assert keybits = "001" report "quoted key 4 failed" severity failure;
		keybits := stress_document**".keys.'6'";
		assert keybits = "010" report "quoted key 6 failed" severity failure;
		keybits := stress_document**".keys.'14'";
		assert keybits = "110" report "quoted key 14 failed" severity failure;

		-- Duplicate tags resolve consistently, and larger arrays retain order.
		ivalue := stress_document**".duplicate.x";
		assert ivalue = 1 report "duplicate tag resolution failed" severity failure;
		ivalue := stress_document**".large[7]";
		assert ivalue = 7 report "large array boundary failed" severity failure;
		assert length(stress_document) = 8 report "stress object length failed" severity failure;

		report "tb_hdo: all checks passed" severity note;
		wait;
	end process;
end tb_hdo;
