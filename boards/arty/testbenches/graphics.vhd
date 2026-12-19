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

use std.textio.all;

library hdl4fpga;
use hdl4fpga.hdo.all;
use hdl4fpga.base.all;

library ieee;
use ieee.std_logic_textio.all;

architecture arty_graphics of testbench is
	constant bank_bits  : natural :=  3;
	constant addr_bits  : natural := 16;
	constant cols_bits  : natural := 10;
	constant data_bytes : natural :=  2;
	constant byte_bits  : natural :=  8;
	constant timer_dll  : natural :=  9;
	constant timer_200u : natural :=  9;
	constant data_bits  : natural := byte_bits*data_bytes;

	component arty is
		generic (
			debug      : boolean := false);
		port (
			btn        : in  std_logic_vector(4-1 downto 0) := (others => '0');
			sw         : in  std_logic_vector(4-1 downto 0) := (others => '0');
			led        : out std_logic_vector(8-1 downto 4);
			RGBled     : out std_logic_vector(4*3-1 downto 0);

			gclk100    : in  std_logic;
			eth_rstn   : out std_logic;
			eth_ref_clk: out std_logic;
			eth_mdio   : inout std_logic;
			eth_mdc    : out std_logic;
			eth_crs    : in  std_logic;
			eth_col    : in  std_logic;
			eth_tx_clk : in  std_logic;
			eth_tx_en  : buffer std_logic;
			eth_txd    : buffer std_logic_vector(0 to 4-1);
			eth_rx_clk : in  std_logic;
			eth_rxerr  : in  std_logic;
			eth_rx_dv  : in  std_logic;
			eth_rxd    : in  std_logic_vector(0 to 4-1);

			ddr3_reset : out std_logic := '0';
			ddr3_clk_p : out std_logic := '0';
			ddr3_clk_n : out std_logic := '0';
			ddr3_cke   : out std_logic := '0';
			ddr3_cs    : out std_logic := '1';
			ddr3_ras   : out std_logic := '1';
			ddr3_cas   : out std_logic := '1';
			ddr3_we    : out std_logic := '1';
			ddr3_ba    : out std_logic_vector( 3-1 downto 0) := (others => '1');
			ddr3_a     : out std_logic_vector(14-1 downto 0) := (others => '1');
			ddr3_dm    : inout std_logic_vector(2-1 downto 0) := (others => 'Z');
			ddr3_dqs_p : inout std_logic_vector(2-1 downto 0) := (others => 'Z');
			ddr3_dqs_n : inout std_logic_vector(2-1 downto 0) := (others => 'Z');
			ddr3_dq    : inout std_logic_vector(16-1 downto 0) := (others => 'Z');
			ddr3_odt   : out std_logic := '1');
	end component;

	component ddr3_model is
		port (
			rst_n   : in std_logic;
			ck      : in std_logic;
			ck_n    : in std_logic;
			cke     : in std_logic;
			cs_n    : in std_logic;
			ras_n   : in std_logic;
			cas_n   : in std_logic;
			we_n    : in std_logic;
			ba      : in std_logic_vector(3-1 downto 0);
			addr    : in std_logic_vector(16-1 downto 0);
			dm_tdqs : in std_logic_vector(2-1 downto 0);
			dq      : inout std_logic_vector(16-1 downto 0);
			dqs     : inout std_logic_vector(2-1 downto 0);
			dqs_n   : inout std_logic_vector(2-1 downto 0);
			tdqs_n  : inout std_logic_vector(2-1 downto 0);
			odt     : in std_logic);
	end component;

	constant delay : time := 1 ns;

	signal led7       : std_logic;

	signal rst_n      : std_logic;
	signal ddr_clk_p  : std_logic;
	signal ddr_clk_n  : std_logic;
	signal cke        : std_logic;
	signal cs_n       : std_logic;
	signal ras_n      : std_logic;
	signal cas_n      : std_logic;
	signal we_n       : std_logic;
	signal ba         : std_logic_vector(bank_bits-1 downto 0);
	signal addr       : std_logic_vector(addr_bits-1 downto 0) := (others => '0');
	signal dq         : std_logic_vector(data_bytes*byte_bits-1 downto 0) := (others => 'Z');
	signal dqs_p      : std_logic_vector(data_bytes-1 downto 0) := (others => 'Z');
	signal dqs_n      : std_logic_vector(data_bytes-1 downto 0) := (others => 'Z');
	signal dm         : std_logic_vector(data_bytes-1 downto 0);
	signal odt        : std_logic;
	signal scl        : std_logic;
	signal sda        : std_logic;
	signal tdqs_n     : std_logic_vector(dqs_p'range);

	signal mii_refclk : std_logic;
	signal mii_req    : std_logic := '0';
	signal mii_rdy    : std_logic := '0';
	signal mii_rxdv   : std_logic;
	signal mii_rxd    : std_logic_vector(0 to 4-1);
	signal mii_txd    : std_logic_vector(0 to 4-1);
	signal mii_txc    : std_logic;
	signal mii_rxc    : std_logic;
	signal mii_txen   : std_logic;

	signal xtal       : std_logic := '0';
	signal xtal_n     : std_logic := '0';
	signal xtal_p     : std_logic := '0';

	signal btn0       : std_logic;

begin

	xtal   <= not xtal after 5 ns;
	xtal_p <= not xtal after 5 ns;
	xtal_n <=     xtal after 5 ns;

	btn0   <= '1', '1' after 2 us;

	process (btn0, mii_refclk)
		variable req : std_logic;
	begin
		if btn0='1' then
			mii_req <= mii_rdy;
			req := mii_rdy;
		elsif rising_edge(mii_refclk) then
			if btn0='0' then
				mii_req <= not req;
			end if;
		end if;
	end process;

	tb_ipoe_b : block
		constant data : string := "{"                      &
			"arp:{"                                        & -- 0
				   "mac:{tha:0xff_ff_ff_ff_ff_ff},"        &
				   "spa:192.168.0.2,"                      & 
				   "tpa:192.168.0.14},"                    &
			"icmp:{"                                       & -- 1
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
			"udp:{"                                        & -- 2
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			        "length:0x0054,"                       &
					    "sa:192.168.0.2,"                  &
					    "da:192.168.0.14},"                &
				  "length:0x000b,"                         &
				  "sp:0x0099,"                             &
				  "dp:0x0066,"                             & 
				"data:0x"                                  &
					"010099"                               &
					"},"                                   &
			"udp:{"                                        & -- 3
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			    "length:0x0054,"                           &
					"sa:192.168.0.2,"                      &
					"da:192.168.0.14},"                    &
				  "sp:0x0099,"                             &
				  "dp:0x0066,"                             & 
				  "length:0x0118,"                         &
				"data:0x"                                  &
					"01007f" &
					"18ff"   &
					"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" &
					"202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f" &
					"404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f" &
					"606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f" &
					"808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f" &
					"a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf" &
					"c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf" &
					"e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff" &
					"18ff"   &
					"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" &
					"202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f" &
					"404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f" &
					"606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f" &
					"808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f" &
					"a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf" &
					"c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf" &
					"e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff" &
					"18ff"   &
					"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" &
					"202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f" &
					"404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f" &
					"606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f" &
					"808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f" &
					"a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf" &
					"c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf" &
					"e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff" &
					"18ff"   &
					"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" &
					"202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f" &
					"404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f" &
					"606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f" &
					"808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f" &
					"a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf" &
					"c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf" &
					"e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff" &
					"17020003ff"                           & 
					"160300000000"                         &
					"},"                                   &
			"udp:{"                                        & -- 4
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			    "length:0x0054,"                           &
					"sa:192.168.0.2,"                      &
					"da:192.168.0.14},"                    &
				  "sp:0x0099,"                             &
				  "dp:0x0066,"                             & 
				  "length:0x0118,"                         &
				"data:0x"                                  &
					"010065" &
					"1801a5a5"   &
					"1702000001"                           & 
					"160300000000"                         &
					"},"                                   &
			"udp:{"                                        & -- 5
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			        "length:0x0054,"                       &
					    "sa:192.168.0.2,"                  &
					    "da:192.168.0.14},"                &
				  "length:0x0016,"                         &
				  "sp:0x0099,"                             &
				  "dp:0x0066,"                             & 
				"data:0x"                                  &
					"010055"                               &
					"17020003ff"                           & 
					"160380000000"                         &
					"},"                                   &
			"udp:{"                                        & -- 6
				   "mac:{tha:0x00_40_00_01_02_03},"        &
				  "ipv4:{"                                 &
			        "length:0x0054,"                       &
					    "sa:192.168.0.2,"                  &
					    "da:192.168.0.14},"                &
				  "length:0x0016,"                         &
				  "sp:0x0099,"                             &
				  "dp:0x0066,"                             & 
				"data:0x"                                  &
					"0100aa"                               &
					"1702000000"                           & 
					"160380000000"                         &
					"}}";

	begin
		tbipoe_e : entity work.tb_ipoe
		generic map(
			sha  => "0x00_27_0e_0f_f5_95",
			data => "{"  &
--				"arp:" & string'(hdo(data)**"[0]") & "," &
--				"icmp:" & string'(hdo(data)**"[1]") & "," &
				-- "udp:" & string'(hdo(data)**"[5]") & "," &
--				"udp:" & string'(hdo(data)**"[4]") & "," &
				"udp:" & string'(hdo(data)**"[4]") &
				"}")
		port map (
			req  => mii_req,
			rdy  => mii_rdy,
			txc  => mii_refclk,
			txen => mii_rxdv,
			txd  => mii_rxd,

			rxc  => mii_refclk,
			rxdv => mii_txen,
			rxd  => mii_txd);
	end block;

	du_e : arty
	generic map (
		debug => true)
	port map (
		sw          => "0000",

		gclk100     => xtal,
		eth_rstn    => open,
		eth_ref_clk => mii_refclk,
		eth_mdc     => open,
		eth_crs     => '-',
		eth_col     => '-',
		eth_tx_clk  => mii_refclk,
		eth_tx_en   => mii_txen,
		eth_txd     => mii_txd,
		eth_rx_clk  => mii_refclk,
		eth_rxerr   => '-',
		eth_rx_dv   => mii_rxdv,
		eth_rxd     => mii_rxd,

		-- DDR RAM --

		ddr3_reset => rst_n,
		ddr3_clk_p => ddr_clk_p,
		ddr3_clk_n => ddr_clk_n,
		ddr3_cke   => cke,
		ddr3_cs    => cs_n,
		ddr3_ras   => ras_n,
		ddr3_cas   => cas_n,
		ddr3_we    => we_n,
		ddr3_ba    => ba,
		ddr3_a     => addr(14-1 downto 0),
		ddr3_dqs_p => dqs_p,
		ddr3_dqs_n => dqs_n,
		ddr3_dq    => dq,
		ddr3_dm    => dm,
		ddr3_odt   => odt);

	mt_u : ddr3_model
	port map (
		rst_n   => rst_n,
		Ck      => ddr_clk_p,
		Ck_n    => ddr_clk_n,
		Cke     => cke,
		Cs_n    => cs_n,
		Ras_n   => ras_n,
		Cas_n   => cas_n,
		We_n    => we_n,
		Ba      => ba,
		Addr    => addr,
		Dm_tdqs => dm,
		Dq      => dq,
		Dqs     => dqs_p,
		Dqs_n   => dqs_n,
		tdqs_n  => tdqs_n,
		Odt     => odt);
end;

library micron;

configuration arty_graphics_structure_md of testbench is
	for arty_graphics
		for all: arty
			use entity work.arty(structure);
		end for;

		for all : ddr3_model
			use entity micron.ddr3
			port map (
				rst_n   => rst_n,
				Ck      => ck,
				Ck_n    => ck_n,
				Cke     => cke,
				Cs_n    => cs_n,
				Ras_n   => ras_n,
				Cas_n   => cas_n,
				We_n    => we_n,
				Ba      => ba,
				Addr    => addr,
				Dm_tdqs => dm,
				Dq      => dq,
				Dqs     => dqs,
				Dqs_n   => dqs_n,
				tdqs_n  => tdqs_n,
				Odt     => odt);
		end for;
	end for;
end;

library micron;

configuration arty_graphics_md of testbench is
	for arty_graphics
		for all: arty
			use entity work.arty(graphics);
		end for;

		for all: ddr3_model
			use entity micron.ddr3
			port map (
				rst_n   => rst_n,
				Ck      => ck,
				Ck_n    => ck_n,
				Cke     => cke,
				Cs_n    => cs_n,
				Ras_n   => ras_n,
				Cas_n   => cas_n,
				We_n    => we_n,
				Ba      => ba,
				Addr    => addr,
				Dm_tdqs => dm,
				Dq      => dq,
				Dqs     => dqs,
				Dqs_n   => dqs_n,
				tdqs_n  => tdqs_n,
				Odt     => odt);
		end for;
	end for;
end;
