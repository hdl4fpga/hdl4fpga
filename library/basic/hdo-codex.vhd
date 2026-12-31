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

package hdo is
	function compact (
		constant object : string)
		return string;

	-- Test hook for validating compare_string without changing its internal
	-- implementation.
	function compare_string_test (
		constant left  : string;
		constant right : string)
		return boolean;

	procedure resolve (
		constant object         : in    string;
		variable value_position : inout positive;
		variable value_length   : inout natural;
		variable tag_position   : inout positive;
		variable tag_length     : inout natural);

	impure --|note
	function resolve (
		constant object : string)
		return string;

	impure --|note
	function resolve (
		constant object : string)
		return integer;

	impure --|note
	function resolve (
		constant object : string)
		return boolean;

	subtype hdo is string;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return boolean;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path : string)
		return integer;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return real;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return std_ulogic;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return std_logic_vector;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return character;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return hdo;

	impure --|note
	function "**" (
		constant object   : hdo;
		constant position : natural)
		return hdo;

	function to_integer (
		constant value : string)
		return integer;

	impure --|note
	function tag (
		constant object : hdo)
		return string;

	procedure escaped (
		variable retval : inout string;
		variable length : inout natural;
		constant object : in    string);

	function escaped (
		constant object : string)
		return string;

	function to_stdulogic (
		constant value : character)
		return std_ulogic;

	function to_stdlogicvector (
		constant value : string)
		return std_logic_vector;

	impure --|note
	function length(
		constant object : string)
		return natural;

	function hdo_tostring (
		constant value : natural)
		return string;

	function hdo_tostring (
		constant value : character)
		return string;

end;

package body hdo is

	function isws (
		constant char : character)
		return boolean is
	begin
		case char is
		when ' '|HT|LF|CR|FF =>
			return true;
		when others =>
			return false;
		end case;
	end;

	function compact (
		constant object : string)
		return string is
		variable retval : string(1 to object'length);
		variable quote  : character;
		variable bkslh  : boolean;
		variable n      : positive;
	begin
		-- Most HDO literals are already compact.  Avoid allocating and copying
		-- a result buffer when no character can be removed or interpreted.
		bkslh  := false;
		quote  := NUL;
		n      := retval'left;
		for i in object'range loop
			if isws(object(i)) or object(i)='\' or
			   object(i)=''' or object(i)='"' then
				if i > object'left then
					retval(1 to i-object'left) := object(object'left to i-1);
					n := i-object'left+1;
				end if;
				for j in i to object'right loop
					if bkslh then
						retval(n) := object(j);
						n := n + 1;
						bkslh := false;
					elsif quote/=NUL then
						retval(n) := object(j);
						n := n + 1;
						if object(j)='\' then
							bkslh := true;
						elsif object(j)=quote then
							quote := NUL;
						end if;
					else
						if not isws(object(j)) then
							retval(n) := object(j);
							n := n + 1;
						end if;
						if object(j)='\' then
							bkslh := true;
						elsif object(j)=''' or object(j)='"' then
							quote := object(j);
						end if;
					end if;
				end loop;
				return retval(1 to n-1);
			end if;
		end loop;
		return object;
	end;

	constant log_parsestring  : natural := 2**0;
	constant log_parsenatural : natural := 2**1;
	constant log_parsedomain  : natural := 2**2;
	constant log_parsepath    : natural := 2**3;
	constant log_parsevalue   : natural := 2**4;
	constant log_parsetagvaluepath : natural := 2**5;
	constant log_parsetagvaluepathdefault : natural := 2**8;
	constant log_locatevalue  : natural := 2**6;
	constant log_resolve      : natural := 2**7;
	constant log_flags        : natural := 0;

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

	function isdigit (
		constant char : character)
		return boolean is
	begin
		case char is
		when '0' to '9' =>
			return true;
		when others =>
			return false;
		end case;
	end;

	function isalpha (
		constant char : character)
		return boolean is
	begin
		case char is
		when 'A' to 'Z' | 'a' to 'z' =>
			return true;
		when others =>
			return false;
		end case;
	end;

	function isalnum (
		constant char : character)
		return boolean is
	begin
		case char is
		when '0' to '9' | 'A' to 'Z' | 'a' to 'z' =>
			return true;
		when others =>
			return false;
		end case;
	end;

	function to_integer (
		constant char : character)
		return integer is
	begin
		case char is
		when '0'|'1'|'2'|'3'|'4'|'5'|'6'|'7'|'8'|'9' =>
			return character'pos(char)-character'pos('0');
		when 'A'|'B'|'C'|'D'|'E'|'F' =>
			return character'pos(char)-character'pos('A')+10;
		when 'a'|'b'|'c'|'d'|'e'|'f' =>
			return character'pos(char)-character'pos('a')+10;
		when others =>
			report "wrong digit " & hdo_tostring(char);
			return -1;
		end case;
	end;

	function to_integer (
		constant value : string;
		constant base  : natural) 
		return integer is
		variable sign   : integer;
		variable digit  : integer;
		variable retval : integer;
	begin
		retval := 0;
		sign   := 1;
		for i in value'range loop
			if i=value'left and value(i)='-' then
				sign := -1;
			elsif value(i)/='_' then
				retval := base*retval;
				digit  := to_integer(value(i));
				if digit < 0 then
					assert false
						report "Wrong number " & value & " " & hdo_tostring(base)
						severity failure; 
				elsif digit < base then
					retval := retval + digit;
				else
					assert false
						report "Wrong number " & hdo_tostring(value(i)) & " " & hdo_tostring(base) 
						severity failure; 
				end if;
			end if;
		end loop;
		return sign*retval;
	end;

	function hdo_tostring (
		constant value : natural)
		return string is
		constant digit_chars : string(1 to 10) := "0123456789";
		variable n      : natural := value;
		variable result : string(1 to 11);
		variable first  : positive := result'right;
	begin
		loop
			result(first) := digit_chars((n mod 10) + 1);
			n := n / 10;
			exit when n = 0;
			first := first - 1;
		end loop;

		result(first-1) := ' ';
		return result(first-1 to result'right);
	end;

	function hdo_tostring (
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
			if character'pos(value)=39 then
				return "''''";
			else
				return "'" & value & "'";
			end if;
		end case;
	end;

	function to_stdulogic (
		constant value : character)
		return std_ulogic is
	begin
		if value='1' then
			return '1';
		elsif value= '0' then
			return '0';
		else
			return '-';
		end if;
	end;

	function to_stdlogicvector (
		constant char     : character;
		constant base     : natural;
		constant log2base : natural)
		return std_logic_vector is
		variable digit    : integer;
	begin
		if base=16 then
			case char is
			when '0' => return "0000";
			when '1' => return "0001";
			when '2' => return "0010";
			when '3' => return "0011";
			when '4' => return "0100";
			when '5' => return "0101";
			when '6' => return "0110";
			when '7' => return "0111";
			when '8' => return "1000";
			when '9' => return "1001";
			when 'A'|'a' => return "1010";
			when 'B'|'b' => return "1011";
			when 'C'|'c' => return "1100";
			when 'D'|'d' => return "1101";
			when 'E'|'e' => return "1110";
			when 'F'|'f' => return "1111";
			when '-' => return "----";
			when 'Z' => return "ZZZZ";
			when 'X' => return "XXXX";
			when 'U' => return "UUUU";
			when 'W' => return "WWWW";
			when 'L' => return "LLLL";
			when 'H' => return "HHHH";
			when others =>
				assert false
					report "to_stdlogicvector() : wrong digit " & hdo_tostring(char) & " for base " & hdo_tostring(base)
					severity failure;
				return "XXXX";
			end case;
		elsif base=2 then
			case char is
			when '0' => return "0";
			when '1' => return "1";
			when '-' => return "-";
			when 'Z' => return "Z";
			when 'X' => return "X";
			when 'U' => return "U";
			when 'W' => return "W";
			when 'L' => return "L";
			when 'H' => return "H";
			when others =>
				assert false
					report "to_stdlogicvector() : wrong digit " & hdo_tostring(char) & " for base " & hdo_tostring(base)
					severity failure;
				return "X";
			end case;
		end if;
		case char is
		when '-' =>
			return (0 to log2base-1 => '-');
		when 'Z' =>
			return (0 to log2base-1 => 'Z');
		when 'X' =>
			return (0 to log2base-1 => 'X');
		when 'U' =>
			return (0 to log2base-1 => 'U');
		when 'W' =>
			return (0 to log2base-1 => 'W');
		when 'L' =>
			return (0 to log2base-1 => 'L');
		when 'H' =>
			return (0 to log2base-1 => 'H');
		when others =>
			digit := to_integer(char);
			if digit < 0 or digit >= base then
				assert false
					report "to_stdlogicvector() : wrong digit " & hdo_tostring(char) & " for base " & hdo_tostring(base)
					severity failure;
				return (0 to log2base-1 => 'X');
			end if;
			return std_logic_vector(to_unsigned(digit, log2base));
		end case;
	end;

	function to_stdlogicvector (
		constant value : string)
		return std_logic_vector is

		function to_bin(
			constant value    : string;
			constant base     : natural;
			constant log2base : natural)
			return std_logic_vector is
			variable i        : natural;
			variable retval   : std_logic_vector(0 to log2base*value'length-1);
		begin
			i := 0;
			for j in value'range loop
				if value(j)/='_' then
					retval(i*log2base to (i+1)*log2base-1) := to_stdlogicvector(value(j), base, log2base);
					i := i + 1;
				end if;
			end loop;
			return retval(0 to i*log2base-1);
		end;

	begin
		if value'length > 1 then
			if value(value'left)='0' then
				case value(value'left+1) is
				when 'x'|'X' =>
					return to_bin(value(value'left+2 to value'right), 16, 4);
				when 'b'|'B' =>
					return to_bin(value(value'left+2 to value'right),  2, 1);
				when others =>
					return to_bin(value(value'left   to value'right),  2, 1);
				end case;
			else
				return to_bin(value, 2, 1);
			end if;
		elsif value'length > 0 then
			return to_bin(value(value'left to value'right), 2, 1);
		else
			assert false
				report "value'range is null"
				severity failure;
			return "X";
		end if;
	end;

	function to_integer (
		constant value : string)
		return integer is
	begin
		if value'length > 1 then
			if value(value'left)='0' then
				case value(value'left+1) is
				when 'x'|'X' =>
					return to_integer(value(value'left+2 to value'right), 16);
				when 'b'|'B' =>
					return to_integer(value(value'left+2 to value'right),  2);
				when others =>
					return to_integer(value(value'left+1 to value'right), 10);
				end case;
			else
				return to_integer(value, 10);
			end if;
		else
			return to_integer(value, 10);
		end if;
	end;

	function to_real(
		constant value : string) 
		return real is
		variable pos  : natural;
		variable sign : character;
		variable mant : real;
		variable exp  : integer;
		variable has_exp : boolean;
	begin
		pos := value'left;
		case value(pos) is
		when '+'|'-' =>
			sign := value(pos);
			pos  := pos + 1;
		when others =>
			sign := '+';
		end case;

		mant := 0.0;
		for l in value'range loop -- avoid synthesizes tools loop-warnings
			exit when pos > value'right; -- avoid synthesizes tools loop-warnings

			if value(pos)='.' then
				pos := pos + 1;
				exit;
			elsif value(pos)='e' or value(pos)='E' then
				exit;
			end if;
			if not isdigit(value(pos)) then
				assert false
					report "to_real() : wrong character " & hdo_tostring(value(pos)) & " in value : " & value
					severity failure;
			end if;
			mant := 10.0*mant + real(character'pos(value(pos))-character'pos('0'));
			pos  := pos + 1;
		end loop;

		exp := 0;
		has_exp := false;
		if pos <= value'right then
			if value(pos)='e' or value(pos)='E' then
				pos := pos + 1;
				has_exp := true;
			end if;
		end if;
		if not has_exp then
			for l in value'range loop -- avoid synthesizes tools loop-warnings
				exit when pos > value'right; -- avoid synthesizes tools loop-warnings

				if value(pos)='e' or value(pos)='E' then
					pos := pos + 1;
					has_exp := true;
					exit;
				end if;
				if not isdigit(value(pos)) then -- Xilinx ISE 14.7 warning complain
					report "to_real() : wrong character " & hdo_tostring(value(pos)) & " in value : " & value
					severity failure; 
				end if; 
				mant := 10.0*mant + real(character'pos(value(pos))-character'pos('0'));
				exp  := exp + 1;
				pos  := pos + 1;
			end loop;
		end if;

	
		if exp > 0 then
			mant := mant / (10.0**exp);
		end if;

		if sign='-' then
			mant := -mant;
		end if;

		if pos > value'right then
			if has_exp then
				assert false
					report "to_real() : missing exponent in value : " & value
					severity failure;
			end if;
			return mant;
		end if;

		case value(pos) is
		when '+'|'-' =>
			sign := value(pos);
			pos  := pos + 1;
		when others =>
			sign := '+';
		end case;

		if pos > value'right then
			assert false
				report "to_real() : missing exponent in value : " & value
				severity failure;
		end if;

		exp := 0;
		for l in value'range loop           -- avoid synthesizes tools loop-warnings
			exit when pos > value'right;    -- avoid synthesizes tools loop-warnings

			if not isdigit(value(pos)) then
				assert false
					report "to_real() : wrong exponent character " & hdo_tostring(value(pos)) & " in value : " & value
					severity failure;
			end if;
			exp := 10*exp + (character'pos(value(pos))-character'pos('0'));
			pos := pos + 1;
		end loop;
		if sign='-' then
			exp := -exp;
		end if;

		return mant*10.0**exp;
	end;
	
	function field (
		constant arg      : string;
		constant position : positive;
		constant length   : natural)
		return string is
		constant separator : string := '"' & " ... " & '"';
		variable content   : string(1 to 50);
		variable j : positive;
	begin
		content := (others => ' ');
		if length > content'length-2 then
			j := position;
			content(content'left) := '"';
			for i in content'left+1 to (content'length-separator'length)/2 loop
				content(i) := arg(j);
				j := j + 1;
			end loop;
			j := (content'length-separator'length)/2;
			for i in separator'range loop
				j := j + 1;
				content(j) := separator(i);
			end loop;
			j := position+length;
			content(content'right) := '"';
			for i in content'right-1 downto (content'length+separator'length)/2+1 loop
				j := j - 1;
				content(i) := arg(j);
			end loop;
			return '(' & hdo_tostring(position) & " to " & hdo_tostring(position+length-1) & ')' & '=' & content;
		else
			if length > 0 then 
				content(1 to length+2) := '"' & arg(position to position+length-1) & '"';
			else
				content(1 to 2) := '"' & '"';
			end if;
			return '(' & hdo_tostring(position) & " to " & hdo_tostring(position+length-1) & ')' & '=' & content(1 to length+2);
		end if;
	end;

	function field (
		constant name     : string;
		constant arg      : string;
		constant position : positive;
		constant length   : natural)
		return string is
	begin
		return name&field(arg, position, length);
	end;

	function field (
		constant name     : string;
		constant arg      : string;
		constant position : positive)
		return string is
	begin
		return field(name, arg, position, arg'right-position+1);
	end;

	function field (
		constant arg      : string;
		constant position : positive)
		return string is
	begin
		return field(arg, position, arg'right-position+1);
	end;

	function skipws (
		constant object   : in string;
		constant position : in positive)
		return positive is
	begin
		for i in position to object'right loop
			if not isws(object(i)) then
				return i;
			end if;
		end loop;
		return object'right+1;
	end;

	procedure skipws (
		constant object   : in string;
		variable position : inout positive) is
	begin
		for l in object'range loop             -- Avoid synthesizer loop warnings
			exit when position > object'right;   -- Avoid synthesizer loop warnings
			if not isws(object(position)) then
				exit;
			end if;
			position := position + 1;
		end loop;
	end;

	procedure parse_string (
		constant object         : in  string;
		variable position       : inout positive;
		variable value_position : inout positive;
		variable value_length   : inout natural;
		constant number         : in  boolean := false) is
		variable quote  : character := NUL;
		variable bkslh  : boolean := false;
		variable numeric : boolean := false;
	begin

		skipws(object, position);
		value_position := position;
		if number and position <= object'right then
			numeric := isdigit(object(position)) or object(position)='-' or object(position)='+';
		end if;
		for l in object'range loop             -- Avoid synthesizer loop warnings
			exit when position > object'right;   -- Avoid synthesizer loop warnings

			if bkslh then
				position := position + 1;
				bkslh := false;
			elsif object(position)='\' then
				bkslh := true;
				position := position + 1;
			elsif (position-value_position)=0 and (object(position)=''' or object(position)='"') then
					quote  := object(position);
					value_position := position;
					position := position + 1;
			elsif quote/=NUL then
					if object(position)=quote then
						position := position + 1;
						quote := NUL;
						value_length := position-value_position;
						assert (log_flags/log_parsestring) mod 2=0                                --|note
							report "@parse_string : " & field(object,value_position,value_length) --|note
							severity note;                                                        --|note
						exit;
					else
						position := position + 1;
					end if;
			elsif isalnum(object(position)) then
					position := position + 1;
				else
					case object(position) is
					when '-'|'_' =>
						position := position + 1;
					when '.' =>
						-- decimal point of a number, not the start of a path
						exit when not (numeric and position < object'right);
						exit when not isdigit(object(position+1));
						position := position + 1;
					when '+' =>
						-- leading sign, or exponent sign as in 2.5e+3
						exit when not numeric;
						if position > value_position then
							exit when not (object(position-1)='e' or object(position-1)='E');
						end if;
						position := position + 1;
					when others =>
						exit;
					end case;
				end if;
		end loop;
		value_length := position-value_position;
		if quote/=NUL then
			assert false
				report "unterminated quoted string " & field(object, value_position, value_length)
				severity failure;
		end if;
		assert (log_flags/log_parsestring) mod 2=0                                  --|note
			report "@parse_string : " & field(object, value_position, value_length) --|note
			severity note;                                                          --|note
	end;

	function compare_string (
		constant arg1 : string;
		constant arg2 : string)
		return boolean is
		procedure next_escaped (
			constant value  : in string;
			variable pos    : inout natural;
			variable quoted : inout character;
			variable slash  : inout boolean;
			variable valid  : out boolean;
			variable result : out character) is
		begin
			valid := false;
			while pos <= value'right loop
				if slash then
					result := value(pos);
					slash := false;
					pos := pos + 1;
					valid := true;
					exit;
				elsif value(pos)='\' then
					slash := true;
					pos := pos + 1;
				elsif quoted=NUL and (value(pos)=''' or value(pos)='"') then
					quoted := value(pos);
					pos := pos + 1;
				elsif value(pos)=quoted then
					quoted := NUL;
					pos := pos + 1;
				elsif quoted/=NUL then
					result := value(pos);
					pos := pos + 1;
					valid := true;
					exit;
				elsif isws(value(pos)) then
					pos := pos + 1;
				else
					result := value(pos);
					pos := pos + 1;
					valid := true;
					exit;
				end if;
			end loop;
		end;

		variable pos1, pos2 : natural;
		variable quoted1, quoted2 : character := NUL;
		variable slash1, slash2 : boolean := false;
		variable valid1, valid2 : boolean;
		variable char1, char2 : character;
	begin
		pos1 := arg1'left;
		pos2 := arg2'left;
		while pos1 <= arg1'right and pos2 <= arg2'right loop
			char1 := arg1(pos1);
			char2 := arg2(pos2);
			if char1 = char2 then
				if isws(char1) or char1='\' or char1=''' or char1='"' then
					exit;
				end if;
			elsif isws(char1) or char1='\' or char1=''' or char1='"' or
			      isws(char2) or char2='\' or char2=''' or char2='"' then
				exit;
			else
				return false;
			end if;
			pos1 := pos1 + 1;
			pos2 := pos2 + 1;
		end loop;

		if pos1 > arg1'right and pos2 > arg2'right then
			return true;
		end if;

		loop
			next_escaped(arg1, pos1, quoted1, slash1, valid1, char1);
			next_escaped(arg2, pos2, quoted2, slash2, valid2, char2);
			if valid1 /= valid2 then
				return false;
			elsif not valid1 then
				return true;
			elsif char1 /= char2 then
				return false;
			end if;
		end loop;
	end;

	function compare_string_test (
		constant left  : string;
		constant right : string)
		return boolean is
	begin
		return compare_string(left, right);
	end;

	procedure parse_natural (
		constant object         : in    string;
		variable position       : inout positive;
		variable value_position : inout positive;
		variable value_length   : inout natural) is
	begin
		skipws(object, position);
		value_position := position;
		for l in object'range loop             -- Avoid synthesizer loop warnings
			exit when position > object'right;   -- Avoid synthesizer loop warnings

			if isalnum(object(position)) then
				position := position + 1;
			else
				exit;
			end if;
		end loop;
		value_length := position-value_position;
		assert (log_flags/log_parsenatural) mod 2=0                                                         --|note
			report "parse_natural : " & '"' & object(value_position to value_position+value_length-1) & '"' --|note
			severity note;                                                                                  --|note
	end;

	function max (
		constant arg1 : natural;
		constant arg2 : natural)
		return natural is
	begin
		if arg1 > arg2 then
			return arg1;
		else
			return arg2;
		end if;
	end;

	function format (
		constant arg   : string;
		constant width : natural) 
		return string is
		variable formatted : string(1 to max(width,1));
		variable j : positive;
	begin
		if width > 0 then
			j := arg'left;
			for i in 1 to width loop
				if j <= arg'right then
					formatted(i) := arg(j);
					j := j + 1;
				else
					formatted(i) := ' ';
				end if;
			end loop;
			return formatted;
		else
			return arg;
		end if;
	end;

	function at (
		constant arg      : string;
		constant position : positive)
		return string is
	begin
		return '(' & hdo_tostring(position) & ')' & "=" & hdo_tostring(arg(position));
	end;

	procedure resolve_impl (
		constant object           : in    string;
		constant path             : in    string;
		constant index_lookup     : in    boolean;
		constant index_value      : in    natural;
		variable result_in_path   : out   boolean;
		variable value_position   : inout positive;
		variable value_length     : inout natural;
		variable tag_position     : inout positive;
		variable tag_length       : inout natural) is

		variable object_position  : positive;
		variable path_position    : positive;
		variable path_length      : natural;

		variable domain_position  : positive;
		variable domain_length    : natural;
		variable default_position : positive;
		variable default_length   : natural;

		variable p_pos            : positive;
		variable p_path_position  : positive;
		variable p_path_length    : natural;
		variable p_default_pos    : positive;
		variable p_default_len    : natural;
		variable matched_default  : boolean;
		variable object_has_path  : boolean;
		variable object_has_def   : boolean;
		variable obj_missed       : boolean;
		variable has_parsed       : boolean;
		variable elem_path_pos    : positive;
		variable elem_path_len    : natural;
		variable elem_default_pos : positive;
		variable elem_default_len : natural;

		variable level     : natural := 0;     --|note
		variable last_char : character := ' '; --|note

		impure function indent (                                         --|note
			constant msg : string)                                       --|note
			return   string is                                           --|note
			variable indentation : string(1 to 40) := (others => ' ');   --|note
		begin                                                            --|note
			if msg'length > 0 then                                       --|note
				if msg(msg'left)='@' then                                --|note
					level := level + 1;                                  --|note
				elsif msg(msg'left)='#' then                             --|note
					if level > 0 then                                    --|note
						level := level - 1;                              --|note
					end if;                                              --|note
				end if;                                                  --|note
			end if;                                                       --|note
			if last_char='@' then                                        --|note
				level := level + 1;                                      --|note
			elsif last_char='#' and level > 0 then                       --|note
				level := level - 1;                                      --|note
			end if;                                                       --|note
			if msg'length > 0 then                                       --|note
				last_char := msg(msg'left);                              --|note
			else                                                         --|note
				last_char := ' ';                                        --|note
			end if;                                                      --|note
			if level > 1 then                                            --|note
				return format(indentation(1 to 2*(level-1)) & msg, 100); --|note
			else                                                         --|note
				return format(msg, 80);                                  --|note
			end if;                                                      --|note
		end;                                                             --|note

		procedure parse_domain (
			constant object          : in    string;
			variable position        : inout positive;
			variable domain_position : inout positive;
			variable domain_length   : inout natural) is
			variable open_char       : character;
		begin
			skipws(object, position);

			assert (log_flags/log_parsedomain) mod 2=0 --|note
				report indent("@parsedomain")          --|note
				severity note;                         --|note

			domain_length := 0;
			for l in object'range loop             -- Avoid synthesizer loop warnings
				exit when position > object'right;   -- Avoid synthesizer loop warnings

				assert (log_flags/log_parsedomain) mod 2=0         --|note
					report indent(field("path", object, position)) --|note
					severity note;                                 --|note

				case object(position) is
				when '['|'{' =>
					open_char := object(position);
					position    := position + 1;
					parse_string(object, position, domain_position, domain_length);

					assert ((log_flags/log_parsedomain) mod 2=0)                                 --|note
						report indent(field("position", object, domain_position, domain_length)) --|note
						severity note;                                                           --|note

					if domain_length=0 then
						assert false
							report "invalid path : " & field(object,position)
							severity failure;
					end if;

					skipws(object, position);
					if position > object'right then
						assert false
							report "unclosed path token opened by " & hdo_tostring(open_char)
							severity failure;
					end if;
					case object(position) is
					when ']' => 
						if open_char/='[' then -- Xilinx ISE 14.7 warning complain
							assert false                                                                                             
								report "wrong closing character " & at(object, position) & " opened by " & hdo_tostring(open_char)
								severity failure;                                                                                       
						end if;                                                                                                        

						assert ((log_flags/log_parsedomain) mod 2=0)                   --|note
							report indent("closing character " & at(object, position)) --|note
							severity note;                                             --|note

						position := position + 1;
					when '}' => 

						if open_char/='{' then -- Xilinx ISE 14.7 warning complain
							assert false
								report "wrong closing character " & at(object, position) & " opened by " & hdo_tostring(open_char)
								severity failure; 
						end if;

						assert ((log_flags/log_parsedomain) mod 2=0)                   --|note
							report indent("closing character " & at(object, position)) --|note
							severity note;                                             --|note

						position := position + 1;

					when others =>
						assert false
							report "wrong token : " & at(object, position)
							severity failure;
					end case;
					exit;
				when '.' =>
					position := position + 1;
					parse_string(object, position, domain_position, domain_length);
					if domain_length=0 then                                         --|note
						assert false                                                --|note
							report indent("null path : " & field(object, position)) --|note
							severity note;                                          --|note
					end if;                                                         --|note
					position := domain_position+domain_length;
					exit;
				when others =>
					domain_length := 0;
					assert ((log_flags/log_parsedomain) mod 2=0) --|note
						report indent("null")                    --|note
						severity note;                           --|note
					exit;
				end case;
			end loop;

			assert ((log_flags/log_parsedomain) mod 2=0)                                 --|note
				report indent("domain " & field(object, domain_position, domain_length)) --|note
				severity note;                                                           --|note

			assert (log_flags/log_parsedomain) mod 2=0 --|note
				report indent("#parsedomain")          --|note
				severity note;                         --|note
		end;

		procedure parse_path (
			constant object        : in    string;
			variable position      : inout natural;
			variable path_position : inout positive;
			variable path_length   : inout natural) is
			variable tag_position  : positive;
			variable tag_length    : natural;
		begin
			assert ((log_flags/log_parsepath) mod 2=0) --|note
				report indent("@parsepath")            --|note
				severity note;                         --|note

			skipws(object, position);
			path_position := position;
			assert ((log_flags/log_parsepath) mod 2=0)          --|note
				report indent("path" & field(object, position)) --|note
				severity note;                                  --|note

			for i in object'range loop
				parse_domain(object, position, tag_position, tag_length);
				assert ((log_flags/log_parsepath) mod 2=0)                           --|note
					report indent("domain" & field(object,tag_position, tag_length)) --|note
					severity note;                                                   --|note

				if tag_length=0 then
					path_length := position-path_position;
					exit;
				end if;
			end loop;

			assert ((log_flags/log_parsepath) mod 2=0)                          --|note
				report indent("path" & field(object,path_position,path_length)) --|note
				severity note;                                                  --|note

			assert ((log_flags/log_parsepath) mod 2=0) --|note
				report indent("#parsepath")            --|note
				severity note;                         --|note
		end;

		procedure parse_value (
			constant object         : in    string;
			variable position       : inout positive;
			variable value_position : inout positive;
			variable value_length   : inout natural) is
			variable stack : string(1 to 32);
			variable stptr : positive := stack'left;
			procedure push (
				variable stptr : inout positive;
				constant char : in character) is
			begin
				stack(stptr) := char;
				stptr := stptr + 1;
			end;

			procedure pop (
				variable stptr : inout positive) is
			begin
				stptr := stptr - 1;
			end;

			variable quote  : character := NUL;
			variable bkslh  : boolean := false;
			variable list   : boolean := false;
			variable c      : character;
		begin
			assert ((log_flags/log_parsevalue) mod 2=0) --|note
				report indent("@parsevalue")            --|note
				severity note;                          --|note

			skipws(object, position);
			value_position := position;
			for i in value_position to object'right loop
				c := object(position);
				if bkslh then
					bkslh := false;
				elsif c='\' then
					bkslh := true;
				elsif quote/=NUL then
					if c=quote then
						quote := NUL;
					end if;
				else
					case c is
					when '''|'"' =>
						quote := c;
					when '['|'{' =>
						if stptr=stack'left and value_position=position then
							list := true;
						end if;
						if stptr<=stack'right then
							push(stptr, c);
						else
							assert false
								report "parse_value nesting exceeds " & hdo_tostring(stack'length)
								severity failure;
						end if;
					when ',' =>
						if stptr=stack'left then
							exit;
						end if;
					when ']' =>
						if stptr/=stack'left then
							if stack(stptr-1)/='[' then
								assert false
									report "parse_value # close path " & at(object,position) & " expecting " & at(stack, stptr-1)
									severity failure;
							end if;
							pop(stptr);
							if list and stptr=stack'left then
								position := position + 1;
								exit;
							end if;
						else
							exit;
						end if;
					when '}' =>
						if stptr/=stack'left then
							if stack(stptr-1)/='{' then
								assert false
									report "parse_value # close path " & at(object,position) & " expecting " & at(stack, stptr-1)
									severity failure;
							end if;
							pop(stptr);
							if list and stptr=stack'left then
								position := position + 1;
								exit;
							end if;
						else
							exit;
						end if;
					when others =>
					end case;
				end if;
				position := position + 1;
		end loop;
		value_length := position-value_position;
		for i in value_position to position-1 loop
			exit when value_length=0;
			exit when not isws(object(value_position+value_length-1));
			value_length := value_length - 1;
		end loop;
		if not (quote=NUL) then
			assert false
				report "unterminated quoted value " & field(object, value_position, value_length)
				severity failure;
		end if;
		if not (stptr=stack'left) then 
			assert FALSE
			report "unterminated nested value " & field(object, value_position, value_length)
			severity failure;
		end if;
		assert ((log_flags/log_parsevalue) mod 2=0)                            --|note
			report indent(field("value", object,value_position, value_length)) --|note
			severity note;                                                     --|note

		assert ((log_flags/log_parsevalue) mod 2=0) --|note
			report indent("#parsevalue")            --|note
			severity note;                          --|note
		end;

		procedure parse_tagvaluepath (
			constant object         : string;  -- Xilinx ISE bug left and right are not sent according slice
			variable position       : inout positive;
			variable tag_position   : inout positive;
			variable tag_length     : inout natural;
			variable value_position : inout positive;
			variable value_length   : inout natural;
			variable path_position  : inout positive;
			variable path_length    : inout natural) is
		begin

			assert ((log_flags/log_parsetagvaluepath) mod 2=0) --|note
				report indent("@tagvaluepath")                 --|note
				severity note;                                 --|note

			if position > object'right then
				assert ((log_flags/log_parsetagvaluepath) mod 2=0) --|note
					report indent("#tagvaluepath")                 --|note
					severity note;                                 --|note
					-- return; -- Xilinx 14.7 doesn't like a return in a procedure
			else
				assert ((log_flags/log_parsetagvaluepath) mod 2=0)                            --|note
					report indent(field("object", object, position, object'right-position+1)) --|note
					severity note;                                                            --|note

				skipws(object, position);
				if position <= object'right and (object(position)='{' or object(position)='[') then
					value_position := position;
					value_length   := 0;
				else
					parse_string(object, position, value_position, value_length, true);
					skipws(object, position);
				end if;
				tag_position := value_position;
				tag_length   := 0;
				if position <= object'right then
					if value_length=0 then
						tag_length     := 0;
						value_position := position;
						value_length   := object'right-position+1; 
						parse_value(object, position, value_position, value_length);
						assert ((log_flags/log_parsetagvaluepath) mod 2=0)                     --|note
							report indent(field("value",object, value_position, value_length)) --|note
							severity note;                                                     --|note
					elsif object(position)/=':' then
						tag_length     := 0;
						tag_position   := value_position;

						assert ((log_flags/log_parsetagvaluepath) mod 2=0)                      --|note
							report indent(field("value", object, value_position, value_length)) --|note
							severity note;                                                      --|note
					else
						tag_position   := value_position;
						tag_length     := value_length;
						position       := position + 1;
						parse_value(object, position, value_position, value_length);

						assert ((log_flags/log_parsetagvaluepath) mod 2=0)                      --|note
							report indent(field("tag",   object, tag_position,   tag_length))   --|note
							severity note;                                                      --|note
						assert ((log_flags/log_parsetagvaluepath) mod 2=0)                      --|note
							report indent(field("value", object, value_position, value_length)) --|note
							severity note;                                                      --|note
					end if;
				else
					assert ((log_flags/log_parsetagvaluepath) mod 2=0)                       --|note
						report indent(field("string", object, value_position, value_length)) --|note
						severity note;                                                       --|note
				end if;
				parse_path(object, position, path_position, path_length);
				assert ((log_flags/log_parsetagvaluepath) mod 2=0)                  --|note
					report indent(field("path", object,path_position, path_length)) --|note
					severity note;                                                  --|note

				assert ((log_flags/log_parsetagvaluepath) mod 2=0) --|note
					report indent("#parsetagvaluepath")            --|note
					severity note;                                 --|note
			end if;
		end;
			
		procedure parse_tagvaluepathdefault (
			constant object           : in    string;
			variable position         : inout positive;
			variable tag_position     : inout positive;
			variable tag_length       : inout natural;
			variable value_position   : inout positive;
			variable value_length     : inout natural;
			variable path_position    : inout positive;
			variable path_length      : inout natural;
			variable default_position : inout positive;
			variable default_length   : inout natural) is
		begin
			assert ((log_flags/log_parsetagvaluepathdefault) mod 2=0) --|note
				report indent("@tagvaluepathdefault")                 --|note
				severity note;                                        --|note

			parse_tagvaluepath(
				object,         position,
				tag_position,   tag_length, 
				value_position, value_length, 
				path_position,  path_length);

			skipws(object, position);
			default_position := position+1;
			default_length   := 0;
			if path_length/=0 then
				if object'right >= position then
					if object(position)='=' then
						default_length := object'right-position;
						assert ((log_flags/log_parsetagvaluepathdefault) mod 2=0)                     --|note
							report indent(field("default", object, default_position, default_length)) --|note
							severity note;                                                            --|note
					end if;
				end if;
			end if;

			assert ((log_flags/log_parsetagvaluepathdefault) mod 2=0) --|note
				report indent("#tagvaluepathdefault")                 --|note
				severity note;                                        --|note
		end;

		procedure locate_value (
			constant object           : in    string;
			variable position         : inout positive;
			constant domain           : in    string;
			constant is_index_arg     : in    boolean;
			constant target_index_arg : in    integer;
			variable has_parsed       : inout boolean;
			variable tag_position     : inout positive;
			variable tag_length       : inout natural;
			variable value_position   : inout positive;
			variable value_length     : inout natural;
			variable path_position    : inout positive;
			variable path_length      : inout natural;
			variable default_position : inout positive;
			variable default_length   : inout natural) is
			variable index            : natural;
			variable open_char        : character;
			variable closed           : boolean;
			variable is_index         : boolean;
			variable target_index     : integer;
			variable val_end             : natural;
			variable next_tag_position   : positive;
			variable next_tag_length     : natural;
			variable next_value_position : positive;
			variable next_value_length   : natural;
			variable next_path_position  : positive;
			variable next_path_length    : natural;
			variable next_default_pos    : positive;
			variable next_default_len    : natural;
			variable cur_val_pos         : positive;
			variable cur_val_len         : natural;
		begin

			assert ((log_flags/log_locatevalue) mod 2=0) --|note
				report indent("@locatevalue")            --|note
				severity note;                           --|note
	
			assert ((log_flags/log_locatevalue) mod 2=0)          --|note
				report indent("object" & field(object, position)) --|note
				severity note;                                    --|note

			if not has_parsed then
				parse_tagvaluepathdefault(
					object,           position,
					tag_position,     tag_length, 
					value_position,   value_length, 
					path_position,    path_length, 
					default_position, default_length);
			end if;
			has_parsed := false;

			for l in object'range loop             -- Unwrap chained tags (e.g. a:foo:[...])
				exit when tag_length=0 or value_length=0;
				val_end := value_position + value_length - 1;
				position := value_position;
				skipws(object, position);
				exit when position > val_end;
				exit when object(position)='{' or object(position)='[';
				parse_tagvaluepathdefault(
					object,              position,
					next_tag_position,   next_tag_length,
					next_value_position, next_value_length,
					next_path_position,  next_path_length,
					next_default_pos,    next_default_len);
				exit when next_tag_length=0;
				tag_position     := next_tag_position;
				tag_length       := next_tag_length;
				value_position   := next_value_position;
				value_length     := next_value_length;
				path_position    := next_path_position;
				path_length      := next_path_length;
				default_position := next_default_pos;
				default_length   := next_default_len;
			end loop;

			cur_val_pos    := value_position;
			cur_val_len    := value_length;
			position       := value_position;
			value_length   := 0;
			value_position := tag_position;
			index          := 0;
			closed         := true;
			if is_index_arg then
				is_index     := true;
				target_index := target_index_arg;
			else
				is_index := isdigit(domain(domain'left));
				if is_index then
					target_index := to_integer(domain);
				else
					target_index := 0;
				end if;
			end if;

			for l in object'range loop             -- Avoid synthesizer loop warnings
				exit when position > object'right;   -- Avoid synthesizer loop warnings
			
				skipws(object, position);
				case object(position) is
				when '['|'{' =>
					assert ((log_flags/log_locatevalue) mod 2=0)          --|note
						report indent("token open" & at(object,position)) --|note
						severity note;                                    --|note

					open_char := object(position);
					closed    := false;
					position  := position + 1;
				when ',' =>
					index := index + 1;
					assert ((log_flags/log_locatevalue) mod 2=0)           --|note
						report indent("token next" & at(object, position)) --|note
						severity note;                                     --|note

					position := position + 1;
				when ']' =>
					assert ((log_flags/log_locatevalue) mod 2=0)            --|note
						report indent("token close" & at(object, position)) --|note
						severity note;                                      --|note

					if closed then
						exit;
					end if;

					if open_char/='[' then
						assert false
							report "wrong close token " & at(object, position) & " opened by " & hdo_tostring(open_char)
							severity failure;
					end if;

					closed   := true;
					position := position + 1;
				when '}' =>
					assert ((log_flags/log_locatevalue) mod 2=0)            --|note
						report indent("token close" & at(object, position)) --|note
						severity note;                                      --|note

					if closed then
						assert false                                               --|note
							report indent("close path at " & at(object, position)) --|note
							severity note;                                         --|note
						exit;
					end if;
					if open_char/='{' then
						assert false
								report "wrong close path at " & at(object, position) & " opened by " & hdo_tostring(open_char)
							severity failure;
					end if;

					closed   := true;
					position := position + 1;
				when others =>
				end case;

				if not closed then 
					parse_tagvaluepathdefault(
						object,           position,
						tag_position,     tag_length, 
						value_position,   value_length, 
						path_position,    path_length, 
						default_position, default_length);
	
					assert ((log_flags/log_locatevalue) mod 2=0)                                                       --|note
							report indent("[" & hdo_tostring(index) & "]=" & field(object, value_position, value_length)) --|note
						severity note;                                                                                 --|note
				end if;

				if not is_index then
					assert ((log_flags/log_locatevalue) mod 2=0)                                                                                                --|note
						report indent("object requested path " & "domain=" & domain & " " & field("tag", object, tag_position, tag_length)) --|note
						severity note;                                                                                                                          --|note

					if tag_length/=0 then
						if compare_string(domain, object(tag_position to tag_position+tag_length-1)) then
							if closed then
								value_position := cur_val_pos;
								value_length   := cur_val_len;
							end if;
							has_parsed := true;
							exit;
						else
							tag_position   := position;
							tag_length     := 0;
							value_position := position;
							value_length   := 0;
						end if;
					else
						tag_position   := position;
						tag_length     := 0;
						value_position := position;
						value_length   := 0;

						if closed then
							assert ((log_flags/log_locatevalue) mod 2=0)                                             --|note
								report indent("domain not found : " & domain) --|note
								severity note;                                                                       --|note
							exit;
						end if;
					end if;
				elsif target_index <= index then
					if closed then
						value_position := cur_val_pos;
						value_length   := cur_val_len;
					end if;
					has_parsed := true;

					assert ((log_flags/log_locatevalue) mod 2=0)                                --|note
						report indent("object index" & field(object, tag_position, tag_length)) --|note
						severity note;                                                          --|note
					exit;
				elsif closed then
					tag_position   := position;
					tag_length     := 0;
					value_position := position;
					value_length   := 0;

					assert ((log_flags/log_locatevalue) mod 2=0)                                                 --|note
						report indent("out of range domain=" & domain) --|note
						severity note;                                                                           --|note
					exit;
				end if;

			end loop;

			assert ((log_flags/log_locatevalue) mod 2=0)                      --|note
				report indent("tag" & field(object,tag_position, tag_length)) --|note
				severity note;                                                --|note
			assert ((log_flags/log_locatevalue) mod 2=0)                            --|note
				report indent("value" & field(object,value_position, value_length)) --|note
				severity note;                                                      --|note

			assert ((log_flags/log_locatevalue) mod 2=0) --|note
				report indent("#locatevalue")            --|note
				severity note;                           --|note
	
		end;

	begin

		assert ((log_flags/log_resolve) mod 2=0) --|note
			report indent("@resolve")            --|note
			severity note;                       --|note

		result_in_path  := false;
		matched_default := false;
		object_has_path := false;
		object_has_def  := false;
		obj_missed      := false;

		object_position := object'left;
		parse_tagvaluepathdefault(
			object,         object_position,
			tag_position,     tag_length, 
			value_position,   value_length, 
			path_position,    path_length, 
			default_position, default_length);

		object_has_path  := path_length /= 0;
		object_has_def   := default_length /= 0;
		has_parsed       := true;
		elem_path_pos    := path_position;
		elem_path_len    := path_length;
		elem_default_pos := default_position;
		elem_default_len := default_length;

		assert ((log_flags/log_resolve) mod 2=0)                                       --|note
			report indent("tag" & field(object, tag_position, tag_length))             --|note
			severity note;                                                             --|note
		assert ((log_flags/log_resolve) mod 2=0)                                       --|note
			report indent("path" & field(object, path_position, path_length))          --|note
			severity note;                                                             --|note
		assert ((log_flags/log_resolve) mod 2=0)                                       --|note
			report indent("value" & field(object, value_position, value_length))       --|note
			severity note;                                                             --|note
		assert ((log_flags/log_resolve) mod 2=0)                                       --|note
			report indent("default" & field(object, default_position, default_length)) --|note
			severity note;                                                             --|note

		object_position := value_position;
		if object_has_path then
			for i in object'range loop -- Avoid synthesizes tools loop-warnings
				parse_domain(object, path_position, domain_position, domain_length);
				exit when domain_length=0;

				assert ((log_flags/log_resolve) mod 2=0)                                   --|note
					report indent(field("domain", object, domain_position, domain_length)) --|note
					severity note;                                                         --|note

				locate_value(
					object, object_position,
					object(domain_position to domain_position+domain_length-1),
					false, 0, has_parsed,
					tag_position, tag_length,
					value_position, value_length,
					elem_path_pos, elem_path_len,
					elem_default_pos, elem_default_len);
				if not has_parsed then 

					assert ((log_flags/log_resolve) mod 2=0)                                                           --|note
						report indent("invalid path     : " & field("domain", object, domain_position, domain_length)) --|note
						severity note;                                                                                 --|note
					assert ((log_flags/log_resolve) mod 2=0)                                      --|note
						report indent(field("default", object, default_position, default_length)) --|note
						severity note;                                                            --|note
					assert ((log_flags/log_resolve) mod 2=0)                                      --|note
							report indent("object_position  : " & hdo_tostring(object_position))    --|note
						severity note;                                                            --|note
					assert ((log_flags/log_resolve) mod 2=0)                                      --|note
							report indent("default_position : " & hdo_tostring(default_position))   --|note
						severity note;                                                            --|note
					assert ((log_flags/log_resolve) mod 2=0)                                      --|note
							report indent("default_length   : " & hdo_tostring(default_length))   --|note
						severity note;                                                            --|note

					value_position  := default_position;
					value_length    := default_length;
					object_position := value_position;
					obj_missed      := true;
					exit;
				end if;

				assert ((log_flags/log_resolve) mod 2=0)                                --|note
					report indent(field("path", object,domain_position, domain_length)) --|note
					severity note;                                                      --|note
				assert ((log_flags/log_resolve) mod 2=0)                                --|note
					report indent(field("value",object, value_position, value_length))  --|note
					severity note;                                                      --|note

				object_position := tag_position;
			end loop;
		end if;

		if index_lookup and not obj_missed and not object_has_def then
			object_has_path := true;
			locate_value(
				object, object_position,
				"0",
				true, integer(index_value), has_parsed,
				tag_position, tag_length,
				value_position, value_length,
				elem_path_pos, elem_path_len,
				elem_default_pos, elem_default_len);
			if not has_parsed then
				value_length := 0;
			else
				object_position := tag_position;
			end if;
		elsif path'length/=0 and not object_has_def then
			p_pos := path'left;
			parse_path(path, p_pos, p_path_position, p_path_length);
			skipws(path, p_pos);
			p_default_pos := p_pos + 1;
			p_default_len := 0;
			if p_pos <= path'right then
				if path(p_pos)='=' then
					p_default_len := path'right - p_pos;
				end if;
			end if;

			if obj_missed then
				if p_default_len/=0 then
					result_in_path  := true;
					matched_default := true;
					value_position  := p_default_pos;
					value_length    := p_default_len;
					p_pos           := p_default_pos;
				end if;
			elsif p_path_length/=0 then
				object_has_path := true;
				for i in path'range loop -- Avoid synthesizes tools loop-warnings
					parse_domain(path, p_path_position, domain_position, domain_length);
					exit when domain_length=0;

					locate_value(
						object, object_position,
						path(domain_position to domain_position+domain_length-1),
						false, 0, has_parsed,
						tag_position, tag_length,
						value_position, value_length,
						elem_path_pos, elem_path_len,
						elem_default_pos, elem_default_len);
					if not has_parsed then
						if p_default_len/=0 then
							result_in_path  := true;
							matched_default := true;
							value_position  := p_default_pos;
							value_length    := p_default_len;
							p_pos           := p_default_pos;
						end if;
						exit;
					end if;
					object_position := tag_position;
				end loop;
			end if;
		end if;

		if matched_default then
			parse_tagvaluepathdefault(
				path,             p_pos,
				tag_position,     tag_length, 
				value_position,   value_length, 
				path_position,    path_length,
				default_position, default_length);
		elsif object_has_path and value_length/=0 and not has_parsed then
			assert ((log_flags/log_resolve) mod 2=0)                                      --|note
				report indent(field("default", object, default_position, default_length)) --|note
				severity note;                                                            --|note
			assert ((log_flags/log_resolve) mod 2=0)                                      --|note
				report indent(field("value", object, value_position, value_length))       --|note
				severity note;                                                            --|note

			parse_tagvaluepathdefault(
				object,           object_position,
				tag_position,     tag_length, 
				value_position,   value_length, 
				path_position,    path_length,
				default_position, default_length);
		end if;

		if matched_default then                                                    --|note
			assert ((log_flags/log_resolve) mod 2=0)                               --|note
				report indent(field("tag",   path, tag_position,  tag_length))     --|note
				severity note;                                                     --|note
			assert ((log_flags/log_resolve) mod 2=0)                               --|note
				report indent(field("value", path, value_position, value_length))  --|note
				severity note;                                                     --|note
		else                                                                       --|note
			assert ((log_flags/log_resolve) mod 2=0)                               --|note
				report indent(field("tag",   object, tag_position,  tag_length))   --|note
				severity note;                                                     --|note
			assert ((log_flags/log_resolve) mod 2=0)                               --|note
				report indent(field("value", object, value_position, value_length))--|note
				severity note;                                                     --|note
		end if;                                                                    --|note

		assert ((log_flags/log_resolve) mod 2=0) --|note
			report indent("#resolve")            --|note
			severity note;                       --|note
	end;

	procedure resolve (
		constant object           : in    string;
		variable value_position   : inout positive;
		variable value_length     : inout natural;
		variable tag_position     : inout positive;
		variable tag_length       : inout natural) is
		variable result_in_path : boolean;
	begin
		resolve_impl(object, "", false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
	end;

	impure --|note
	function resolve (
		constant object : string;
		constant path   : string)
		return string is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(object, path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length/=0 then
			if result_in_path then
				return path(value_position to value_position+value_length-1);
			else
				return object(value_position to value_position+value_length-1);
			end if;
		else
			return "";
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string;
		constant path   : string)
		return boolean is
		constant true_value     : string := "true";
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(object, path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length/=true_value'length then          -- avoid synthesizes tools length-warnings
			return false;
		elsif result_in_path then
			return path(value_position to value_position+value_length-1)=true_value;
		else
			return object(value_position to value_position+value_length-1)=true_value;
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string;
		constant path   : string)
		return integer is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(object, path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			assert false
				report "missing or out-of-range value for path " & path
				severity failure;
			return 0;
		elsif result_in_path then
			return to_integer(path(value_position to value_position+value_length-1));
		else
			return to_integer(object(value_position to value_position+value_length-1));
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string;
		constant path   : string)
		return real is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(object, path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			return 0.0;
		elsif result_in_path then
			return to_real(path(value_position to value_position+value_length-1));
		else
			return to_real(object(value_position to value_position+value_length-1));
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string;
		constant path   : string)
		return std_logic_vector is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(object, path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			return "X";
		elsif result_in_path then
			return to_stdlogicvector(escaped(path(value_position to value_position+value_length-1)));
		else
			return to_stdlogicvector(escaped(object(value_position to value_position+value_length-1)));
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string)
		return string is
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		if value_length/=0 then
			return object(value_position to value_position+value_length-1);
		else
			return "";
		end if;
	end;

	impure --|note
	function resolve (
		constant object : string)
		return boolean is
		constant true_value     : string := "true";
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		if value_length/=true_value'length then          -- avoid synthesizes tools length-warnings
			return false;
		elsif object(value_position to value_position+value_length-1)/=true_value then
			return false;
		end if;
		return true;
	end;

	impure --|note
	function resolve (
		constant object : string)
		return integer is
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		return to_integer(object(value_position to value_position+value_length-1));
	end;

	impure --|note
	function resolve (
		constant object : string)
		return real is
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			return 0.0;
		end if;
		return to_real(object(value_position to value_position+value_length-1));
	end;

	impure --|note
	function resolve (
		constant object : string)
		return std_logic_vector is
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			return "X";
		end if;
		return to_stdlogicvector(escaped(object(value_position to value_position+value_length-1)));
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return boolean is
	begin
		return resolve(string(object), path);
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return integer is
		variable retval : integer;
	begin
		retval := resolve(string(object), path);
		return retval;
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return real is
	begin
		return resolve(string(object), path);
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return std_ulogic is
		function scan_stdulogic (
			constant value  : string;
			constant vpos   : positive;
			constant vlen   : natural)
			return std_ulogic is
			variable quote  : character := NUL;
			variable bkslh  : boolean := false;
			variable c      : character;
		begin
			for i in vpos to vpos+vlen-1 loop
				c := value(i);
				if bkslh then
					return to_stdulogic(c);
				elsif quote/=NUL then
					if not (c=quote or c='\') then
						return to_stdulogic(c);
					end if;
				elsif not (c=''' or c='"' or c='\' or isws(c)) then
					return to_stdulogic(c);
				end if;
				if c='\' then
					bkslh := true;
				elsif quote=NUL and (c=''' or c='"') then
					quote := c;
				elsif c=quote then
					quote := NUL;
				end if;
			end loop;
			return 'X';
		end;

		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(string(object), path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length=0 then
			return 'X';
		elsif result_in_path then
			return scan_stdulogic(path, value_position, value_length);
		else
			return scan_stdulogic(string(object), value_position, value_length);
		end if;
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return std_logic_vector is
	begin
		return resolve(string(object), path);
	end;

	function first_of (
		constant value : string)
		return character is
	begin
		return value(value'left);
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return character is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(string(object), path, false, 0, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length/=0 then
			if result_in_path then
				if path(value_position)=''' or path(value_position)='"' then
					return first_of(escaped(path(value_position to value_position+value_length-1)));
				end if;
			elsif object(value_position)=''' or object(value_position)='"' then
				return first_of(escaped(object(value_position to value_position+value_length-1)));
			end if;
		end if;
		if result_in_path then
			if path(value_position)='\' then
				return path(value_position+1);
			end if;
			return path(value_position);
		else
			if object(value_position)='\' then
				return object(value_position+1);
			end if;
			return object(value_position);
		end if;
	end;

	impure --|note
	function "**" (
		constant object : hdo;
		constant path   : string)
		return hdo is
	begin
		return resolve(string(object), path);
	end;

	impure --|note
	function "**" (
		constant object   : hdo;
		constant position : natural)
		return hdo is
		variable result_in_path : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve_impl(string(object), "", true, position, result_in_path, value_position, value_length, tag_position, tag_length);
		if value_length/=0 then
			return object(value_position to value_position+value_length-1);
		else
			return "";
		end if;
	end;

	impure --|note
	function tag (
		constant object : hdo)
		return string is
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		resolve (object, value_position, value_length, tag_position, tag_length);
		return object(tag_position to tag_position+tag_length-1);
	end;

	procedure escaped (
		variable retval : inout string;
		variable length : inout natural;
		constant object : in    string) is
		variable quote  : character;
		variable bkslh  : boolean;
	begin
		length := 0;
		quote  := NUL;
		bkslh  := false;
		for i in object'range loop
			if bkslh then
				retval(retval'left+length) := object(i);
				length := length + 1;
			elsif quote/=NUL then
				if not (object(i)=quote or object(i)='\') then
					retval(retval'left+length) := object(i);
					length := length + 1;
				end if;
			elsif not (object(i)=''' or object(i)='"' or object(i)='\' or isws(object(i))) then
				retval(retval'left+length) := object(i);
				length := length + 1;
			end if;
			if bkslh then
				bkslh := false;
			elsif object(i)='\' then
				bkslh := true;
			elsif quote=NUL and (object(i)=''' or object(i)='"') then
				quote := object(i);
			elsif object(i)=quote then
				quote := NUL;
			end if;
		end loop;
	end;

	function escaped (
		constant object : string)
		return string is
		variable length : natural;
		variable retval : string(1 to object'length);
		variable quote  : character;
		variable bkslh  : boolean;
		variable c      : character;
	begin
		for i in object'range loop
			c := object(i);
			if c=''' or c='"' or c='\' or isws(c) then
				length := i-object'left;
				if length > 0 then
					retval(1 to length) := object(object'left to i-1);
				end if;
				quote  := NUL;
				bkslh  := false;
				for j in i to object'right loop
					c := object(j);
					if bkslh then
						retval(length+1) := c;
						length := length + 1;
						bkslh := false;
					elsif quote/=NUL then
						if not (c=quote or c='\') then
							retval(length+1) := c;
							length := length + 1;
						end if;
						if c='\' then
							bkslh := true;
						elsif c=quote then
							quote := NUL;
						end if;
					else
						if not (c=''' or c='"' or c='\' or isws(c)) then
							retval(length+1) := c;
							length := length + 1;
						end if;
						if c='\' then
							bkslh := true;
						elsif c=''' or c='"' then
							quote := c;
						end if;
					end if;
				end loop;
				if length/=0 then
					return retval(1 to length);
				else
					return "";
				end if;
			end if;
		end loop;
		return object;
	end;

	impure --|note
	function length(
		constant object : string)
		return natural is

		procedure count_elements (
			constant arg          : in    string;
			variable count        : inout natural;
			variable has_trailing : out   boolean) is
			variable depth       : natural := 0;
			variable quote       : character := NUL;
			variable slash       : boolean := false;
			variable root_open   : boolean := false;
			variable root_closed : boolean := false;
			variable token_seen  : boolean := false;
			variable scalar_seen : boolean := false;
			variable c           : character;
		begin
			count        := 0;
			has_trailing := false;
			for i in arg'range loop
				c := arg(i);
				if root_closed then
					if not isws(c) then
						has_trailing := true;
						exit;
					end if;
				elsif slash then
					slash := false;
					if depth=1 then
						token_seen := true;
					elsif depth=0 then
						scalar_seen := true;
					end if;
				elsif quote/=NUL then
					if c='\' then
						slash := true;
					elsif c=quote then
						quote := NUL;
					end if;
					if depth=1 then
						token_seen := true;
					elsif depth=0 then
						scalar_seen := true;
					end if;
				else
					case c is
					when '\' =>
						slash := true;
						if depth=1 then
							token_seen := true;
						elsif depth=0 then
							scalar_seen := true;
						end if;
					when '''|'"' =>
						quote := c;
						if depth=1 then
							token_seen := true;
						elsif depth=0 then
							scalar_seen := true;
						end if;
					when '{'|'[' =>
						depth := depth + 1;
						if depth=1 then
							root_open := true;
						elsif depth=2 then
							token_seen := true;
						end if;
					when '}'|']' =>
						if depth > 0 then
							depth := depth - 1;
							if depth=0 and root_open then
								root_closed := true;
							end if;
						end if;
					when ',' =>
						if depth=1 then
							if token_seen then
								count := count + 1;
								token_seen := false;
							end if;
						elsif depth=0 then
							scalar_seen := true;
						end if;
					when ' '|HT|LF|CR|FF =>
					when others =>
						if depth=1 then
							token_seen := true;
						elsif depth=0 then
							scalar_seen := true;
						end if;
					end case;
				end if;
			end loop;

			if root_open then
				if token_seen then
					count := count + 1;
				end if;
			elsif scalar_seen then
				count := 1;
			end if;
		end;

		variable count          : natural;
		variable has_trailing   : boolean;
		variable value_position : positive;
		variable value_length   : natural;
		variable tag_position   : positive;
		variable tag_length     : natural;
	begin
		count_elements(object, count, has_trailing);
		if has_trailing then
			resolve(object, value_position, value_length, tag_position, tag_length);
			if value_length=0 then
				return 0;
			end if;
			count_elements(object(value_position to value_position+value_length-1), count, has_trailing);
		end if;
		return count;
	end;

end;
