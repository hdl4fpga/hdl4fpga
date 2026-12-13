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
use hdl4fpga.ipoepkg.all;

entity sio_udp is
	generic (
		latency    : natural := 0;
		ipv4addr   : std_logic_vector(0 to 32-1) := aton("192.168.0.14");
		hwaddr     : std_logic_vector := x"00_40_00_01_02_03");
	port (
		dhcpcd_req : in  std_logic := '0';
		dhcpcd_rdy : buffer std_logic := '0';

		miirx_clk  : in  std_logic;
		miirx_frm  : in  std_logic;
		miirx_irdy : in  std_logic;
		miirx_trdy : out std_logic := '1';
		miirx_data : in  std_logic_vector;
		fcs_sb     : buffer std_logic;
		fcs_vld    : buffer std_logic;

		miitx_clk  : in  std_logic;
		miitx_frm  : buffer std_logic;
		miitx_irdy : buffer std_logic;
		miitx_trdy : in  std_logic := '1';
		miitx_data : out std_logic_vector;

		so_clk     : in  std_logic;
		so_frm     : buffer std_logic;
		so_irdy    : buffer std_logic;
		so_trdy    : in  std_logic;
		so_data    : buffer std_logic_vector;

		si_clk     : in  std_logic;
		si_frm     : in  std_logic;
		si_irdy    : in  std_logic;
		si_trdy    : buffer std_logic;
		si_data    : in  std_logic_vector;

		tp         : out std_logic_vector(1 to 32));
end;

architecture struct of sio_udp is

	signal udppylrx_frm  : std_logic;
	signal udppylrx_irdy : std_logic;
	signal udppylrx_trdy : std_logic := '1';
	signal udppylrx_data : std_logic_vector(miitx_data'range);

	signal srzrx_frm     : std_logic;
	signal srzrx_irdy    : std_logic;
	signal srzrx_trdy    : std_logic;
	signal srzrx_data    : std_logic_vector(so_data'range);

	signal pylrx_frm     : std_logic;
	signal pylrx_irdy    : std_logic;
	signal pylrx_trdy    : std_logic;
	signal pylrx_data    : std_logic_vector(so_data'range);

	signal srztx_frm     : std_logic;
	signal srztx_irdy    : std_logic;
	signal srztx_trdy    : std_logic;
	signal srztx_data    : std_logic_vector(si_data'range);

	signal udppyltx_frm  : std_logic := '0';
	signal udppyltx_irdy : std_logic;
	signal udppyltx_trdy : std_ulogic;
	signal udppyltx_data : std_logic_vector(miitx_data'range);

	signal pylfcs_sb     : std_logic;
	signal pylfcs_vld    : std_logic;
   
	constant si_frame    : string := "{header:16}";
	signal si_acts       : std_logic_vector(0 to length(si_frame));
	signal si_frms       : std_logic_vector(si_acts'range);
	signal si_irdys      : std_logic_vector(si_acts'range);
	signal si_trdys      : std_logic_vector(si_acts'range) := (others => '-');

	signal tp_mii : std_logic_vector(1 to 32);
begin

	miiipoe_i : entity hdl4fpga.mii_ipoe
	generic map (
		hwaddr        => hwaddr,
		ipv4addr      => ipv4addr)
	port map (
		tp            => tp_mii,
		dhcpcd_req    => dhcpcd_req,
		dhcpcd_rdy    => dhcpcd_rdy,

		miirx_clk     => miirx_clk,
		miirx_frm     => miirx_frm,
		miirx_irdy    => miirx_irdy,
		miirx_data    => miirx_data,
		fcs_sb        => fcs_sb,
		fcs_vld       => fcs_vld,

		udppylrx_frm  => udppylrx_frm,
		udppylrx_irdy => udppylrx_irdy,
		udppylrx_trdy => udppylrx_trdy,
		udppylrx_data => udppylrx_data,

		udppyltx_frm  => udppyltx_frm,
		udppyltx_irdy => udppyltx_irdy,
		udppyltx_trdy => udppyltx_trdy,
		udppyltx_data => udppyltx_data,

		miitx_clk     => miitx_clk,
		miitx_frm     => miitx_frm,
		miitx_irdy    => miitx_irdy,
		miitx_trdy    => miitx_trdy,
		miitx_data    => miitx_data);

--tp(1) <= udppylrx_frm;
--tp(2) <= udppylrx_irdy and udppylrx_trdy;
--tp(3 to 3+udppylrx_data'length-1) <= udppylrx_data;

	rxserlzr_e : entity hdl4fpga.serlzr
	generic map (
		lsdfirst => false)
	port map (
		src_clk  => miirx_clk,
		src_frm  => udppylrx_frm,
		src_irdy => udppylrx_irdy,
		src_trdy => udppylrx_trdy,
		src_data => udppylrx_data,
		dst_clk  => so_clk,
--		dst_frm  => srzrx_frm,
		dst_irdy => srzrx_irdy,
		dst_trdy => srzrx_trdy,
		dst_data => srzrx_data);

	process (so_clk)
	begin
		if rising_edge(so_clk) then
			srzrx_frm <= udppylrx_frm;
		end if;
	end process;

-- tp(1) <= srzrx_frm;
-- tp(2) <= srzrx_irdy and srzrx_trdy;
-- tp(3 to 3+srzrx_data'length-1) <= srzrx_data;

	rxpack_e : entity hdl4fpga.sio_pack
	port map (
		sio_clk => so_clk,
		si_frm  => srzrx_frm,
		si_rid  => x"00",
		si_len  => std_logic_vector(to_unsigned(summation(hdo(frames)**".format.pyl")/8-1,8)),
		si_irdy => srzrx_irdy,
		si_trdy => srzrx_trdy,
		si_data => srzrx_data,

		so_frm  => pylrx_frm,
		so_irdy => pylrx_irdy,
		so_trdy => pylrx_trdy,
		so_data => pylrx_data);

	process (miirx_clk)
		variable vld : std_logic;
		variable sb  : std_logic;
	begin
		if rising_edge(miirx_clk) then
			if fcs_sb='1' then
				vld := fcs_vld;
				sb  := '1';
			elsif sb='0' then
				pylfcs_vld <= '0';
				pylfcs_sb  <= '0';
			elsif pylrx_frm='0' then
				pylfcs_vld <= vld;
				pylfcs_sb  <= sb;
				vld := '0';
				sb  := '0';
			end if;
		end if;
	end process;

	si_decode_i : entity hdl4fpga.frame_decode
	generic map (
		frame => si_frame,
		size  => si_data'length)
	port map (
		clk   => si_clk,
		frm   => si_frm,
		irdy  => si_irdy,
		trdy  => si_trdy,
		acts  => si_acts,
		frms  => si_frms,
		irdys => si_irdys,
		trdys => si_trdys);
	si_trdys(0) <= si_irdy;

--  tp(1) <= pylrx_frm;
--  tp(2) <= pylrx_irdy and pylrx_trdy;
--  tp(3 to 3+pylrx_data'length-1) <= pylrx_data;

--	tp(1) <= so_frm or pylrx_frm;
--	tp(2) <= (so_irdy and so_trdy) or (pylrx_irdy and pylrx_trdy);
--	tp(3 to 3+so_data'length-1) <= so_data when so_frm='1' else pylrx_data;

--	tp(1) <= srztx_frm or pylrx_frm;
--	tp(2) <= (srztx_irdy and srztx_trdy) or (pylrx_irdy and pylrx_trdy);
--	tp(3 to 3+srztx_data'length-1) <= srztx_data when srztx_frm='1' else pylrx_data;

	tp(1) <= si_frm or pylrx_frm;
	tp(2) <= (si_irdy and si_trdy) or (pylrx_irdy and pylrx_trdy);
	tp(3 to 3+si_data'length-1) <= si_data when si_frm='1' else pylrx_data;

	sio_flow_e : entity hdl4fpga.sio_flow
	port map (
--		tp => tp,
		rx_clk  => miirx_clk,
		rx_frm  => pylrx_frm,
		rx_irdy => pylrx_irdy,
		rx_trdy => pylrx_trdy,
		rx_data => pylrx_data,
		fcs_sb	=> pylfcs_sb,
		fcs_vld => pylfcs_vld,

		so_clk  => so_clk,
		so_frm  => so_frm,
		so_irdy => so_irdy,
		so_trdy => so_trdy,
		so_data => so_data,

		si_clk  => si_clk,
		si_frm  => si_frms(1),
		si_irdy => si_irdys(1),
		si_trdy => si_trdys(1),
		si_data => si_data,

		tx_clk  => miitx_clk,
		tx_frm  => srztx_frm,
		tx_irdy => srztx_irdy,
		tx_trdy => srztx_trdy,
		tx_data => srztx_data);

	txserlzr_e : entity hdl4fpga.serlzr
	generic map (
		lsdfirst => false)
	port map (
		src_clk  => si_clk,
		src_frm  => srztx_frm,
		src_irdy => srztx_irdy,
		src_trdy => srztx_trdy,
		src_data => srztx_data,
		dst_clk  => miitx_clk,
		dst_frm  => udppyltx_frm,
		dst_irdy => udppyltx_irdy,
		dst_trdy => udppyltx_trdy,
		dst_data => udppyltx_data);

--	tp(1) <= udppyltx_frm;
--	tp(2) <= udppyltx_irdy and udppyltx_trdy;
--	tp(3 to 3+udppyltx_data'length-1) <= udppyltx_data;

end;
