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
use hdl4fpga.videopkg.all;
use hdl4fpga.xc7a_profiles.all;

library unisim;
use unisim.vcomponents.all;

architecture ser_debug of arty is

	constant presets : string := "["                                                              &
		"hdmi: {"                                                                                 &
			"io_link: io_ipoe,"                                                                   &
			"video:{"                                                                             &
				"dcm:"     & string'(hdl4fpga.xc7a_profiles.video_dcm(".'100mhz'.'64mhz'"))       & ',' &
				"timings:" & string'(hdl4fpga.videopkg.timings_db**".'1280x720'.'@60'.'64mhz'")   & ',' &
				"gear:"    & "2"                                                                  & ',' &
				"pixel:"   & "{R:8,G:8,B:8}}}"                                                    & ',' &
		"vga: {"                                                                                  &
			"io_link:"     & "io_ipoe"                                                            & ',' &
			"video:{"                                                                             &
				"dcm:{"                                                                           &
					"clkfbout_mult_f:"   & "12"                                                   & ',' &
					"clkout0_divide_f:"  & "8"                                                    & ',' &
					"freq_in: 100.0e6}"                                                           & ',' &
				"timings:" & string'(hdl4fpga.videopkg.timings_db**".'1920x1080'.'@60'.'150mhz'") & ',' &
				"pixel:"   & "{R:1,G:1,B:1}}}]";


	constant settings : string := hdo(presets)**".hdmi";
	constant video_settings : string := hdo(settings)**".video";
	constant io_link  : string := settings**".io_link";

	alias sys_clk is gclk100;

	signal so_frm          : std_logic;
	signal so_irdy         : std_logic := '0';
	signal so_trdy         : std_logic := '1';
	signal so_data         : std_logic_vector(0 to 8-1);
	signal si_frm          : std_logic := '0';
	signal si_irdy         : std_logic := '1';
	signal si_trdy         : std_logic := '1';
	signal si_data         : std_logic_vector(0 to 8-1);

	signal videoio_clk     : std_logic;
	signal video_clk       : std_logic;
	signal video_clkx2     : std_logic;
	signal video_shift_clk : std_logic;
	signal video_lck       : std_logic;
	signal video_hzsync    : std_logic;
	signal video_vtsync    : std_logic;
	signal video_pixel     : std_logic_vector(settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1 downto 0);
	signal dvid_crgb       : std_logic_vector(4*hdo(settings)**".video.gear=2"-1 downto 0);


	signal tp  : std_logic_vector(1 to 32);

begin

	process (sys_clk)
		variable div : unsigned(0 to 1) := (others => '0');
	begin
		if rising_edge(sys_clk) then
			div := div + 1;
			eth_ref_clk <= div(0);
		end if;
	end process;

	videodcm_i : entity hdl4fpga.xc7a_videodcm
	generic map(
		settings => video_settings)
	port map(
		clk             => sys_clk,
		video_clkx2     => video_clkx2,
		video_shift_clk => video_shift_clk,
		video_clk       => video_clk);

	ipoe_g : if io_link="io_ipoe" generate
		signal mii_rxd  : std_logic_vector(eth_rxd'range);
		signal mii_rxdv : std_logic;
		signal mii_txd  : std_logic_vector(eth_rxd'range);
		signal mii_txen : std_logic;
	begin
		process(eth_rx_clk)
		begin
			if rising_edge(eth_rx_clk) then
				mii_rxdv <= eth_rx_dv;
				mii_rxd  <= eth_rxd; 
			end if;
		end process;

		mii_e : entity hdl4fpga.link_mii
		generic map (
			rmii_enable => false,
			hwaddr   => x"00_40_00_01_02_03",
			ipv4addr => aton("192.168.0.14"),
			n        => eth_rxd'length)
		port map (
--			tp       => tp,
			si_frm   => si_frm,
			si_irdy  => si_irdy,
			si_trdy  => si_trdy,
			si_data  => si_data,
		
			so_frm   => so_frm,
			so_irdy  => so_irdy,
			so_trdy  => so_trdy,
			so_data  => so_data,
			dhcp_btn => btn0,

			mii_txc  => eth_tx_clk,
			mii_txen => mii_txen,
			mii_txd  => mii_txd,

			mii_rxc  => eth_rx_clk,
			mii_rxdv => mii_rxdv, 
			mii_rxd  => mii_rxd);   

			tp(1) <= mii_txen;
			tp(2) <= mii_txen;
			tp(3 to 3+4-1) <= mii_txd;

		process(eth_tx_clk)
		begin
			if rising_edge(eth_tx_clk) then
				eth_tx_en <= mii_txen;
				eth_txd   <= mii_txd;
			end if;
		end process;

	end generate;

	ddrio_b : block
	begin
		obufds_i : obufds
		generic map (
			iostandard => "DIFF_SSTL135")
		port map (
			i  => '0',
			o  => ddr3_clk_p,
			ob => ddr3_clk_n);

		dqs_g : for i in ddr3_dqs_p'range generate
			iobuf_i : iobufds
			generic map (
				iostandard => "DIFF_SSTL135")
			port map (
				t   => 'Z',
				i   => '0',
				io  => ddr3_dqs_p(i),
				iob => ddr3_dqs_n(i));
		end generate;

	end block;

	ser_debug_e : entity hdl4fpga.ser_debug
	generic map (
		settings => hdo(settings)**".video")
	port map (
		ser_clk      => eth_rx_clk, 
		ser_frm      => tp(1), 
		ser_irdy     => tp(2),
		ser_data     => tp(3 to 3+4-1), 
		
		video_clk    => video_clk,
		video_shift_clk => video_shift_clk,
		video_hzsync => video_hzsync,
		video_vtsync => video_vtsync,
		video_pixel  => video_pixel,
		dvid_crgb    => dvid_crgb);

	process (video_clk)
	begin
		if rising_edge(video_clk) then
			ja(1)  <= video_pixel(settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1);
			ja(2)  <= video_pixel(settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1);
			ja(3)  <= video_pixel(settings**".video.pixel.B=8"-1);
			ja(4)  <= video_hzsync;
			ja(10) <= video_vtsync;
		end if;
	end process;

	hdmi_g : if integer'(hdo(settings)**".video.gear=1") > 1 generate
		signal q : std_logic_vector(0 to 4-1);
		signal p : std_logic_vector(q'range);
		signal n : std_logic_vector(p'range);
		signal crgb : std_logic_vector(4*hdo(settings)**".video.gear=2"-1 downto 0);
	begin
		crgb <= not reverse(dvid_crgb,2);
		oddr_i : entity hdl4fpga.ogbx
		generic map (
			device => hdo(settings)**".sdram.phy_data.device",
			size   => 4,
			gear   => hdo(settings)**".video.gear")
		port map (
			clk   => video_clkx2,
			clkx2 => video_clkx2,
			d     => crgb,
			q     => q);

		obufds_g : for i in q'range generate
			obufds_i : obufds
			generic map (
				iostandard => "TMDS_33",
				slew => "FAST")
			port map (
				i  => q(i),
				o  => p(i),
				ob => n(i));
		end generate;
		(jb(9),  jb(1), jb(3), jb(7)) <= p;
		(jb(10), jb(2), jb(4), jb(8)) <= n;

	end generate;

	eth_rstn <= '1';
	eth_mdc  <= '0';
	eth_mdio <= '0';
end;
