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
use hdl4fpga.base.all;

entity sio_decode is
	generic (
		rids : string);
	port (
		clk        : in  std_logic;
		frm        : in  std_logic;
		irdy       : in  std_logic;
		trdy       : out std_logic;
		data       : in  std_logic_vector;
		
		rid_act    : in  std_logic;
		len_act    : in  std_logic := '0';
		pyl_act    : in  std_logic := '1';

		len_frms   : out std_logic_vector(0 to length(rids)-1);
		len_acts   : out std_logic_vector(0 to length(rids)-1);
		len_irdys  : out std_logic_vector(0 to length(rids)-1);
		len_trdys  : in  std_logic_vector(0 to length(rids)-1) := (others => '1');

		pyl_frms   : out std_logic_vector(0 to length(rids)-1);
		pyl_acts   : out std_logic_vector(0 to length(rids)-1);
		pyl_irdys  : out std_logic_vector(0 to length(rids)-1);
		pyl_trdys  : in  std_logic_vector(0 to length(rids)-1) := (others => '1'));

end;

architecture beh of sio_decode is
	constant length   : natural := length(rids);
begin
	process (frm, irdy, rid_act, len_act, pyl_act, len_trdys, pyl_trdys, clk)
		variable rid : unsigned(8-1 downto 0);
	begin
		if rising_edge(clk) then
			if rid_act='1' then
				rid(data'reverse_range) := reverse(unsigned(data));
				rid := rotate_right(rid, data'length);
			end if;
		end if;
		pyl_frms  <= (others => '0');
		pyl_acts  <= (others => '0');
		pyl_irdys <= (others => '0');
		len_frms  <= (others => '0');
		len_acts  <= (others => '0');
		len_irdys <= (others => '0');
		trdy      <= irdy;
		for i in 0 to length-1 loop
			if hdo(rids)**("["&natural'image(i)&"]")=std_logic_vector(rid) then
				len_frms(i)  <= frm  and len_act;
				len_acts(i)  <= len_act;
				len_irdys(i) <= irdy and len_act;
				pyl_frms(i)  <= frm  and pyl_act;
				pyl_acts(i)  <= pyl_act;
				pyl_irdys(i) <= irdy and pyl_act;
				trdy <= (len_trdys(i) and len_act) or ((pyl_act or not len_act) and pyl_trdys(i));
			end if;
		end loop;
	end process;
end;
