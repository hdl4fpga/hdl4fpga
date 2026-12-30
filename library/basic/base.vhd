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

package base is

	type natural_vector is array (natural range <>) of natural;
	type integer_vector is array (natural range <>) of integer;
	type real_vector    is array (natural range <>) of real;
	type time_vector    is array (natural range <>) of time;

	function signed_num_bits (arg: integer) return natural;
	function unsigned_num_bits (arg: natural) return natural;

	subtype integer64 is time;
	type integer64_vector is array (natural range <>) of integer64;

	-------------
	-- string --
	-------------

	subtype ascii is std_logic_vector(8-1 downto 0);

	function toupper(
		constant char : character)
		return character;

	function tolower(
		constant char : character)
		return character;

	function rotate_left (
		constant arg1 : string;
		constant arg2 : natural)
		return string;

	function shift_right (
		constant arg1 : string;
		constant arg2 : natural)
		return string;

	function ftoa (
		constant num     : real;
		constant ndigits : natural)
		return string;

	function to_bcd (
		constant arg : string)
		return std_logic_vector;

	function to_hex(
		constant arg : std_logic_vector)
		return string;

	function to_ascii(
		constant arg : character)
		return std_logic_vector;

	function to_ascii(
		constant arg : std_logic_vector)
		return string;

	function to_ascii(
		constant arg : string)
		return std_logic_vector;

	function to_utf16(
		constant arg : string)
		return std_logic_vector;

	function to_string (
		constant arg  : std_logic_vector;
		constant base : natural := 2)
		return string;

	function to_string (
		constant arg  : unsigned;
		constant base : natural := 2)
		return string;

	function to_string (
		constant arg     : integer;
		constant width   : natural := 0;
		constant padding : boolean := false)
		return string;

	function to_string (constant arg : real) return string;
	function to_string (constant arg : boolean) return string;
	function to_string (constant arg : std_logic) return string;
	function to_string (
		constant value : character)
		return string;

	function to_naturalvector (
		constant object : string)
		return natural_vector;

	function textalign (
		constant text   : string;
		constant width  : natural;
		constant align  : string := "left")
		return string;

	-----------
	-- arith --
	-----------

	function max (
		constant data : natural_vector)
		return natural;

	function max (
		constant data : integer_vector)
		return integer;

	function max (
		constant arg1 : integer;
		constant arg2 : integer)
		return integer;

	function max (
		constant arg1 : signed;
		constant arg2 : signed)
		return signed;

	function gcd(
		constant a : natural; 
		constant b : natural)
		return natural;
		
	function mnm (
		constant arg1 : integer;
		constant arg2 : integer)
		return integer;

	function mnm (
		constant arg1 : signed;
		constant arg2 : signed)
		return signed;

	function mul (
		constant op1 : signed;
		constant op2 : unsigned)
		return signed;

	function mul (
		constant op1 : signed;
		constant op2 : natural)
		return signed;

	function mul (
		constant op1  : unsigned;
		constant op2  : natural;
		constant size : natural := 0)
		return unsigned;

	function mcm(
		constant a : natural; 
		constant b : natural)
		return natural;
		
	function roundup (
		constant number : natural;
		constant round  : natural)
		return natural;

	-----------------
	-- bit-shuffle --
	-----------------

	function reverse (
		constant arg : std_logic_vector;
		constant keep_range : boolean := true)
		return std_logic_vector;

	function reverse (
		constant arg  : std_logic_vector;
		constant size : natural)
		return std_logic_vector;

	function reverse (
		constant arg : unsigned)
		return unsigned;

	function reverse (
		constant arg  : unsigned;
		constant size : natural)
		return unsigned;

	---------------------
	-- Logic Functions --
	---------------------

	function "and" (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic)
		return std_logic_vector;

	function "or" (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic)
		return std_logic_vector;

	function wirebus (					-- Solve Xilinx XST bug
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic_vector)
		return std_logic;

	function wirebus (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic_vector)
		return std_logic_vector;

	function wirebus (
		constant arg1 : natural_vector;
		constant arg2 : std_logic_vector)
		return natural;

	function wirebus (
		constant arg1 : integer_vector;
		constant arg2 : std_logic_vector)
		return integer;

	function primux (
		constant inp  : std_logic_vector;
		constant ena  : std_logic_vector;
		constant def  : std_logic_vector := (0 to 0 => '0'))
		return std_logic_vector;

	function primux (
		constant inp  : natural_vector;
		constant ena  : std_logic_vector;
		constant def  : natural := 0)
		return natural;

	function multiplex (		-- Solve Xilinx XST bug
		constant word : std_logic_vector;
		constant addr : std_logic_vector)
		return std_logic;

	function multiplex (		-- Solve Xilinx XST bug
		constant word : unsigned;
		constant addr : std_logic_vector)
		return std_logic;

	function multiplex (		-- Solve Xilinx XST bug
		constant word : unsigned;
		constant addr : unsigned)
		return std_logic;

	function multiplex (		-- Solve Xilinx XST bug
		constant word : std_logic_vector;
		constant addr : std_logic)
		return std_logic;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic_vector)
		return std_logic_vector;

	function multiplex (
		constant word : unsigned;
		constant addr : unsigned)
		return unsigned;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic)
		return std_logic_vector;

	function multiplex (
		constant word : unsigned;
		constant addr : std_logic)
		return unsigned;
	
	function multiplex (
		constant word : signed;
		constant addr : std_logic)
		return signed;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : std_logic_vector;
		constant size  : natural;
		constant value : std_logic := '0')
		return std_logic_vector;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : unsigned;
		constant size  : natural)
		return std_logic_vector;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : natural;
		constant size  : natural)
		return std_logic_vector;

	function multiplex (
		constant word  : natural_vector;
		constant addr  : std_logic_vector)
		return natural;

	function encoder (
		constant arg : std_logic_vector)
		return         std_logic_vector;

	function fill (
		constant data  : std_logic_vector;
		constant size  : natural;
		constant right : boolean := true;
		constant full  : boolean := false;
		constant value : std_logic := '-')
		return std_logic_vector;

	function galois_crc (
		constant m : std_logic_vector;
		constant r : std_logic_vector;
		constant g : std_logic_vector)
		return std_logic_vector;

	function bin2gray(
		constant binary : unsigned)
		return std_logic_vector;

	function gray2bin (
		constant gray : std_logic_vector)
		return unsigned;

	function replace (
		constant word : std_logic_vector;
		constant pos  : natural;
		constant data : std_logic_vector)
		return std_logic_vector;

	-------------
	-- boolean --
	-------------

	function setif (
		constant arg  : boolean;
		constant argt : boolean := true;
		constant argf : boolean := false)
		return boolean;

	function setif (
		constant arg  : boolean;
		constant argt : bit := '1';
		constant argf : bit := '0')
		return bit;

	function setif (
		constant arg  : boolean;
		constant argt : std_logic := '1';
		constant argf : std_logic := '0')
		return std_logic;

	function setif (
		constant arg   : boolean;
		constant argt  : std_logic_vector;
		constant argf  : std_logic_vector)
		return std_logic_vector;

	function setif (
		constant arg   : boolean;
		constant argt  : unsigned;
		constant argf  : unsigned)
		return unsigned;

	function setif (
		constant arg   : boolean;
		constant argt  : unsigned;
		constant argf  : unsigned)
		return std_logic_vector;

	function setif (
		constant arg  : boolean;
		constant argt : integer := 1;
		constant argf : integer := 0)
		return integer;

	function setif (
		constant arg  : boolean;
		constant argt : real;
		constant argf : real)
		return real;

	function setif (
		constant arg  : boolean;
		constant argt : string;
		constant argf : string)
		return string;

end;

library ieee;
use ieee.math_real.all;

library hdl4fpga;
use hdl4fpga.hdo.all;

package body base is

	function signed_num_bits (
		arg: integer)
		return natural is
		variable nbits : natural;
		variable n : natural;
	begin
		if arg>= 0 then
			n := arg;
		else
			n := -(arg+1);
		end if;
		nbits := 1;
		while n>0 loop
			nbits := nbits + 1;
			n := n / 2;
		end loop;
		return nbits;
	end;

	function unsigned_num_bits (
		arg: natural)
		return natural is
		variable nbits: natural;
		variable n: natural;
	begin
		n := arg;
		nbits := 1;
		for i in 0 to n loop          -- to avoid synthesizes tools loop-warnings
			exit when n < 2;          -- to avoid synthesizes tools loop-warnings
			nbits := nbits+1;
			n := n / 2;
		end loop;
		return nbits;
	end;

	-------------
	-- string --
	-------------

	function toupper(
		constant char : character)
		return character is
		constant upper : string := "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
	begin
		if character'pos('a') > character'pos(char) then
			return char;
		elsif character'pos('z') < character'pos(char) then
			return char;
		else
			return upper(character'pos(char)-character'pos('a')+1);
		end if;
	end;

	function tolower(
		constant char : character)
		return character is
		constant lower : string := "abcdefghijklmnopqrstuvwxyz";
	begin
		if character'pos('A') > character'pos(char) then
			return char;
		elsif character'pos('Z') < character'pos(char) then
			return char;
		else
			return lower(character'pos(char)-character'pos('A')+1);
		end if;
	end;

	function shift_right (
		constant arg1 : string;
		constant arg2 : natural)
		return string is
		variable retval : string(arg1'range);
	begin
		retval := arg1;
		for i in arg1'reverse_range loop
			if i > arg2 then
				retval(i) := arg1(i-arg2);
			end if;
			for j in 1 to arg2 loop
				retval(j) := ' ';
			end loop;
		end loop;
		return retval;
	end;

	function rotate_left (
		constant arg1 : string;
		constant arg2 : natural)
		return string is
		variable retval : string(arg1'range);
	begin
		for i in arg1'range loop
			retval(i) := arg1(arg1'left+(i-arg1'left+arg2) mod arg1'length);
		end loop;
		return retval;
	end;

	function ftoa (
		constant num     : real;
		constant ndigits : natural)
		return string is
		constant lookup     : string := "0123456789";
		variable neg        : boolean;
		variable sign_len   : natural;
		variable mant       : real;
		variable exp        : integer;
		variable int_digits : string(1 to ndigits+1);
		variable frac_digits: string(1 to ndigits+1);
		variable retval     : string(1 to ndigits);
		variable cy         : natural range 0 to 1;
		variable digit      : natural range 0 to 9;
		variable guard      : natural range 0 to 9;
		variable raw_digit  : integer;
		variable n          : natural;
		variable frac_len   : natural;
		variable pos        : natural;
		variable rem_len    : natural;
	begin
		if ndigits = 0 then
			return "";
		end if;

		neg        := num < 0.0;
		sign_len   := setif(neg, 1, 0);
		mant       := abs(num);
		int_digits := (others => '0');
		frac_digits:= (others => '0');
		n          := 1;
		exp        := 0;

		if mant >= 1.0 then
			for i in 0 to 1024 loop
				exit when mant < 1.0;
				mant := mant / 2.0;
				exp  := exp + 1;
			end loop;

			double_dabble_lp : for i in 0 to exp-1 loop
				mant := mant * 2.0;
				if mant >= 1.0 then
					cy   := 1;
					mant := mant - 1.0;
				else
					cy   := 0;
				end if;
				for j in n downto 1 loop
					digit := character'pos(int_digits(j)) - character'pos('0');
					if digit < 5 then
						int_digits(j) := lookup(2*digit + cy + 1);
						cy := 0;
					else
						int_digits(j) := lookup(2*digit + cy - 10 + 1);
						cy := 1;
					end if;
				end loop;
				if cy > 0 then
					if n >= int_digits'length then
						assert false
							report "ftoa: value exceeds requested width"
							severity failure;
						return (1 to ndigits => '#');
					end if;
					for j in n downto 1 loop
						int_digits(j+1) := int_digits(j);
					end loop;
					n := n + 1;
					int_digits(1) := '1';
				end if;
			end loop;
		end if;

		if sign_len + n > ndigits then
			assert false
				report "ftoa: value exceeds requested width"
				severity failure;
			return (1 to ndigits => '#');
		end if;

		rem_len := ndigits - (sign_len + n);
		if rem_len >= 2 then
			frac_len := rem_len - 1;
		else
			frac_len := 0;
		end if;

		for i in 1 to frac_len loop
			raw_digit := integer(floor(10.0*mant));
			if raw_digit < 0 then
				digit := 0;
			elsif raw_digit > 9 then
				digit := 9;
			else
				digit := raw_digit;
			end if;
			mant := 10.0*mant - real(digit);
			frac_digits(i) := lookup(digit + 1);
		end loop;

		raw_digit := integer(floor(10.0*mant));
		if raw_digit < 0 then
			guard := 0;
		elsif raw_digit > 9 then
			guard := 9;
		else
			guard := raw_digit;
		end if;

		if guard >= 5 then
			cy := 1;
			for i in frac_len downto 1 loop
				exit when cy = 0;
				digit := character'pos(frac_digits(i)) - character'pos('0');
				if digit < 9 then
					frac_digits(i) := lookup(digit + cy + 1);
					cy := 0;
				else
					frac_digits(i) := '0';
					cy := 1;
				end if;
			end loop;
			for i in n downto 1 loop
				exit when cy = 0;
				digit := character'pos(int_digits(i)) - character'pos('0');
				if digit < 9 then
					int_digits(i) := lookup(digit + cy + 1);
					cy := 0;
				else
					int_digits(i) := '0';
					cy := 1;
				end if;
			end loop;
			if cy > 0 then
				for j in n downto 1 loop
					int_digits(j+1) := int_digits(j);
				end loop;
				n := n + 1;
				int_digits(1) := '1';
				if sign_len + n > ndigits then
					assert false
						report "ftoa: rounded value exceeds requested width"
						severity failure;
					return (1 to ndigits => '#');
				end if;
				rem_len := ndigits - (sign_len + n);
				if rem_len >= 2 then
					frac_len := rem_len - 1;
				else
					frac_len := 0;
				end if;
			end if;
		end if;

		retval := (others => ' ');
		pos := 1;
		if neg then
			retval(pos) := '-';
			pos := pos + 1;
		end if;
		for i in 1 to n loop
			retval(pos) := int_digits(i);
			pos := pos + 1;
		end loop;
		if pos <= ndigits then
			retval(pos) := '.';
			pos := pos + 1;
		end if;
		for i in 1 to frac_len loop
			retval(pos) := frac_digits(i);
			pos := pos + 1;
		end loop;

		return retval;
	end;

	function to_bcd(
		constant arg    : string)
		return std_logic_vector is
		constant tab    : natural_vector(0 to 12) := (
			character'pos('0'), character'pos('1'), character'pos('2'), character'pos('3'),
			character'pos('4'), character'pos('5'), character'pos('6'), character'pos('7'),
			character'pos('8'), character'pos('9'), character'pos('.'), character'pos('+'),
		   	character'pos('-'));
		variable retval : unsigned(4*arg'length-1 downto 0) := (others => '0');
	begin
		for i in arg'range loop
			retval := retval sll 4;
			for j in tab'range loop
				if character'pos(arg(i))=tab(j) then
					retval(4-1 downto 0) := to_unsigned(j, 4);
					exit;
				end if;
			end loop;
		end loop;
		return std_logic_vector(retval);
	end;

	function to_hex(
		constant arg : std_logic_vector)
		return string is
		constant tab    : string := "0123456789ABCDEF"; 
		variable aux    : unsigned(0 to 4*((arg'length+4-1)/4)-1);
		variable retval : string(1 to aux'length/4);
	begin
		aux := resize(unsigned(arg), aux'length);
		for i in retval'range loop
			retval(i) := tab(to_integer(aux(0 to 4-1))+1);
			aux := aux sll 4;
		end loop;
		return retval;
	end;

	function to_ascii(
		constant arg : character)
		return std_logic_vector is
		subtype ascii is std_logic_vector(0 to 8-1);
	begin
		return std_logic_vector(to_unsigned(character'pos(arg), ascii'length));
	end;

	function to_ascii(
		constant arg : string)
		return std_logic_vector is
		subtype ascii is std_logic_vector(0 to 8-1);
		variable retval : unsigned(0 to ascii'length*arg'length-1) := (others => '0');
	begin
		for i in arg'range loop
			retval(ascii'range) := unsigned(to_ascii(arg(i)));
			retval := retval rol ascii'length;
		end loop;
		return std_logic_vector(retval);
	end;

	function to_ascii(
		constant arg : std_logic_vector)
		return string is
		variable aux    : unsigned(0 to 8*((arg'length+8-1)/8)-1);
		variable retval : string(1 to aux'length/8);
	begin
		aux := resize(unsigned(arg), aux'length);
		for i in retval'range loop
			retval(i) := character'val(to_integer(aux(0 to 8-1)));
			aux := aux sll 8;
		end loop;
		return retval;
	end;

	function to_utf16(
		constant arg : string)
		return std_logic_vector is
		subtype utf16 is std_logic_vector(0 to 16-1);
		variable retval : unsigned(0 to utf16'length*arg'length-1) := (others => '0');
	begin
		for i in arg'range loop
			retval(utf16'range) := to_unsigned(character'pos(arg(i)), utf16'length);
			retval := retval rol utf16'length;
		end loop;
		return std_logic_vector(retval);
	end;

	function to_string(
		constant arg  : std_logic_vector;
		constant base : natural := 2)
		return string is
		constant table : string := "0123456789abcdef";

		function format_pow2 (
			constant val        : std_logic_vector;
			constant digit_bits : positive)
			return string is
			constant num_digits : natural := (val'length + digit_bits - 1) / digit_bits;
			variable aux        : std_logic_vector(0 to num_digits*digit_bits-1) := (others => '0');
			variable digit      : std_logic_vector(0 to digit_bits-1);
			variable retval     : string(1 to num_digits);
			variable all_same   : boolean;
			variable has_meta   : boolean;
		begin
			aux(aux'length - val'length to aux'length - 1) := val;
			for i in retval'range loop
				digit    := aux((i-1)*digit_bits to i*digit_bits-1);
				all_same := true;
				has_meta := false;
				for j in digit'range loop
					if digit(j) /= digit(digit'left) then
						all_same := false;
					end if;
					if digit(j) /= '0' and digit(j) /= '1' then
						has_meta := true;
					end if;
				end loop;
				if not has_meta then
					retval(i) := table(to_integer(unsigned(digit)) + 1);
				elsif all_same then
					retval(i) := to_string(digit(digit'left))(2);
				else
					retval(i) := 'X';
				end if;
			end loop;
			return retval;
		end;
	begin
		if not (base = 2 or base = 4 or base = 8 or base = 16) then
			assert false
				report "to_string: only power-of-two bases 2, 4, 8, 16 are supported"
				severity failure;
			return "";
		end if;
		if arg'length = 0 then
			return "";
		end if;
		return format_pow2(arg, unsigned_num_bits(base - 1));
	end;

	function to_string(
		constant arg  : unsigned;
		constant base : natural := 2)
		return string is
	begin
		return to_string(std_logic_vector(arg), base);
	end;

	function to_string(
		constant arg     : integer;
		constant width   : natural := 0;
		constant padding : boolean := false)
		return string is
		constant table  : string := "0123456789";
		variable neg    : boolean := arg < 0;
		variable n      : integer := arg;
		variable digits : string(1 to 10) := (others => '0');
		variable first  : positive := digits'right;
		variable count  : natural;
		variable total  : natural;
		variable raw    : string(1 to 11);
	begin
		loop
			if neg then
				digits(first) := table(1 - (n rem 10));
			else
				digits(first) := table(1 + (n rem 10));
			end if;
			n := n / 10;
			exit when n = 0;
			first := first - 1;
		end loop;

		count := digits'right - first + 1;
		if neg then
			raw(1) := '-';
			total  := count + 1;
		else
			raw(1) := ' ';
			total  := count;
		end if;
		raw(2 to count + 1) := digits(first to digits'right);

		if width = 0 then
			return raw(1 to count + 1);
		elsif width >= total then
			if padding then
				if neg then
					return '-' & (1 to width - total => '0') & raw(2 to count + 1);
				else
					return (1 to width - total => '0') & raw(2 to count + 1);
				end if;
			else
				if neg then
					return (1 to width - total => ' ') & raw(1 to count + 1);
				else
					return (1 to width - total => ' ') & raw(2 to count + 1);
				end if;
			end if;
		else
			assert false
				report "to_string: requested width is smaller than the value"
				severity failure;
			return raw(1 to count + 1);
		end if;
	end;

	function to_string (constant arg : real) return string is
		function exp_to_string (constant val : integer) return string is
			constant table  : string := "0123456789";
			variable n      : natural := abs(val);
			variable digits : string(1 to 10) := (others => '0');
			variable first  : positive := digits'right;
		begin
			loop
				digits(first) := table(1 + (n mod 10));
				n := n / 10;
				exit when n = 0;
				first := first - 1;
			end loop;
			if val < 0 then
				return "-" & digits(first to digits'right);
			else
				return digits(first to digits'right);
			end if;
		end;
		variable mant : real;
		variable exp  : integer;
		variable str  : string(1 to 13);
	begin
		if arg = 0.0 then
			return ftoa(0.0, 15);
		elsif abs(arg) >= 1.0e-3 and abs(arg) < 1.0e12 then
			return ftoa(arg, 15);
		end if;

		mant := abs(arg);
		exp  := 0;
		for i in 0 to 1024 loop
			exit when mant < 10.0;
			mant := mant / 10.0;
			exp  := exp + 1;
		end loop;
		for i in 0 to 1024 loop
			exit when mant >= 1.0;
			mant := mant * 10.0;
			exp  := exp - 1;
		end loop;

		str := ftoa(mant, 13);
		if str(1 to 2) = "10" then
			str := "1." & str(4 to str'right) & '0';
			exp := exp + 1;
		end if;

		if arg < 0.0 then
			return "-" & str & "e" & exp_to_string(exp);
		else
			return str & "e" & exp_to_string(exp);
		end if;
	end;

	function to_string (constant arg : boolean) return string is
	begin
		if arg then return "TRUE"; end if;
		return "FALSE";
	end;

	function to_string (constant arg : std_logic) return string is
	begin
		case arg is
		when 'U' => return "'U'";
		when 'X' => return "'X'";
		when '0' => return "'0'";
		when '1' => return "'1'";
		when 'Z' => return "'Z'";
		when 'W' => return "'W'";
		when 'L' => return "'L'";
		when 'H' => return "'H'";
		when '-' => return "'-'";
		end case;
	end;

	function to_string (
		constant value : character)
		return string is
	begin
		case value is
		when NUL => return "nul";
		when SOH => return "soh";
		when STX => return "stx";
		when ETX => return "etx";
		when EOT => return "eot";
		when ENQ => return "enq";
		when ACK => return "ack";
		when BEL => return "bel";
		when BS  => return "bs";
		when HT  => return "ht";
		when LF  => return "lf";
		when VT  => return "vt";
		when FF  => return "ff";
		when CR  => return "cr";
		when SO  => return "so";
		when SI  => return "si";
		when DLE => return "dle";
		when DC1 => return "dc1";
		when DC2 => return "dc2";
		when DC3 => return "dc3";
		when DC4 => return "dc4";
		when NAK => return "nak";
		when SYN => return "syn";
		when ETB => return "etb";
		when CAN => return "can";
		when EM  => return "em";
		when SUB => return "sub";
		when ESC => return "esc";
		when FSP => return "fsp";
		when GSP => return "gsp";
		when RSP => return "rsp";
		when USP => return "usp";
		when DEL => return "del";
		when others =>
			if character'pos(value) = 39 then
				return "''''";
			else
				return "'" & value & "'";
			end if;
		end case;
	end;

	function to_naturalvector (
		constant object : string)
		return natural_vector is
		procedure validate (
			variable valid  : out boolean;
			variable number : inout natural;
			constant value  : in string) is
		begin
			if value'length=0 then
				valid := false;
			else
				number := to_integer(value);
				valid  := true;
			end if;
		end;
		variable valid  : boolean;
		variable length : natural;
		variable retval : natural_vector(0 to object'length/2-1);
	begin
		length := 0;
		for i in retval'range loop
			validate(valid, retval(i), hdo(object)**i);
			exit when not valid;
			length := length + 1;
		end loop;
		return retval(0 to length-1);
	end;

	function textalign (
		constant text   : string;
		constant width  : natural;
		constant align  : string := "left")
		return string is
		variable retval : string(1 to width);
	begin
		retval := (others => ' ');
		if retval'length < text'length then
			retval := text(text'left to text'left+retval'length-1);
		else
			retval(retval'left to retval'left+text'length-1) := text;
		end if;
		if align="right" then
			retval := rotate_left(retval, text'length);
		elsif align="center" then
			retval := rotate_left(retval, (text'length+width)/2);
		end if; 
		return retval;
	end;

	-----------
	-- arith --
	-----------

	function mul (
		constant op1 : signed;
		constant op2 : unsigned)
		return signed is
		variable muld : signed(op1'length-1 downto 0);
		variable mulr : unsigned(op2'length-1 downto 0);
		variable rval : signed(0 to muld'length+mulr'length-1);
	begin
		muld := op1;
		mulr := op2;
		rval := (others => '0');
		for i in mulr'range loop
			rval := shift_right(rval, 1);
			if mulr(0)='1' then
				rval(0 to muld'length) := rval(0 to muld'length) + resize(muld, muld'length+1);
			end if;
			mulr := mulr srl 1;
		end loop;
		return rval;
	end;

	function mul (
		constant op1  : signed;
		constant op2  : natural)
		return signed is
		variable mulr : natural;
		variable muld : signed(op1'length-1 downto 0);
		variable rval : signed(0 to muld'length+unsigned_num_bits(op2)-1);
	begin
		muld := op1;
		mulr := op2;
		rval := (others => '0');
		for i in 0 to unsigned_num_bits(op2)-1 loop
			rval := shift_right(rval, 1);
			if (mulr mod 2)=1 then
				rval(0 to muld'length) := rval(0 to muld'length) + resize(muld, muld'length+1);
			end if;
			mulr := mulr / 2;
		end loop;
		return rval;
	end;

	function mul (
		constant op1  : unsigned;
		constant op2  : natural;
		constant size : natural := 0)
		return unsigned is
		variable mulr : natural;
		variable muld : unsigned(op1'length-1 downto 0);
		variable rval : unsigned(0 to muld'length+unsigned_num_bits(op2)-1);
	begin
		muld := op1;
		mulr := op2;
		rval := (others => '0');
		-- while mulr /= 0 loop
		for i in 0 to unsigned_num_bits(op2)-1 loop
			rval := shift_right(rval, 1);
			if (mulr mod 2)=1 then
				rval(0 to muld'length) := rval(0 to muld'length) + resize(muld, muld'length+1);
			end if;
			mulr := mulr / 2;
		end loop;
		if size=0 then
			return rval;
		else
			return resize(rval, size);
		end if;
	end;

	function max (
		constant data : natural_vector)
		return natural is
		variable val : natural:= data(data'left);
	begin
		for i in data'range loop
			if val < data(i) then
				val := data(i);
			end if;
		end loop;
		return val;
	end;

	function max (
		constant data : integer_vector)
		return integer is
		variable val : integer:= data(data'left);
	begin
		for i in data'range loop
			if val < data(i) then
				val := data(i);
			end if;
		end loop;
		return val;
	end;

	function max (
		constant arg1 : integer;
		constant arg2 : integer)
		return integer is
	begin
		if arg1 > arg2 then
			return arg1;
		else
			return arg2;
		end if;
	end;

	function max (
		constant arg1 : signed;
		constant arg2 : signed)
		return signed is
	begin
		if arg1 > arg2 then
			return arg1;
		else
			return arg2;
		end if;
	end;

	function mnm (
		constant arg1 : integer;
		constant arg2 : integer)
		return integer is
	begin
		if arg1 < arg2 then
			return arg1;
		else
			return arg2;
		end if;
	end;

	function mnm (
		constant arg1 : signed;
		constant arg2 : signed)
		return signed is
	begin
		if arg1 < arg2 then
			return arg1;
		else
			return arg2;
		end if;
	end;

	function gcd(
		constant a : natural; 
		constant b : natural)
		return natural is
		variable var_a : natural;
		variable var_b : natural;
		variable aux   : natural;
	begin
		var_a := a;
		var_b := b;
		while var_b /= 0 loop
			aux   := var_b;
			var_b := var_a mod var_b;
			var_a := aux;
		end loop;
		return var_a;
	end function;
		
	function mcm(
		constant a : natural; 
		constant b : natural)
		return natural is
		variable var_a : natural;
		variable var_b : natural;
	begin
		return (a*b)/gcd(a,b);
	end function;
		
	function roundup (
		constant number : natural;
		constant round  : natural)
		return natural is
	begin
		return ((number+round-1)/round)*round;
	end;

	-----------------
	-- bit-shuffle --
	-----------------

	function reverse (
		constant arg : std_logic_vector;
		constant keep_range : boolean := true)
		return std_logic_vector is
		variable range_inverted  : std_logic_vector(arg'reverse_range);
		variable range_unchanged : std_logic_vector(arg'range);
	begin
		-- Possible Xilinx ISE's bug
		for i in arg'range loop
			range_inverted(i) := arg(i);
		end loop;

		range_unchanged := range_inverted;
		if keep_range then
			return range_unchanged;
		else
			return range_inverted;
		end if;
	end;

	function reverse (
		constant arg  : std_logic_vector;
		constant size : natural)
		return std_logic_vector is
		variable aux : std_logic_vector(0 to size*((arg'length+size-1)/size)-1);
	begin

		aux(0 to arg'length-1) := arg;
		for i in 0 to aux'length/size-1 loop
			aux(0 to size-1) := reverse(aux(0 to size-1));
			aux:= std_logic_vector(unsigned(aux) rol size);
		end loop;
		return aux(0 to arg'length-1);
	end;

	function reverse (
		constant arg  : unsigned)
		return unsigned is
	begin
		return unsigned(reverse(std_logic_vector(arg)));
	end;

	function reverse (
		constant arg  : unsigned;
		constant size : natural)
		return unsigned is
	begin
		return unsigned(reverse(std_logic_vector(arg), size));
	end;

	--------------------
	-- Logical functions
	--------------------

	function "and" (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic)
		return std_logic_vector is
		variable retval : std_logic_vector(arg1'range);
	begin
		retval := arg1;
		for i in retval'range loop
			retval(i) := retval(i) and arg2;
		end loop;
		return retval;
	end;

	function "or" (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic)
		return std_logic_vector is
		variable retval : std_logic_vector(arg1'range);
	begin
		retval := arg1;
		for i in retval'range loop
			retval(i) := retval(i) or arg2;
		end loop;
		return retval;
	end;

	function wirebus (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic_vector)
		return std_logic is
		variable retval : std_logic_vector(0 to 0);
	begin
		retval := wirebus(arg1, arg2);
		return retval(0);
	end;

	function wirebus (
		constant arg1 : std_logic_vector;
		constant arg2 : std_logic_vector)
		return std_logic_vector is
		variable aux    : unsigned(0 to arg1'length-1) := (others => '0');
		variable retval : std_logic_vector(0 to arg1'length/arg2'length-1);
	begin
		assert arg1'length mod arg2'length = 0
			report "std_logic wirebus " & to_string(arg1'length, 0, false) & " " & to_string(arg2'length, 0, false)
			severity failure;

		aux(0 to arg1'length-1) := unsigned(arg1);
		retval := (others => '0');
		for i in arg2'range loop
			if arg2(i)='1' then
				retval := retval or std_logic_vector(aux(retval'range));
			end if;
			aux := aux sll retval'length;
		end loop;
		return retval;
	end;

	function wirebus (
		constant arg1 : natural_vector;
		constant arg2 : std_logic_vector)
		return natural is
		variable aux1 : natural_vector(0 to arg1'length-1);
		variable aux2 : std_logic_vector(0 to arg2'length-1);
		variable retval : natural;
	begin
		assert arg1'length mod arg2'length = 0
			report "natural wirebus " & to_string(arg1'length, 0, false) & " " & to_string(arg2'length, 0, false)
			severity failure;

		aux1 := arg1;
		aux2 := arg2;
		for i in aux2'range loop
			if aux2(i)='1' then
				retval := aux1(i);
			end if;
		end loop;
		return retval;
	end;

	function wirebus (
		constant arg1 : integer_vector;
		constant arg2 : std_logic_vector)
		return integer is
		variable aux1 : integer_vector(0 to arg1'length-1);
		variable aux2 : std_logic_vector(0 to arg2'length-1);
		variable retval : integer;
	begin
		assert arg1'length mod arg2'length = 0
			report "integer wirebus " & to_string(arg1'length, 0, false) & " " & to_string(arg2'length, 0, false)
			severity failure;


		aux1 := arg1;
		aux2 := arg2;
		for i in aux2'range loop
			if aux2(i)='1' then
				retval := aux1(i);
			end if;
		end loop;
		return retval;
	end;

	function primux (
		constant inp  : std_logic_vector;
		constant ena  : std_logic_vector;
		constant def  : std_logic_vector := (0 to 0 => '0'))
		return std_logic_vector is
		constant size : natural := (inp'length+ena'length-1)/ena'length;
		variable aux  : unsigned(0 to size*ena'length-1) := (others => '0');
		variable rval : std_logic_vector(0 to size-1) := fill(data => def, size => size, right => true);
	begin

		assert inp'length mod ena'length = 0
			report "primux mod"
			severity failure;

		assert inp'length = aux'length
			report "primux length"
			severity failure;

		aux(0 to inp'length-1) := unsigned(inp);
		for i in ena'range loop
			if ena(i)='1' then
				rval := std_logic_vector(aux(0 to size-1));
				exit;
			end if;
			aux := aux rol size;
		end loop;
		return rval;
	end;

	function primux (
		constant inp  : natural_vector;
		constant ena  : std_logic_vector;
		constant def  : natural := 0)
		return natural is
		alias alias_inp : natural_vector(0 to inp'length-1) is inp;
		alias alias_ena : std_logic_vector(0 to ena'length-1) is ena;
	begin
		for i in alias_ena'range loop
			if i < alias_inp'length then
				if alias_ena(i)='1' then
					return alias_inp(i);
				end if;
			else
				exit;
			end if;
		end loop;
		return def;
	end;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic_vector)
		return std_logic is
		variable retval : std_logic_vector(0 to 0);
	begin
		retval := multiplex(word, addr, 1);
		return retval(0);
	end;

	function multiplex (
		constant word : unsigned;
		constant addr : std_logic_vector)
		return std_logic is
	begin
		return multiplex(std_logic_vector(word), addr);
	end;

	function multiplex (
		constant word : unsigned;
		constant addr : unsigned)
		return std_logic is
	begin
		return multiplex(std_logic_vector(word), std_logic_vector(addr));
	end;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic)
		return std_logic is
		variable retval : std_logic_vector(0 to 0);
	begin
		retval := multiplex(word, std_logic_vector'(0 to 0 => addr), 1);
		return retval(0);
	end;

	function multiplex (
		constant word : unsigned;
		constant addr : std_logic)
		return unsigned is
	begin
		return unsigned(std_logic_vector'(multiplex(std_logic_vector(word), addr)));
	end;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic_vector)
		return std_logic_vector is
		variable aux  : std_logic_vector(0 to word'length-1);
		variable byte : std_logic_vector(0 to word'length/2**addr'length-1);
	begin
		assert word'length mod byte'length = 0
			report "multiplex mod : word'length : addr'length" & to_string(word'length, 0, false) & ":" & to_string(addr'length, 0, false)
			severity failure;

		assert word'length mod 2**addr'length = 0
			report "multiplex mod"
			severity failure;

		aux := word;
		for i in byte'range loop
			byte(i) := aux(byte'length*to_integer(unsigned(addr))+i);
		end loop;
		return byte;
	end;

	function multiplex (
		constant word : unsigned;
		constant addr : unsigned)
		return unsigned is
	begin
		return unsigned(std_logic_vector'(multiplex(std_logic_vector(word), std_logic_vector(addr))));
	end;

	function multiplex (
		constant word : std_logic_vector;
		constant addr : std_logic)
		return std_logic_vector is
	begin
		return multiplex(word, (0 to 0 => addr));
	end;

	function multiplex (
		constant word : signed;
		constant addr : std_logic)
		return signed is
	begin
		return signed(std_logic_vector'(multiplex(std_logic_vector(word), (0 to 0 => addr))));
	end;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : std_logic_vector;
		constant size  : natural;
		constant value : std_logic := '0')
		return std_logic_vector is
	begin
		assert word'length mod size = 0
			report "multiplex mod"
			severity failure;
		return multiplex(fill(data => word, size => size*(2**addr'length), right => true, value => value), addr);
	end;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : unsigned;
		constant size  : natural)
		return std_logic_vector is
	begin
		assert word'length mod size = 0
			report "multiplex mod"
			severity failure;
		return multiplex(fill(data => word, size => size*(2**addr'length), right => true, value => '0'), std_logic_vector(addr));
	end;

	function multiplex (
		constant word  : std_logic_vector;
		constant addr  : natural;
		constant size  : natural)
		return std_logic_vector is
		variable retval : unsigned(0 to ((word'length+size-1)/size)*size-1);
	begin
		assert word'length mod size = 0
			report "multiplex mod : word'length : size " & to_string(word'length, 0, false) & ":" & to_string(size, 0, false)
			severity failure;

		retval(0 to word'length-1) := unsigned(word);
		retval := retval rol (addr*size);
		return std_logic_vector(retval(0 to size-1));
	end;

	function multiplex (
		constant word  : natural_vector;
		constant addr  : std_logic_vector)
		return natural is
		alias    arg    : natural_vector(0 to word'length-1) is word;
		variable retval : natural_vector(0 to 2**addr'length-1);
	begin
		retval := (others => 0);
		if retval'length < arg'length then
			retval := arg(retval'range);
		else
			retval(arg'range) := arg;
		end if;

		return retval(to_integer(unsigned(addr)));
	end;

	function fill (
		constant data  : std_logic_vector;
		constant size  : natural;
		constant right : boolean := true;
		constant full  : boolean := false;
		constant value : std_logic := '-')
		return std_logic_vector is
		variable retval_right : unsigned(0 to size-1)     := (others => value);
		variable retval_left  : unsigned(size-1 downto 0) := (others => value);
	begin
		if full then
				assert true
				report "XXXXXX **** " & to_string(data'length, 0, false) & "XXXXXX **** " & to_string(size, 0, false)
				severity failure;
			for i in 0 to size/data'length-1 loop

				retval_right := rotate_right(retval_right, data'length);
				retval_right(0 to data'length-1) := unsigned(data);
				retval_left := rotate_left(retval_left, data'length);
				retval_left(data'length-1 downto 0) := unsigned(data);
			end loop;
				return std_logic_vector(retval_right);
--			if right then
--			else
--				return std_logic_vector(retval_left);
--			end if;
		else
    		if right then
    			if data'length > size then
    				retval_right(0 to size-1):= resize(rotate_left(unsigned(data), size), size);
    				return std_logic_vector(retval_right(0 to size-1));
    			end if;
    			retval_right(0 to data'length-1) := unsigned(data);
    			return std_logic_vector(retval_right);
    		end if;
    		if data'length > size then
    			retval_left(size-1 downto 0) :=  resize(unsigned(data), size);
    			return std_logic_vector(retval_left(size-1 downto 0));
    		end if;
    		retval_left(data'length-1 downto 0) := unsigned(data);
    		return std_logic_vector(retval_left);
		end if;
	end;

	function encoder (
		constant arg : std_logic_vector)
		return   std_logic_vector is
		variable val : std_logic_vector(0 to unsigned_num_bits(arg'length-1)-1) := (others => '0');
		variable aux : unsigned(0 to arg'length-1) := (0 => '1', others => '0');
	begin
		for i in aux'range loop
			if arg=std_logic_vector(aux) then
				val := std_logic_vector(to_unsigned(i, val'length));
			end if;
			aux := aux ror 1;
		end loop;
		return val;
	end;

	function galois_crc(
		constant m : std_logic_vector;
		constant r : std_logic_vector;
		constant g : std_logic_vector)
		return std_logic_vector is
		variable aux_m : unsigned(0 to m'length-1) := unsigned(m);
		variable aux_r : unsigned(0 to r'length-1) := unsigned(r);
	begin
		for i in aux_m'range loop
			aux_r := (aux_r sll 1) xor ((aux_r'range => aux_r(0) xor aux_m(0)) and unsigned(g));
			aux_m := aux_m sll 1;
		end loop;
		return std_logic_vector(aux_r);
	end;

	function bin2gray(
		constant binary : unsigned)
		return std_logic_vector is
	begin
		return std_logic_vector(shift_right(binary,1) xor binary);
	end;

	function gray2bin (
		constant gray : std_logic_vector)
		return unsigned is
		constant n : natural := unsigned_num_bits(gray'length-1);
		variable retval : unsigned(gray'range);
	begin
		retval := unsigned(gray);
		for i in 0 to n-1 loop
			retval := retval xor shift_right(retval,2**i);
		end loop;

		return retval;
	end function;

	function replace (
		constant word : std_logic_vector;
		constant pos  : natural;
		constant data : std_logic_vector)
		return std_logic_vector is
		variable retval : std_logic_vector(0 to data'length*((word'length+data'length-1)/data'length)-1);
	begin
		assert word'length mod data'length=0
			report "replace"
			severity failure;

		retval(0 to word'length-1) := word;
		retval(data'length*pos to data'length*(pos+1)-1) := data;
		return retval(0 to word'length-1);
	end;

	-------------
	-- boolean --
	-------------

	function setif (
		constant arg  : boolean;
		constant argt : boolean := true;
		constant argf : boolean := false)
		return boolean is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : bit := '1';
		constant argf : bit := '0')
		return bit is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : std_logic := '1';
		constant argf : std_logic := '0')
		return std_logic is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : unsigned;
		constant argf : unsigned)
		return unsigned is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : unsigned;
		constant argf : unsigned)
		return std_logic_vector is
	begin
		if arg then
			return std_logic_vector(argt);
		end if;
		return std_logic_vector(argf);
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : std_logic_vector;
		constant argf : std_logic_vector)
		return std_logic_vector is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : integer := 1;
		constant argf : integer := 0)
		return integer is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : real;
		constant argf : real)
		return real is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

	function setif (
		constant arg  : boolean;
		constant argt : string;
		constant argf : string)
		return string is
	begin
		if arg then
			return argt;
		end if;
		return argf;
	end function;

end;
