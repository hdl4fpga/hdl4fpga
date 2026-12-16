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
use hdl4fpga.hdo.all;
use hdl4fpga.sdrampkg.all;
use hdl4fpga.ipoepkg.all;
use hdl4fpga.ecp5_profiles.all;

library ecp5u;
use ecp5u.components.all;

architecture graphics of ulx3s is

	constant settings : string := "{"                                                               &
		"io_link: io_ipoe,"                                                                         &
		"video:{"                                                                                   &
--			"dcm:"          & string'(hdl4fpga.ecp5_profiles.video_dcm(".'25mhz'.'40mhz'", 36.0e6)) & ',' &
			"dcm:"          & string'(hdl4fpga.ecp5_profiles.video_dcm(".'25mhz'.'98mhz'", 36.0e6)) & ',' &
			"videoio_freq:" & "36.0e6"                                                              & ',' &
			"gear:"         & "2"                                                                   & ',' &
--			"timings:"      & string'(hdl4fpga.videopkg.timings_db**".'800x600'.'@60'.'40mhz'")     & ',' &
			"timings:"      & string'(hdl4fpga.videopkg.timings_db**".'1600x900'.'@60'.'98mhz'")    & ',' &
			"pixel:{"                                                                               &
				"R:8"                                                                               & ',' &
				"G:8"                                                                               & ',' &
				"B:8}}"                                                                             & ',' &
		"sdram:{"                                                                                   &
			"dcm:"       & string'(hdl4fpga.ecp5_profiles.sdram_dcm(".'25mhz'.'200mhz'"))           & ',' &
			"chip_data:" & string'(hdo(sdram_db)**".MT48LC16M16MA2-7E")                             & ',' &
			"phy_data:"  & string'(hdo(phy_db)**".ecp5g1")                                          & ',' &
			"cl:"        & "'011'}}";

	constant io_link      : string  := settings**".io_link";
	constant baudrate     : natural := 3000000;

	alias sys_rst is fire1;
	alias sys_clk is clk_25mhz;

	signal video_clk       : std_logic;
	signal video_lck       : std_logic;
	signal video_shift_clk : std_logic;
	signal video_eclk      : std_logic;
	signal video_pixel     : std_logic_vector(settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1 downto 0);
	signal graphichs_crgb  : std_logic_vector(4*settings**".video.gear=2"-1 downto 0);
	signal videoio_clk     : std_logic;

	constant sdram_gear    : natural := hdo(settings)**".sdram.phy_data.orgz.gear";

	signal ctlr_rst        : std_logic;
	signal ctlr_clk        : std_logic;

	signal ctlrphy_rst     : std_logic;
	signal ctlrphy_cke     : std_logic;
	signal ctlrphy_cs      : std_logic;
	signal ctlrphy_ras     : std_logic;
	signal ctlrphy_cas     : std_logic;
	signal ctlrphy_we      : std_logic;
	signal ctlrphy_b       : std_logic_vector(sdram_ba'length-1 downto 0);
	signal ctlrphy_a       : std_logic_vector(sdram_a'length-1 downto 0);
	signal ctlrphy_dmo     : std_logic_vector(sdram_gear*sdram_dqm'length-1 downto 0);
	signal ctlrphy_dqi     : std_logic_vector(sdram_gear*sdram_d'length-1 downto 0);
	signal ctlrphy_dqt     : std_logic_vector(sdram_gear-1 downto 0);
	signal ctlrphy_dqo     : std_logic_vector(sdram_gear*sdram_d'length-1 downto 0);
	signal ctlrphy_sto     : std_logic_vector(sdram_gear-1 downto 0);
	signal ctlrphy_sti     : std_logic_vector(sdram_gear*sdram_dqm'length-1 downto 0);
	signal sdram_sti       : std_logic_vector(sdram_gear-1 downto 0);
	signal sdram_dqs       : std_logic_vector(sdram_dqm'length-1 downto 0);

	constant mem_size      : natural := 8*(1024*8);
	signal sio_clk         : std_logic;
	signal so_frm          : std_logic := '0';
	signal so_irdy         : std_logic;
	signal so_trdy         : std_logic;
	signal so_data         : std_logic_vector(0 to 8-1);
	signal si_frm          : std_logic;
	signal si_irdy         : std_logic;
	signal si_trdy         : std_logic;
	signal si_end          : std_logic;
	signal si_data         : std_logic_vector(0 to 8-1);

	constant monitor       : boolean := false;
	constant monitor2      : boolean := true;
	signal ser_clk         : std_logic;
	signal ser_frm         : std_logic;
	signal ser_irdy        : std_logic :='1';
	signal ser_data        : std_logic_vector(0 to setif(io_link="io_ipoe", 2,1)-1);
	signal monitor_crgb    : std_logic_vector(graphichs_crgb'range);
	signal monitor2_crgb   : std_logic_vector(graphichs_crgb'range);
	signal tp              : std_logic_vector(1 to 32);
begin

	videodcm_e : entity hdl4fpga.ecp5_videodcm
	generic map (
		settings     => settings**".video")
	port map (
		rst         => sys_rst,
		clk         => sys_clk,
		videoio_clk => videoio_clk,
		video_clk   => video_clk,
		video_shift_clk => video_shift_clk,
		video_eclk  => video_eclk,
		video_lck   => video_lck);

	sdramdcm_e  : entity hdl4fpga.ecp5_sdramdcm
	generic map (
		settings => "{" & 
			"dcm:"  & string'(settings**".sdram.dcm")      & ',' &
			"gear:" & string'(hdo(settings)**".sdram.phy_data.orgz.gear") & '}')
	port map (
		clk      => sys_clk,
		ctlr_rst => ctlr_rst,
		sclk     => ctlr_clk);

	process (ctlr_clk)
	begin
		if debug then
			sdram_dqs <= (others => ctlr_clk);
		else
			if sdram_freq(hdo(settings)**".sdram.dcm") <= 134.0e6 then
				sdram_dqs <= (others => ctlr_clk);
			else
				sdram_dqs <= (others => not ctlr_clk);
			end if;
		end if;
	end process;

	hdlc_g : if io_link="io_hdlc" generate
		constant uart_freq : real := 30.0e6;
		signal uart_clk : std_logic := '0';
	begin

		nodebug_g : if not debug generate
			uart_clk <= videoio_clk;
			sio_clk  <= videoio_clk;
		end generate;

		debug_g : if debug generate
			uart_clk <= not uart_clk after 0.1 ns /2;
			sio_clk  <= not uart_clk after 0.1 ns /2;
		end generate;

		hdlc_e : entity hdl4fpga.link_hdlc
		generic map (
			uart_freq => uart_freq,
			baudrate  => baudrate,
			mem_size  => mem_size)
		port map (
			sio_clk   => uart_clk,
			si_frm    => si_frm,
			si_irdy   => si_irdy,
			si_trdy   => si_trdy,
			si_end    => si_end,
			si_data   => si_data,
	
			so_frm    => so_frm,
			so_irdy   => so_irdy,
			so_trdy   => so_trdy,
			so_data   => so_data,
			uart_frm  => video_lck,
			uart_sin  => ftdi_txd,
			uart_sout => ftdi_rxd);

		ftdi_txden <= '1';
	end generate;

	usb_g : if io_link="io_usb" generate
		constant usb_oversampling : natural := 3;
	begin
		usb_fpga_pu_dp <= '1'; -- D+ pullup for USB1.1 device mode
		usb_fpga_pu_dn <= 'Z'; -- D- no pullup for USB1.1 device mode
		usb_fpga_dp    <= 'Z'; -- when up='0' else '0';
		usb_fpga_dn    <= 'Z'; -- when up='0' else '0';
		usb_fpga_bd_dp <= 'Z';
		usb_fpga_bd_dn <= 'Z';

		sio_clk  <= videoio_clk;

		usb_e : entity hdl4fpga.sio_dayusb
		generic map (
			usb_oversampling => usb_oversampling)
		port map (
			usb_clk   => videoio_clk,
			usb_dp    => usb_fpga_dp,
			usb_dn    => usb_fpga_dn,

			sio_clk   => sio_clk,
			si_frm    => si_frm,
			si_irdy   => si_irdy,
			si_trdy   => si_trdy,
			si_end    => si_end,
			si_data   => si_data,
	
			so_frm    => so_frm,
			so_irdy   => so_irdy,
			so_trdy   => so_trdy,
			so_data   => so_data);
	end generate;

	ipoe_g : if io_link="io_ipoe" generate
		alias md_btn    is fire1;
		alias dhcpc_btn is fire2;

		alias  rmii_clk  : std_logic is rmii_nintclk;
		signal rmii_rxdv : std_logic;
		signal rmii_rxd  : std_logic_vector(0 to 2-1);
		signal rmii_txen : std_logic;
		signal rmii_txd  : std_logic_vector(0 to 2-1);

		signal md_clk    : std_logic;
		signal md_req    : std_logic := '0';
		signal md_rdy    : std_logic := '0';
		signal md_t      : std_logic;

		signal fcs_sb    : std_logic;
		signal fcs_vld   : std_logic;
	begin

		mii_e : entity hdl4fpga.link_mii
		generic map (
			hwaddr     => x"00_40_00_01_02_03",
			ipv4addr   => aton("192.168.0.14"),
			n          => 2)
		port map (
			tp         => tp,
			si_frm     => si_frm,
			si_irdy    => si_irdy,
			si_trdy    => si_trdy,
			si_data    => si_data,
		
			so_frm     => so_frm,
			so_irdy    => so_irdy,
			so_trdy    => so_trdy,
			so_data    => so_data,
			dhcp_btn   => dhcpc_btn,
			mii_txc    => rmii_clk,
			mii_txen   => rmii_txen,
			mii_txd    => rmii_txd,
			fcs_sb     => fcs_sb,
			fcs_vld    => fcs_vld,

			mii_rxc    => rmii_clk,
			mii_rxdv   => rmii_crsdv,
			mii_rxd(0) => rmii_rxd0,
			mii_rxd(1) => rmii_rxd1,
			rmii_rxdv  => rmii_rxdv,
			rmii_rxd   => rmii_rxd);


		rmii_nintclk <= 'Z';
		rmii_crsdv   <= 'Z';
		rmii_rxd0    <= 'Z';
		rmii_rxd1    <= 'Z';

		process(rmii_clk)
		begin
			if rising_edge(rmii_clk) then
				rmii_tx_en <= rmii_txen;
				(rmii_txd0, rmii_txd1) <= rmii_txd;
			end if;
		end process;

		mdclk_p : process(rmii_clk)
			constant max : natural := (50+2*2-1)/(2*2)-2; -- 50MHz/(2MHz*2);
			variable cntr : integer range -1 to max;
		begin
			if rising_edge(rmii_clk) then
				if cntr < 0 then
					cntr := max;
					md_clk <= not md_clk;
				else
					cntr := cntr-1 ;
				end if;
			end if;
		end process;

		auto_b : block
			signal wr  : std_logic;
			signal dev : std_logic_vector( 5-1 downto 0);
			signal rid : std_logic_vector( 5-1 downto 0);
			signal din : std_logic_vector(16-1 downto 0);
		begin
			req_p : process(md_clk)
				type states is (s_rdy, s_req);
				variable state : states;
			begin
				if rising_edge(md_clk) then
					case state is
					when s_rdy =>
						if (sys_rst or not video_lck)='1' then
							wr  <= '1';
							dev <= b"00001";
							rid <= b"00000";
							din <= x"1200";
							md_req <= not md_rdy;
							state := s_req;
						else
							dev <= (others => '-');
							rid <= (others => '-');
							din <= (others => '-');
							wr  <= '0';
						end if;
					when s_req =>
						if (md_req xor md_rdy)='0' then
							if md_btn='0' then
								state := s_rdy;
							end if;
							dev <= (others => '-');
							rid <= (others => '-');
							din <= (others => '-');
							wr  <= '0';
						end if;
					end case;
				end if;
			end process;

			mdio_e : entity hdl4fpga.mdio
			port map (
				clk => md_clk,
				req => md_req,
				rdy => md_rdy,
				wr  => wr,
				dev => dev,
				rid => rid,
				din => din,
				mdt => md_t);
		end block;

		rmii_mdc  <= not md_clk; 
		rmii_mdio <= '0' when md_t='0' else 'Z';

		wifi_en   <= '0';

		sio_clk <= rmii_clk;
	end generate;

--		tp(1) <= so_frm;
--		tp(2) <= so_irdy and so_trdy;
--		tp(3 to 3+so_data'length-1) <= so_data;
	graphics_e : entity hdl4fpga.app_graphics
	generic map (
		debug        => debug,
		profile      => 0,

		sdram_freq   => sdram_freq(settings**".sdram.dcm"),
		settings     => settings,
		fifo_size    => mem_size)

	port map (
--		tp => tp,
		si_clk      => sio_clk,
		si_frm      => so_frm,
		si_irdy     => so_irdy,
		si_trdy     => so_trdy,
		si_data     => so_data,
		so_clk     => sio_clk,
		so_frm     => si_frm,
		so_irdy    => si_irdy,
		so_trdy    => si_trdy,
		so_data    => si_data,

		video_clk    => video_clk,
		video_shift_clk => video_shift_clk,
		video_pixel  => video_pixel,
		dvid_crgb    => graphichs_crgb,

		ctlr_clk     => ctlr_clk,
		ctlr_rst     => ctlr_rst,
		ctlr_bl      => "000",
		ctlr_cl      => settings**".sdram.cl",

		ctlrphy_rst  => ctlrphy_rst,
		ctlrphy_cke  => ctlrphy_cke,
		ctlrphy_cs   => ctlrphy_cs,
		ctlrphy_ras  => ctlrphy_ras,
		ctlrphy_cas  => ctlrphy_cas,
		ctlrphy_we   => ctlrphy_we,
		ctlrphy_b    => ctlrphy_b,
		ctlrphy_a    => ctlrphy_a,
		ctlrphy_dmo  => ctlrphy_dmo,
		ctlrphy_dqi  => ctlrphy_dqi,
		ctlrphy_dqt  => ctlrphy_dqt,
		ctlrphy_dqo  => ctlrphy_dqo,
		ctlrphy_sto  => ctlrphy_sto,
		ctlrphy_sti  => ctlrphy_sti);

	latsti_e : entity hdl4fpga.latency
	generic map (
		n => sdram_gear,
		d => (0 to sdram_gear-1 => 0))
	port map (
		clk => ctlr_clk,
		di  => ctlrphy_sto,
		do  => sdram_sti);

	sdrphy_e : entity hdl4fpga.ecp5_sdrphy
	generic map (
		gear       => sdram_gear,
		bank_size  => sdram_ba'length,
		addr_size  => sdram_a'length,
		word_size  => sdram_d'length,
		byte_size  => sdram_d'length/sdram_dqm'length,
		wr_fifo    => false,
		rd_fifo    => false,
		bypass     => false)
	port map (
		sclk       => ctlr_clk,
		ctlr_rst   => ctlr_rst,

		sys_cs(0)  => ctlrphy_cs,
		sys_cke(0) => ctlrphy_cke,
		sys_ras(0) => ctlrphy_ras,
		sys_cas(0) => ctlrphy_cas,
		sys_we(0)  => ctlrphy_we,
		sys_b      => ctlrphy_b,
		sys_a      => ctlrphy_a,
		sys_dmi    => ctlrphy_dmo,
		sys_dqi    => ctlrphy_dqo,
		sys_dqt    => ctlrphy_dqt,
		sys_dqo    => ctlrphy_dqi,
		sys_sto    => ctlrphy_sti,
		sys_sti    => sdram_sti,

		sdram_clk  => sdram_clk,
		sdram_cke  => sdram_cke,
		sdram_cs   => sdram_csn,
		sdram_ras  => sdram_rasn,
		sdram_cas  => sdram_casn,
		sdram_we   => sdram_wen,
		sdram_b    => sdram_ba,
		sdram_a    => sdram_a,
		sdram_dqs  => sdram_dqs,

		sdram_dm   => sdram_dqm,
		sdram_dq   => sdram_d);

	-- VGA --
	---------

	gpdi_b : block
	begin

		monitor_g : if monitor generate
			signal video_pixel : std_logic_vector(0 to settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1);
		begin
			ser_debug_e : entity hdl4fpga.ser_debug
			generic map (
				settings        => hdo(settings)**".video")
			port map (
				ser_clk         => rmii_nintclk,
				ser_frm         => tp(1), 
				ser_irdy        => tp(2), 
	--			ser_data        => tp(3 to 3+2-1), -- mii
				ser_data        => tp(3 to 3+8-1), 
				
				video_clk       => video_clk,
				video_shift_clk => video_shift_clk,
				video_pixel     => video_pixel,
				dvid_crgb       => monitor_crgb);
		end generate;
		
		gpdix2_g : if string'(settings**".video.gear")="2" generate 
			signal crgb         : std_logic_vector(graphichs_crgb'range);
			signal latency_crgb : std_logic_vector(graphichs_crgb'range);
		begin
			crgb <= monitor_crgb when monitor else graphichs_crgb;
			reg_e : entity hdl4fpga.latency
			generic map (
				n => graphichs_crgb'length,
				d => (graphichs_crgb'range => 1))
			port map (
				clk => video_shift_clk,
				di  => crgb,
				do  => latency_crgb);

			gbx_g : entity hdl4fpga.ecp5_ogbx
			generic map (
				mem_mode  => false,
				lfbt_frst => false,
				interlace => true,
				size      => gpdi_d'length,
				gear      => settings**".video.gear")
			port map (
				sclk      => video_shift_clk,
				eclk      => video_eclk,
				d         => latency_crgb,
				q         => gpdi_d);
		end generate;

		gpdix4x7_g : if settings**".video.gear"=7 or settings**".video.gear"=4 generate 
			signal crgb : std_logic_vector(graphichs_crgb'range);
		begin
			crgb <= monitor_crgb when monitor else graphichs_crgb;
			ddr_g : for i in gpdi_d'range generate
				oddr_i : oddrx1f
				port map(
					sclk => video_shift_clk,
					rst  => '0',
					d0   => crgb(2*i),
					d1   => crgb(2*i+1),
					q    => gpdi_d(i));
			end generate;
		end generate;

	end block;

	gpdi2_b : block
		signal crgb : std_logic_vector(graphichs_crgb'range);

		alias clk   is crgb(4*natural'(settings**".video.gear=2")-1 downto 3*natural'(settings**".video.gear=2"));
		alias red   is crgb(3*natural'(settings**".video.gear=2")-1 downto 2*natural'(settings**".video.gear=2"));
		alias green is crgb(2*natural'(settings**".video.gear=2")-1 downto 1*natural'(settings**".video.gear=2"));
		alias blue  is crgb(1*natural'(settings**".video.gear=2")-1 downto 0*natural'(settings**".video.gear=2"));

		signal rgbc : std_logic_vector(graphichs_crgb'range);
		signal latency_rgbc : std_logic_vector(graphichs_crgb'range);
	begin

		monitor2_g : if monitor2 generate
			signal video_pixel : std_logic_vector(0 to settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1);
		begin
			ser_debug_e : entity hdl4fpga.ser_debug
			generic map (
				settings        => hdo(settings)**".video")
			port map (
				ser_clk         => rmii_nintclk,
				ser_frm         => tp(16), 
				ser_irdy        => tp(17),
				ser_data        => tp(18 to 18+8-1), 
				
				video_clk       => video_clk,
				video_shift_clk => video_shift_clk,
				video_pixel     => video_pixel,
				dvid_crgb       => monitor2_crgb);
		end generate;
			
		crgb <= monitor2_crgb when monitor2 else graphichs_crgb;
		rgbc <= not (red & green & blue & clk);
		reg_e : entity hdl4fpga.latency
		generic map (
			n => graphichs_crgb'length,
			d => (graphichs_crgb'range => 1))
		port map (
			clk => video_shift_clk,
			di  => rgbc,
			do  => latency_rgbc);

		gpdi_g : entity hdl4fpga.ecp5_ogbx
		generic map (
			mem_mode  => false,
			lfbt_frst => false,
			interlace => true,
			size      => gpdi_d'length,
			gear      => settings**".video.gear")
		port map (
			eclk      => video_eclk,
			sclk      => video_shift_clk,
			d         => latency_rgbc,
			q         => gp(17 downto 14));

	end block;

	dummy_g : if not (monitor2 and monitor) and string'(settings**".video.gear")="2"  generate 
		signal crgb : std_logic_vector(graphichs_crgb'range);
		signal rgbc : std_logic_vector(graphichs_crgb'range);

		alias clk   is crgb(4*natural'(settings**".video.gear=2")-1 downto 3*natural'(settings**".video.gear=2"));
		alias red   is crgb(3*natural'(settings**".video.gear=2")-1 downto 2*natural'(settings**".video.gear=2"));
		alias green is crgb(2*natural'(settings**".video.gear=2")-1 downto 1*natural'(settings**".video.gear=2"));
		alias blue  is crgb(1*natural'(settings**".video.gear=2")-1 downto 0*natural'(settings**".video.gear=2"));
		signal latency_rgbc : std_logic_vector(graphichs_crgb'range);
	begin
		crgb <= graphichs_crgb;
		rgbc <= not (red & green & blue & clk);
		reg_e : entity hdl4fpga.latency
		generic map (
			n => graphichs_crgb'length,
			d => (graphichs_crgb'range => 1))
		port map (
			clk => video_shift_clk,
			di  => rgbc,
			do  => latency_rgbc);

		gpdi_g : entity hdl4fpga.ecp5_ogbx
	   	generic map (
			mem_mode  => false,
			lfbt_frst => false,
			interlace => true,
			size      => gpdi_d'length,
			gear      => settings**".video.gear")
	   	port map (
			eclk      => video_eclk,
			sclk      => video_shift_clk,
			d         => latency_rgbc,
			q         => gp(27 downto 24));

	end generate;

end;
