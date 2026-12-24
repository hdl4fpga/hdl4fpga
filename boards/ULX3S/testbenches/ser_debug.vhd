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

library hdl4fpga;
use hdl4fpga.hdo.all;
use hdl4fpga.base.all;

architecture ulx3s_serdebug of testbench is
	component ulx3s is
		port (
			clk_25mhz      : in    std_logic;

			ftdi_rxd       : out   std_logic;
			ftdi_txd       : in    std_logic := '-';
			ftdi_nrts      : inout std_logic := '-';
			ftdi_ndtr      : inout std_logic := '-';
			ftdi_txden     : inout std_logic := '-';

			btn_pwr_n      : in  std_logic := 'U';
			fire1          : in  std_logic := 'U';
			fire2          : in  std_logic := 'U';
			up             : in  std_logic := 'U';
			down           : in  std_logic := 'U';
			left           : in  std_logic := 'U';
			right          : in  std_logic := 'U';

			led            : out   std_logic_vector(8-1 downto 0);
			sw             : in    std_logic_vector(4-1 downto 0) := (others => '-');


			oled_clk       : out   std_logic;
			oled_mosi      : out   std_logic;
			oled_dc        : out   std_logic;
			oled_resn      : out   std_logic;
			oled_csn       : out   std_logic;

			--flash_csn      : out   std_logic;
			--flash_clk      : out   std_logic;
			--flash_mosi     : out   std_logic;
			--flash_miso     : in    std_logic;
			--flash_holdn    : out   std_logic;
			--flash_wpn      : out   std_logic;

			sd_clk         : in    std_logic := '-';
			sd_cmd         : out   std_logic; -- sd_cmd=MOSI (out)
			sd_d           : inout std_logic_vector(4-1 downto 0) := (others => '-'); -- sd_d(0)=MISO (in), sd_d(3)=CSn (out)
			sd_wp          : in    std_logic := '-';
			sd_cdn         : in    std_logic := '-'; -- card detect not connected

			adc_csn        : out   std_logic;
			adc_mosi       : out   std_logic;
			adc_miso       : in    std_logic := '-';
			adc_sclk       : out   std_logic;

			audio_l        : out   std_logic_vector(4-1 downto 0);
			audio_r        : out   std_logic_vector(4-1 downto 0);
			audio_v        : out   std_logic_vector(4-1 downto 0);

			wifi_en        : out   std_logic := '1'; -- '0' disables ESP32
			wifi_rxd       : out   std_logic;
			wifi_txd       : in    std_logic := '-';
			wifi_gpio0     : out   std_logic := '1'; -- '0' requests ESP32 to upload "passthru" bitstream
			wifi_gpio5     : inout std_logic := '-';
			wifi_gpio16    : inout std_logic := '-';
			wifi_gpio17    : inout std_logic := '-';

			ant_433mhz     : out   std_logic;

			usb_fpga_dp    : inout std_logic := '-';  
			usb_fpga_dn    : inout std_logic := '-';  
			usb_fpga_bd_dp : inout std_logic := '-';
			usb_fpga_bd_dn : inout std_logic := '-';
			usb_fpga_pu_dp : inout std_logic := '-';
			usb_fpga_pu_dn : inout std_logic := '-';
						   
			sdram_clk      : inout std_logic;  
			sdram_cke      : out   std_logic;
			sdram_csn      : out   std_logic;
			sdram_wen      : out   std_logic;
			sdram_rasn     : out   std_logic;
			sdram_casn     : out   std_logic;
			sdram_a        : out   std_logic_vector(13-1 downto 0);
			sdram_ba       : out   std_logic_vector(2-1 downto 0);
			sdram_dqm      : inout std_logic_vector(2-1 downto 0) := (others => '-');
			sdram_d        : inout std_logic_vector(16-1 downto 0) := (others => '-');

			gpdi_d         : out   std_logic_vector(4-1 downto 0);
			--gpdi_ethp      : out   std_logic;  
			--gpdi_ethn      : out   std_logic;
			gpdi_cec       : inout std_logic := '-';
			gpdi_sda       : inout std_logic := '-';
			gpdi_scl       : inout std_logic := '-';

			gp             : inout std_logic_vector(28-1 downto 0) := (others => '-');
			gn             : inout std_logic_vector(14-1 downto 0) := (others => '-');
			gp_i           : in    std_logic_vector(12 downto 9) := (others => '-');

			user_programn  : out   std_logic := '1';  -- '0' loads next bitstream from SPI FLASH (e.g. bootloader)
			shutdown       : out   std_logic := '0'); -- '1' power off the board, 10uA sleep
	end component;

	signal clk_25mhz  : std_logic := '0';
	signal usb_fpga_dp : std_logic;
	signal usb_fpga_dn : std_logic;
	signal ftdi_txd   : std_logic;
	signal ftdi_rxd   : std_logic;
	signal gp         : std_logic_vector(28-1 downto 0);
	signal gn         : std_logic_vector(14-1 downto 0);

	signal fire1      : std_logic;
	signal fire2      : std_logic;

	signal mii_refclk : std_logic := '0';
	signal rmii_req   : std_logic := '0';
	signal rmii_rdy   : std_logic := '0';
	alias  rmii_clk   is gn(12);
	alias  rmii_txen  is gn(10);
	signal rmii_txd   : std_logic_vector(0 to 2-1);
	alias  rmii_rxdv  is gp(12);
	signal rmii_rxd   : std_logic_vector(0 to 2-1);

	alias rmii_mdc    is gp(13);
	alias rmii_mdio   is gn(13);

begin

	fire1 <= '0', '1' after 100 ns;
	fire2 <= '0', '0' after 100 ns;
	clk_25mhz  <= not clk_25mhz  after 20 ns;
	mii_refclk <= not mii_refclk after 1000 ns / 50 /2;
	rmii_clk   <= mii_refclk;

	process (fire1, rmii_clk)
		variable req : std_logic;
	begin
		if fire1='0' then
			rmii_req <= rmii_rdy;
			req := rmii_rdy;
		elsif rising_edge(rmii_clk) then
			if fire1='1' then
				rmii_req <= not req;
			end if;
		end if;
	end process;

	rmii_txd <= (gp(10), gn(9));
	tb_ipoe_b : block
		constant data : string := "{"                      &
			"arp:{"                                        &
				   "mac:{tha:0xff_ff_ff_ff_ff_ff},"        &
				   "spa:192.168.0.2,"                      & 
				   "tpa:192.168.0.14},"                    &
			"icmp:{"                                       &
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			    "length:0x0054,"                           &
					"sa:192.168.0.2,"                      &
					"da:192.168.0.14},"                    &
				  "type:0x08,"                             &
				  "code:0x00,"                             & 
				"chksum:0xebc7,"                           &
				"extn:0x39720003,"                         &
				"data:0x"                                  &
					"d7189f6a00000000946c090000000000"     &
				    "101112131415161718191a1b1c1d1e1f"     &
					"202122232425262728292a2b2c2d2e2f"     &
					"3031323334353637},"                   &
			"udp:{"                                        &
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			    "length:0x0054,"                           &
					"sa:192.168.0.2,"                      &
					"da:192.168.0.14},"                    &
				  "sp:0x0001,"                             &
				  "dp:0x0002,"                             & 
				"data:0x"                                  &
					"01007e" &
					"18ff"   &
					"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" &
					"202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f" &
					"404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f" &
					"606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f" &
					"808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f" &
					"a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf" &
					"c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf" &
					"e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff" &
					"},"                                   &
			"udp:{"                                        &
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			    "length:0x0054,"                           &
					"sa:192.168.0.2,"                      &
					"da:192.168.0.14},"                    &
				  "sp:0x0001,"                             &
				  "dp:0x0002,"                             & 
				"data:0x"                                  &
					"010008"                               &
					"170200000f"                           & 
					"160380000000"                         &
					"ffff"                                 &
					"}}";

	begin
		tbipoe_e : entity work.tb_ipoe
		generic map(
			sha  => "0x00_27_0e_0f_f5_95",
			data => "{"  &
				"arp:" & string'(hdo(data)**"[0]") & "," &
				"icmp:" & string'(hdo(data)**"[1]") &
				"}")
		port map (
			req  => rmii_req,
			rdy  => rmii_rdy,
			txc  => rmii_clk,
			txen => rmii_rxdv,
			txd  => rmii_rxd,

			rxc  => rmii_clk,
			rxdv => rmii_txen,
			rxd  => rmii_txd);
	end block;
	(gn(11), gp(11)) <= rmii_rxd;

	du_e : ulx3s
	port map (
		clk_25mhz => clk_25mhz,
		fire1     => fire1,
		fire2     => fire2,
		gp        => gp,
		gn        => gn,
		ftdi_txd  => ftdi_txd);
	rmii_mdio <= 'H';

end;

configuration ulx3s_serdebug_structure_md of testbench is
	for ulx3s_serdebug
		for all : ulx3s
			use entity work.ulx3s(structure);
		end for;
	end for;
end;

library micron;

configuration ulx3s_serdebug_md of testbench is
	for ulx3s_serdebug
		for all : ulx3s
			use entity work.ulx3s(ser_debug);
		end for;
	end for;
end;
