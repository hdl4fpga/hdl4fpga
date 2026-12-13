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
use hdl4fpga.videopkg.all;

entity app_graphics is
	generic (
		debug        : boolean := false;
		profile      : natural;
		fifo_size    : natural := 8*8192;
		intrp_trans  : boolean := true;

		settings     : string;
		sdram_freq   : real;
		burst_length : natural := 0;
		dvid_fifo    : boolean := false);
	port (
		si_clk       : in  std_logic;
		si_frm       : in  std_logic;
		si_irdy      : in  std_logic := '1';
		si_trdy      : buffer std_logic := '1';
		si_data      : in  std_logic_vector;
		so_clk       : in  std_logic;
		so_frm       : buffer std_logic;
		so_irdy      : buffer std_logic;
		so_trdy      : in  std_logic;
		so_data      : buffer std_logic_vector;

		video_clk     : in  std_logic := '0';
		video_shift_clk :  in std_logic := '-';
		video_hzsync  : buffer std_logic;
		video_vtsync  : buffer std_logic;
		video_blank   : buffer std_logic;
		video_pixel   : buffer std_logic_vector(settings**".video.pixel.R=8"+settings**".video.pixel.G=8"+settings**".video.pixel.B=8"-1 downto 0);
		dvid_crgb     : out std_logic_vector(4*settings**".video.gear=1"-1 downto 0);

		ctlr_clk      : in  std_logic;
		ctlr_rst      : in  std_logic;
		ctlr_al       : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.al=3"-1 downto 0) := (others => '0');
		ctlr_bl       : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.bl=3"-1 downto 0);
		ctlr_cl       : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.cl=3"-1 downto 0);
		ctlr_cwl      : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.cwl=3"-1 downto 0) := (others => '0');
		ctlr_rtt      : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.rtt=2"-1 downto 0) := (others => '0');
		ctlr_ods      : in std_logic_vector(hdo(string'(hdo(generation_db)**("."&string'(hdo(settings)**".sdram.chip_data.generation"))))**".length.ods=1"-1 downto 0) := (others => '0');

		ctlr_cmd      : buffer std_logic_vector(0 to 3-1);
		ctlr_inirdy   : buffer std_logic;

		ctlrphy_wlreq : out std_logic;
		ctlrphy_wlrdy : in  std_logic := '-';
		ctlrphy_rlreq : out std_logic;
		ctlrphy_rlrdy : in  std_logic := '-';
		ctlrphy_irdy  : in  std_logic := '0';
		ctlrphy_trdy  : out std_logic := '0';
		ctlrphy_rw    : in  std_logic := '-';

		ctlrphy_ini   : in  std_logic := '1';
		ctlrphy_rst   : out std_logic;
		ctlrphy_cke   : out std_logic;
		ctlrphy_cs    : out std_logic;
		ctlrphy_ras   : buffer std_logic;
		ctlrphy_cas   : buffer std_logic;
		ctlrphy_we    : buffer std_logic;
		ctlrphy_odt   : out std_logic;
		ctlrphy_b     : out std_logic_vector(hdo(settings)**".sdram.chip_data.orgz.addr.ba=1"-1 downto 0);
		ctlrphy_a     : out std_logic_vector(hdo(settings)**".sdram.chip_data.orgz.addr.row=1"-1 downto 0);
		ctlrphy_dqst  : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"-1 downto 0);
		ctlrphy_dqso  : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"-1 downto 0);
		ctlrphy_dmi   : in  std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"*hdo(settings)**".sdram.chip_data.orgz.data.dm=1"-1 downto 0) := (others => '-');
		ctlrphy_dmo   : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"*hdo(settings)**".sdram.chip_data.orgz.data.dm=1"-1 downto 0);
		ctlrphy_dqt   : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"-1 downto 0);
		ctlrphy_dqi   : in  std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"*hdo(settings)**".sdram.chip_data.orgz.data.dq=1"-1 downto 0) := (others => '-');
		ctlrphy_dqo   : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"*hdo(settings)**".sdram.chip_data.orgz.data.dq=1"-1 downto 0);
		ctlrphy_dqv   : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"-1 downto 0);
		ctlrphy_sto   : out std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"-1 downto 0);
		ctlrphy_sti   : in  std_logic_vector(hdo(settings)**".sdram.phy_data.orgz.gear=1"*hdo(settings)**".sdram.chip_data.orgz.data.dm=1"-1 downto 0) := (others => '-');
		tp            : out std_logic_vector(1 to 32));

	constant fifodata_depth : natural := (fifo_size/(ctlrphy_dqi'length));

	constant chip_data      : string  := hdo(settings)**".sdram.chip_data";
	constant phy_data       : string  := hdo(settings)**".sdram.phy_data";
	constant video_settings : string  := hdo(settings)**".video";

	constant coln_size      : natural := hdo(chip_data)**".orgz.addr.col=1";
	constant gear           : natural := hdo(phy_data)**".orgz.gear=1";

	constant red_length     : natural := hdo(video_settings)**".pixel.R=8";
	constant green_length   : natural := hdo(video_settings)**".pixel.G=8";
	constant blue_length    : natural := hdo(video_settings)**".pixel.B=8";
	constant video_gear     : natural := hdo(video_settings)**(".gear=" & natural'image(dvid_crgb'length/4));
end;

architecture mix of app_graphics is

	type latencies is record
		ddro    : natural;
		sodata  : natural;
		adapter : natural;
	end record;

	type latencies_vector is array (natural range <>) of latencies;
	constant latencies_tab : latencies_vector := (
		0 => (ddro => 2, sodata => 1, adapter => 1),  -- ULX3S BOARD
		1 => (ddro => 3, sodata => 0, adapter => 0),  -- NUHS3ADSP BOARD 200 MHz
		2 => (ddro => 3, sodata => 3, adapter => 3),  -- ULX4M BOARD
		3 => (ddro => 3, sodata => 1, adapter => 1)); -- NUHS3ADSP BOARD 166 MHz

	constant coln_bits    : natural := coln_size-(unsigned_num_bits(gear)-1);
	constant byte_size    : natural := ctlrphy_dqo'length/ctlrphy_dmo'length;
	signal dmactlr_addr   : std_logic_vector(ctlrphy_b'length+ctlrphy_a'length+coln_bits-1 downto 0);
	signal dmactlr_len    : std_logic_vector(dmactlr_addr'range);

	signal dmacfgio_req   : std_logic;
	signal dmacfgio_rdy   : std_logic;
	signal dmaio_req      : std_logic := '0';
	signal dmaio_rdy      : std_logic := '0';
	signal dmaio_ack      : std_logic_vector(0 to 8-1);
	signal dmaio_len      : std_logic_vector(dmactlr_len'range);
	signal dmaio_addr     : std_logic_vector(32-1 downto 0);
	signal dmaio_rd       : std_logic;

	signal ctlr_frm       : std_logic;
	signal ctlr_trdy      : std_logic;
	signal ctlr_rw        : std_logic;
	signal ctlr_refreq    : std_logic;
	signal ctlr_alat      : std_logic_vector(2 downto 0);
	signal ctlr_blat      : std_logic_vector(2 downto 0);
	signal ctlr_b         : std_logic_vector(ctlrphy_b'length-1 downto 0);
	signal ctlr_a         : std_logic_vector(ctlrphy_a'length-1 downto 0);
	signal ctlr_di        : std_logic_vector(ctlrphy_dqi'range);
	signal ctlr_do        : std_logic_vector(ctlrphy_dqi'range);
	signal ctlr_do_dv     : std_logic_vector(ctlrphy_dmo'range);
	signal ctlr_di_dv     : std_logic;
	signal ctlr_di_req    : std_logic;

	signal base_addr      : std_logic_vector(dmactlr_addr'range) := (others => '0');

	signal dmacfgvideo_req : std_logic := '0';
	signal dmacfgvideo_rdy : std_logic;
	signal dmavideo_req   : std_logic := '0';
	signal dmavideo_rdy   : std_logic;
	signal dmavideo_len   : std_logic_vector(dmactlr_len'range);
	signal dmavideo_addr  : std_logic_vector(dmactlr_addr'range);

	signal dmacfg_req     : std_logic_vector(0 to 2-1);
	signal dmacfg_rdy     : std_logic_vector(0 to 2-1);
	signal dev_len        : std_logic_vector(0 to 2*dmactlr_len'length-1);
	signal dev_addr       : std_logic_vector(0 to 2*dmactlr_addr'length-1);
	signal dev_we         : std_logic_vector(0 to 2-1);

	signal dev_gnt        : std_logic_vector(0 to 2-1);
	signal dev_req        : std_logic_vector(dev_gnt'range);
	signal dev_rdy        : std_logic_vector(dev_gnt'range);
	signal dma_do         : std_logic_vector(ctlr_do'range);
	signal dma_do_dv      : std_logic_vector(dev_gnt'range);
	alias  dmavideo_do_dv : std_logic is dma_do_dv(0);
	alias  dmaio_do_dv    : std_logic is dma_do_dv(1);

	signal ctlr_fch       : std_logic;

begin

	si_trdy <= si_irdy;
	tp(1) <= so_frm or si_frm;
	tp(2) <= (so_irdy and so_trdy) or (si_irdy and si_trdy);
	tp(3 to 3+so_data'length-1) <= so_data when so_frm='1' else si_data;

	sio_b : block

		constant rid_ack     : string := "0x01";
		constant rid_addr    : string := "0x16";
		constant rid_length  : string := "0x17";
		constant rid_data    : string := "0x18";
		constant rid_baddr   : string := "0x19";
		constant rids        : string := "[" & "0x00" & "," & rid_ack & "," & rid_addr & "," & rid_length & "," & rid_data & "," & rid_baddr & "]";

		signal rid_act       : std_logic;
		signal length_act    : std_logic;
		signal pyl_act       : std_logic;
		signal rgtr_frm      : std_logic;
		signal rgtr_irdy     : std_logic;
		signal rgtr_trdy     : std_logic;

		signal pyl_frms      : std_logic_vector(0 to length(rids)-1);
		signal pyl_irdys     : std_logic_vector(pyl_frms'range);
		signal ack_rgtr      : std_logic_vector(0 to 8-1);
		signal addr_rgtr     : std_logic_vector(0 to dmaio_addr'length-1);
		signal length_rgtr   : std_logic_vector(24-1 downto 0);
		signal baddr_rgtr    : std_logic_vector(0 to 24-1);

		constant word_bits   : natural := unsigned_num_bits(ctlrphy_dmo'length)-1;
		constant blword_bits : natural := word_bits+unsigned_num_bits(setif(burst_length=0, gear, burst_length)/gear)-1;

		signal txrgtr0_irdy  : std_logic;
		signal txrgtr0_trdy  : std_logic;
		signal txrgtr0_data  : std_logic_vector(so_data'range);

		signal so_req        : std_logic := '0';
		signal so_rdy        : std_logic := '0';


		signal dmaio_irdy    : std_logic;
		signal dmaio_trdy    : std_logic;
		signal status        : std_logic_vector(0 to 8-1) := x"ff";
		alias  status_rw     : std_logic is status(status'right);

	begin

		siosin_e : entity hdl4fpga.sio_sin
		port map (
			clk       => si_clk,
			frm       => si_frm,
			irdy      => si_irdy,
			data      => si_data,
			rid_act   => rid_act,
			len_act   => length_act,
			pyl_act   => pyl_act,
			rgtr_frm  => rgtr_frm,
			rgtr_irdy => rgtr_irdy);

		siodecode_e : entity hdl4fpga.sio_decode
		generic map (
			rids       => rids)
		port map (
			clk        => si_clk,
			frm        => rgtr_frm,
			irdy       => rgtr_irdy,
			trdy       => rgtr_trdy,
			data       => si_data,
			rid_act    => rid_act,
			pyl_act    => pyl_act,
			pyl_frms   => pyl_frms,
			pyl_irdys  => pyl_irdys);

		rx_b : block
			alias  pyl0_frm    is pyl_frms(0);
			alias  pyl0_irdy   is pyl_irdys(0);
			signal ack_frm     : std_logic;
			alias  ack_irdy    is pyl_irdys(1);
			signal addr_frm    : std_logic;
			alias  addr_irdy   is pyl_irdys(2);
			signal length_frm  : std_logic;
			alias  length_irdy is pyl_irdys(3);
			alias  data_frm    is pyl_irdys(4);
			alias  data_irdy   is pyl_irdys(4);
			alias  baddr_frm   is pyl_frms(4);
			alias  baddr_irdy  is pyl_irdys(4);
			signal ctlr_di_rdy : std_logic;
			signal data_rgtr   : std_logic_vector(ctlr_di'range);
			signal fifo_frm    : std_logic;
			signal fifo_irdy   : std_logic;
			signal fifo_trdy   : std_logic;
			signal frm         : std_logic;
			signal irdy        : std_logic;
			signal ack_trdy    : std_logic;
			signal mode0    : std_logic;
		begin
			
			process (si_frm, si_irdy, si_clk)
				type states is (s_flush, s_commit);
				variable state : states;
			begin
				if rising_edge(si_clk) then
					case state is
					when s_flush =>
						if (si_frm or si_irdy)='1' then
							state := s_commit;
						end if;
					when s_commit =>
						if (si_frm or si_irdy)='0' then
							state := s_flush;
						end if;
					end case;
				end if;
				case state is
				when s_flush =>
					mode0 <= not (si_frm or si_irdy);
				when s_commit =>
					mode0 <= '1';
				end case;
			end process;

			rgtr0_b : block
				signal dst_trdy : std_logic;
			begin

				process (si_frm, si_irdy, pyl0_frm, pyl0_irdy, si_clk)
					type states is (s_pyl0, s_others);
					variable state : states;
				begin
					if rising_edge(si_clk) then
						case state is
						when s_pyl0 =>
							if si_frm='0' then
								state := s_pyl0;
							elsif (pyl0_frm or pyl0_irdy)='1' then
								state := s_others;
							end if;
						when s_others =>
							if si_frm='0' then
								state := s_pyl0;
							end if;
						end case;
					end if;
					if state=s_pyl0 then
						frm  <= si_frm;
						irdy <= si_irdy;
					else
						frm  <= pyl0_frm;
						irdy <= pyl0_irdy;
					end if;
				end process;

				fifo_e : entity hdl4fpga.fifo
				generic map (
					max_depth => (8*64)/si_data'length,
					latency   => 1,
					check_sov => false,
					check_dov => true)
				port map (
					mode(0)  => mode0,
					mode(1)  => '0',

					src_clk  => si_clk,
					src_irdy => irdy,
					src_data => si_data,

					dst_clk  => so_clk,
					dst_irdy => txrgtr0_irdy,
					dst_trdy => txrgtr0_trdy,
					dst_data => txrgtr0_data);

--	tp(1) <= si_frm; -- or si_frm;
--	tp(2) <= irdy;
--	tp(3 to 3+si_data'length-1) <= si_data;
					
-- tp(1) <= txrgtr0_irdy;
-- tp(2) <= txrgtr0_trdy;
-- tp(3 to 3+si_data'length-1) <= txrgtr0_data;
					


			end block;

			ack_frm <= pyl_frms(1); -- or pyl_irdys(1);
			ack_e : entity hdl4fpga.serlzr
			port map (
				src_clk  => si_clk,
				src_frm  => ack_frm,
				src_irdy => ack_irdy,
				src_data => si_data,
				dst_clk  => si_clk,
				dst_irdy => ack_trdy,
				dst_trdy => ack_trdy,
				dst_data => ack_rgtr);

			addr_frm <= pyl_frms(2) or pyl_irdys(2);
			addr_e : entity hdl4fpga.serlzr
			port map (
				src_clk  => si_clk,
				src_frm  => addr_frm,
				src_irdy => addr_irdy,
				src_data => si_data,
				dst_clk  => si_clk,
				dst_irdy => dmaio_irdy,
				dst_trdy => dmaio_trdy,
				dst_data => addr_rgtr);
			dmaio_addr <= std_logic_vector(shift_right(unsigned('0' & addr_rgtr(1 to addr_rgtr'right)), word_bits));
			process (si_clk)
			begin
				if rising_edge(si_clk) then
					if dmaio_irdy='1' then
						dmaio_rd <= addr_rgtr(0);
					end if;
				end if;
			end process;

			length_frm <= pyl_frms(3) or pyl_irdys(3);
			length_e : entity hdl4fpga.serlzr
			port map (
				src_clk  => si_clk,
				src_frm  => length_frm,
				src_irdy => length_irdy,
				src_data => si_data,
				dst_data => length_rgtr);

			dmaio_len <= std_logic_vector(resize(shift_right(unsigned(length_rgtr), blword_bits), dmaio_len'length));
			datain_e : entity hdl4fpga.serlzr
			port map (
				src_clk  => si_clk,
				src_frm  => data_frm,
				src_irdy => data_irdy,
				src_data => si_data,
				dst_clk  => si_clk,
				dst_frm  => fifo_frm,
				dst_irdy => fifo_irdy,
				dst_trdy => fifo_trdy,
				dst_data => data_rgtr);

			data_e : entity hdl4fpga.fifo
			generic map (
				check_sov => false,
				check_dov => true,
				max_depth  => fifodata_depth,
				latency    => 1)
			port map (
				mode(0)  => mode0,
				mode(1)  => '0',

				src_clk  => si_clk,
				src_irdy => fifo_irdy,
				src_trdy => fifo_trdy,
				src_data => data_rgtr,

				dst_clk  => ctlr_clk,
				dst_trdy => ctlr_di_req,
				dst_data => ctlr_di);

			baddr_e : entity hdl4fpga.serlzr
			port map (
				src_clk  => si_clk,
				src_frm  => '-',
				src_irdy => '-',
				src_data => si_data,
				dst_data => baddr_rgtr);
		end block;

		ctlr_di_dv <= ctlr_di_req;

		sio_dmahdsk_e : entity hdl4fpga.sio_dmahdsk
		port map (
			dmacfg_clk  => si_clk,
			ctlr_inirdy => ctlr_inirdy,
			dmaio_irdy  => dmaio_irdy,
			dmaio_trdy  => dmaio_trdy,

			dmacfg_req  => dmacfgio_req,
			dmacfg_rdy  => dmacfgio_rdy,

			ctlr_clk    => ctlr_clk,
			dma_req     => dmaio_req,
			dma_rdy     => dmaio_rdy);

		tx_b : block
			constant dataout_size : natural := 2*1024;
			signal trans_length   : unsigned(unsigned_num_bits(dataout_size-1)-1 downto 0);

			signal dmaio_irdy     : std_logic;
			signal dmaio_data     : std_logic_vector(0 to ((2+1)+(2+1))*8-1);

			signal txrgtr0_req    : std_logic := '0';
			signal txrgtr0_rdy    : std_logic := '0';
			signal txrgtr1_req    : std_logic := '0';
			signal txrgtr1_rdy    : std_logic := '0';
			signal pack_req       : std_logic := '0';
			signal pack_rdy       : std_logic := '0';

			signal r1src_trdy     : std_logic;
			signal txrgtr1_irdy   : std_logic;
			signal txrgtr1_trdy   : std_logic;
			signal txrgtr1_data   : std_logic_vector(so_data'range);
			signal sodata_irdy    : std_logic;
			signal sodata_trdy    : std_logic;
			signal sodata_data    : std_logic_vector(so_data'range);

			signal payload_length : unsigned(trans_length'range);
			signal data_length    : unsigned(trans_length'range);
			signal header_length  : unsigned(trans_length'range);
			constant status_size  : unsigned := to_unsigned(dmaio_data'length/so_data'length, trans_length'length);

			signal xxx_xxx : std_logic;
			signal xxx_data : std_logic_vector(so_data'range);
		begin

			process (so_clk)
				variable value : unsigned(payload_length'range);
			begin
				if rising_edge(so_clk) then
					value := to_unsigned(1, value'length);
					value := shift_left(value, unsigned_num_bits(2**blword_bits*byte_size/sodata_data'length-1))-1;
					value := value or resize(unsigned(length_rgtr), value'length);
					data_length <= value;

					-- add the rid and length fields for each data packets to the total length
					value := value srl unsigned_num_bits(256-1); -- get number of data packets
					value := value + 1;   -- round up the number of data packets
					value := value sll 1; -- double value to account for the rid and length fields
					header_length <= value;
				end if;
			end process;

			trans_length   <= unsigned(length_rgtr(trans_length'range));
			payload_length <= 
				status_size + header_length + data_length when dmaio_rd='1' else
				status_size - 1;

			xxx_b : block
				constant xxx_frame : string := "{header:64,length:16}";
				signal xxx_frm   : std_logic;
				signal xxx_irdy  : std_logic;
				signal xxx_acts  : std_logic_vector(0 to length(xxx_frame));
				signal xxx_frms  : std_logic_vector(xxx_acts'range);
				signal xxx_irdys : std_logic_vector(xxx_acts'range);
				signal xxx_trdys : std_logic_vector(xxx_acts'range);

			begin
				xxx_frm  <= (txrgtr0_rdy xor txrgtr0_req);
				xxx_irdy <= xxx_frm and txrgtr0_irdy;
				xxx_xxx  <= xxx_irdys(1);
				xxx_decode_i : entity hdl4fpga.frame_decode
				generic map (
					frame => xxx_frame,
					size  => so_data'length)
				port map (
					clk   => so_clk,
					frm   => xxx_frm,
					irdy  => xxx_irdy,
					trdy  => open,
					acts  => xxx_acts,
					frms  => xxx_frms,
					irdys => xxx_irdys,
					trdys => xxx_trdys);

				process (so_clk)
					variable shr : unsigned(0 to 16-1);
				begin
					if rising_edge(so_clk) then
						if (xxx_irdys(1) and xxx_trdys(1))='1' then
							shr := shift_left(shr, xxx_data'length);
						elsif (txrgtr0_req xor txrgtr0_rdy)='0' then
							shr := reverse(resize(payload_length, shr'length) + 1, xxx_data'length);
						end if;
						xxx_data <= std_logic_vector(shr(0 to xxx_data'length-1));
					end if;
				end process;
				xxx_trdys <= (others => so_trdy);
			end block;

			so_req_p : process (ctlr_clk)
			begin
				if rising_edge(ctlr_clk) then
					if (dmaio_rdy xor dmaio_req)='1' then
						so_req <= not so_rdy;
					end if;
				end if;
			end process;

			so_rdy_p : process (so_clk)
				type states is (s_idle, s_rgtr0, s_rgtr1, s_data);
				variable state : states;
				variable sync_soreq : std_logic;
				variable sync_iordy : std_logic;
			begin
				if rising_edge(so_clk) then
					if (so_rdy xor sync_soreq)='1' then
						case state is
						when s_idle =>
							if sync_iordy='1' then
								txrgtr0_req <= not txrgtr0_rdy;
								txrgtr1_req <= not txrgtr1_rdy;
								state := s_rgtr0;
							end if;
						when s_rgtr0 =>
							if txrgtr0_irdy='0' then
								txrgtr0_rdy <= txrgtr0_req;
								state := s_rgtr1;
							end if;
							tp(31 to 32) <= "01";
						when s_rgtr1 =>
							if (r1src_trdy and txrgtr1_irdy and txrgtr1_trdy)='1' then
								txrgtr1_rdy <= txrgtr1_req;
								if dmaio_rd='1' then
									pack_req <= not pack_rdy;
									state := s_data;
								else
									so_rdy <= sync_soreq;
									state := s_idle;
								end if;
							end if;
							tp(31 to 32) <= "10";
						when s_data =>
							if (pack_req xor pack_rdy)='0' then
								so_rdy <= sync_soreq;
								state := s_idle;
							end if;
							tp(31 to 32) <= "11";
						end case;
					else
						tp(31 to 32) <= "00";
						txrgtr0_rdy <= txrgtr0_req;
						txrgtr1_rdy <= txrgtr1_req;
						state := s_idle;
					end if;
					sync_soreq := so_req;
					sync_iordy := dmaio_req xnor dmaio_rdy;
				end if;
			end process;
			tp(30) <= txrgtr0_irdy;

			txrgtr0_trdy <= so_trdy when (txrgtr0_rdy xor txrgtr0_req)='1' else '0';

			rgtr1_b : block
				signal src_frm  : std_logic;
				signal src_irdy : std_logic;
			begin

				dmaio_data <= reverse(
					to_stdlogicvector(rid_ack)  & x"00" & reverse(ack_rgtr xor x"01") &
					to_stdlogicvector(rid_addr) & x"00" & status);

				src_irdy <= txrgtr1_rdy xor txrgtr1_req;
				txrgtr1_trdy <= 
					'0'       when (txrgtr0_rdy xor txrgtr0_req)='1' else
					so_trdy when (txrgtr1_rdy xor txrgtr1_req)='1' else
					'0';
				serlzr_e : entity hdl4fpga.serlzr
				port map (
					src_clk  => so_clk,
					src_irdy => src_irdy,
					src_trdy => r1src_trdy,
					src_data => dmaio_data,
					dst_clk  => so_clk,
					dst_irdy => txrgtr1_irdy,
					dst_trdy => txrgtr1_trdy,
					dst_data => txrgtr1_data);
			end block;

			sodata_b : block
				constant dma_lat   : natural := latencies_tab(profile).sodata;

				signal fifo_irdy   : std_logic;
				signal serlzr_frm  : std_logic;
				signal serlzr_irdy : std_logic;
				signal serlzr_trdy : std_logic;
				signal serlzr_data : std_logic_vector(ctlr_do'range);
				signal pack_frm    : std_logic;
				signal pack_irdy   : std_logic;
				signal pack_trdy   : std_logic;
				signal pack_data   : std_logic_vector(so_data'range);
				signal pack_length : std_logic_vector(8-1 downto 0);

				signal dmaso_irdy  : std_logic;
				signal dmaso_trdy  : std_logic;
				signal dmaso_data  : std_logic_vector(ctlr_do'range);

				signal mode1       : std_logic;
			begin

				dmao_dv_e : entity hdl4fpga.latency
				generic map (
					n => 1,
					d => (0 to 1-1 => dma_lat))
				port map (
					clk   => ctlr_clk,
					di(0) => dmaio_do_dv,
					do(0) => dmaso_irdy);

				dmao_data_e : entity hdl4fpga.latency
				generic map (
					n => dmaso_data'length,
					d => (0 to dmaso_data'length-1 => dma_lat))
				port map (
					clk => ctlr_clk,
					di  => dma_do,
					do  => dmaso_data);

				mode1 <= ctlr_inirdy and (dmaio_req xor dmaio_rdy);
				fifo_e : entity hdl4fpga.fifo
				generic map (
					max_depth => (dataout_size*so_data'length/ctlr_di'length),
					latency   => 1,
					check_sov => false,
					check_dov => true)
				port map (
					mode(0)  => ctlr_inirdy,
					mode(1)  => mode1,
					src_clk  => ctlr_clk,
					src_irdy => dmaso_irdy,
					src_trdy => dmaso_trdy,
					src_data => dmaso_data,

					dst_clk  => so_clk,
					dst_irdy => fifo_irdy,
					dst_trdy => serlzr_trdy,
					dst_data => serlzr_data);

				process (pack_req, pack_rdy, so_clk)
					variable value : unsigned(data_length'length downto 0) := (others => '1');
				begin
					if rising_edge(so_clk) then
						if (pack_rdy xor pack_req)='1' then
							if (pack_irdy and pack_trdy)='1' then
								value := value - 1;
								if value(value'left)='1' then
									pack_rdy <= pack_req;
								end if;
							end if;
						else
							value := resize(data_length, value'length);
						end if;
						pack_length <= reverse(std_logic_vector(value(8-1 downto 0)));
					end if;

					if value(8-1 downto 0)=x"00" then
						pack_frm <= '0';
					else
						pack_frm <= (pack_req xor pack_rdy);
					end if;
				end process;

				serlzr_frm  <= (pack_req xor pack_rdy) and fifo_irdy;
				serlzr_irdy <= serlzr_frm;
				serlzr_e : entity hdl4fpga.serlzr
				generic map (
					lsdfirst => false)
				port map (
					src_clk  => so_clk,
					src_frm  => serlzr_frm,
					src_irdy => serlzr_irdy,
					src_trdy => serlzr_trdy,
					src_data => serlzr_data,
					dst_clk  => so_clk,
					dst_irdy => pack_irdy,
					dst_trdy => pack_trdy,
					dst_data => pack_data);

				sopack_e : entity hdl4fpga.sio_pack
				port map (
					sio_clk => so_clk,
					si_frm  => pack_frm,
					si_rid  => x"18",
					si_len  => pack_length,
					si_irdy => pack_irdy,
					si_trdy => pack_trdy,
					si_data => pack_data,

					so_irdy => sodata_irdy,
					so_trdy => sodata_trdy,
					so_data => sodata_data);

				so_frm <= 
					(txrgtr0_rdy xor txrgtr0_req) or
					(txrgtr1_rdy xor txrgtr1_req) or
					(pack_rdy    xor pack_req);
-- 
				sodata_trdy <=
					so_trdy when (pack_rdy  xor  pack_req)='1' else
					'0';

				so_irdy <= 
					txrgtr0_irdy when (txrgtr0_rdy xor txrgtr0_req)='1' else
					txrgtr1_irdy when (txrgtr1_rdy xor txrgtr1_req)='1' else
					sodata_irdy  when (pack_rdy    xor pack_req)='1'    else
					'0';
-- 
				so_data <= 
					xxx_data     when ((txrgtr0_rdy xor txrgtr0_req) and xxx_xxx)='1' else
					txrgtr0_data when (txrgtr0_rdy xor txrgtr0_req)='1' else
					txrgtr1_data when (txrgtr1_rdy xor txrgtr1_req)='1' else
					reverse(sodata_data,8)  when (pack_rdy    xor pack_req)='1'    else
					(so_data'range => '-');

--	tp(1) <= so_frm;
--	tp(2) <= 
--			txrgtr0_irdy and so_trdy when (txrgtr0_rdy xor txrgtr0_req)='1' else
--			'0';
--	tp(3 to 3+so_data'length-1) <=
--					xxx_data     when ((txrgtr0_rdy xor txrgtr0_req) and xxx_xxx)='1' else
--					txrgtr0_data when (txrgtr0_rdy xor txrgtr0_req)='1' else
--					(1 to 8=> '0');
--
			end block;

		end block;
	end block;

	adapter_b : block

		constant sync_lat  : natural := 4;
		constant dma_lat   : natural := latencies_tab(profile).adapter;

		signal hzcntr      : std_logic_vector(unsigned_num_bits(video_settings**".timings.hz.total"-1)-1 downto 0);
		signal vtcntr      : std_logic_vector(unsigned_num_bits(video_settings**".timings.vt.total"-1)-1 downto 0);
		signal hzsync      : std_logic;
		signal vtsync      : std_logic;
		signal hzon        : std_logic;
		signal vton        : std_logic;
		signal video_hzon  : std_logic;
		signal video_vton  : std_logic;

		signal graphics_di : std_logic_vector(ctlr_do'range);
		signal graphics_dv : std_logic;
		signal pixel       : std_logic_vector(video_pixel'range);

		signal ctlrvideo_irdy : std_logic;
		signal dma_rdy : std_logic;

		constant pixel_width : natural := pixel'length; -- Xilinx ISE's complaint

	begin

		sync_e : entity hdl4fpga.video_sync
		generic map (
			timings      => video_settings**".timings")
		port map (
			video_clk    => video_clk,
			video_hzcntr => hzcntr,
			video_vtcntr => vtcntr,
			video_hzsync => hzsync,
			video_vtsync => vtsync,
			video_hzon   => hzon,
			video_vton   => vton);

		dmao_dv_e : entity hdl4fpga.latency
		generic map (
			n => 1,
			d => (0 to 1-1 => dma_lat))
		port map (
			clk   => ctlr_clk,
			di(0) => dmavideo_do_dv,
			do(0) => graphics_dv);

		dmao_data_e : entity hdl4fpga.latency
		generic map (
			n => graphics_di'length,
			d => (0 to graphics_di'length-1 => dma_lat))
		port map (
			clk => ctlr_clk,
			di  => dma_do,
			do  => graphics_di);

		dmao_rdy_e : entity hdl4fpga.latency
		generic map (
			n => 1,
			d => (0 to 1-1 => dma_lat))
		port map (
			clk   => ctlr_clk,
			di(0) => dmavideo_rdy,
			do(0) => dma_rdy);

		graphics_e : entity hdl4fpga.graphics
		generic map (
			video_width => video_settings**".timings.hz.active")
		port map (
			ctlr_inirdy => ctlr_inirdy,
			ctlr_clk    => ctlr_clk,
			ctlr_di_dv  => graphics_dv,
			ctlr_di     => graphics_di,
			base_addr   => base_addr,
			dmacfg_clk  => si_clk,
			dmacfg_req  => dmacfgvideo_req,
			dmacfg_rdy  => dmacfgvideo_rdy,
			dma_req     => dmavideo_req,
			dma_rdy     => dma_rdy,
			dma_len     => dmavideo_len,
			dma_addr    => dmavideo_addr,
			video_clk   => video_clk,
			video_hzon  => hzon,
			video_vton  => vton,
			video_pixel => pixel);

		topixel_e : entity hdl4fpga.latency
		generic map (
			n => pixel_width,
			d => (0 to pixel_width => sync_lat))
		port map (
			clk => video_clk,
			di  => pixel,
			do  => video_pixel);

		tosync_e : entity hdl4fpga.latency
		generic map (
			n => 4,
			d => (0 to 4-1 => sync_lat))
		port map (
			clk => video_clk,
			di(0) => hzon,
			di(1) => vton,
			di(2) => hzsync,
			di(3) => vtsync,
			do(0) => video_hzon,
			do(1) => video_vton,
			do(2) => video_hzsync,
			do(3) => video_vtsync);

		video_blank <= not video_hzon or not video_vton;

		-- HDMI/DVI VGA --
		----------------

		dvi_b : block
			signal dvid_blank : std_logic;
			signal dvid_rgb : std_logic_vector(0 to 3*8-1);

		begin

			dvid_blank <= video_blank;
			process (video_pixel)
				variable urgb  : unsigned(dvid_rgb'range);
				variable pixel : unsigned(0 to video_pixel'length-1);
			begin
				urgb := (others => '0');
				pixel := unsigned(video_pixel);

				urgb(0 to red_length-1) := pixel(0 to red_length-1);
				urgb  := urgb rol 8;
				pixel := pixel sll red_length;

				urgb(0 to green_length-1) := pixel(0 to green_length-1);
				urgb  := urgb rol 8;
				pixel := pixel sll green_length;

				urgb(0 to blue_length-1) := pixel(0 to blue_length-1);
				urgb  := urgb rol 8;
				pixel := pixel sll blue_length;

				dvid_rgb <= std_logic_vector(urgb);
			end process;

			dvi_e : entity hdl4fpga.dvi
			generic map (
				fifo_mode => false, --dvid_fifo,
				gear  => video_gear)
			port map (
				clk   => video_clk,
				rgb   => dvid_rgb,
				hsync => video_hzsync,
				vsync => video_vtsync,
				blank => dvid_blank,
				cclk  => video_shift_clk,
				chnc  => dvid_crgb(video_gear*4-1 downto video_gear*3),
				chn2  => dvid_crgb(video_gear*3-1 downto video_gear*2),  
				chn1  => dvid_crgb(video_gear*2-1 downto video_gear*1),  
				chn0  => dvid_crgb(video_gear*1-1 downto video_gear*0));

		end block;

	end block;

	dev_req    <= (0 => dmavideo_req,    1 => dmaio_req);
	dmacfg_req <= (0 => dmacfgvideo_req, 1 => dmacfgio_req);
	dev_len    <= dmavideo_len  & dmaio_len(dmactlr_len'range);
	dev_addr   <= dmavideo_addr & dmaio_addr(dmactlr_addr'range);
	dev_we     <= '0'           & not dmaio_rd;
	(dmacfgvideo_rdy, dmacfgio_rdy) <= dmacfg_rdy;
	(dmavideo_rdy,    dmaio_rdy)    <= dev_rdy;

	dmactlr_b : block
		constant buffdo_lat : natural := latencies_tab(profile).ddro;
		signal   dev_do_dv  : std_logic_vector(dev_gnt'range);
		signal   gnt_dv     : std_logic_vector(dev_gnt'range);
		signal   dma_rdy    : std_logic_vector(dev_rdy'range);
		signal   burst_ref  : std_logic;
	begin
		burst_ref <= ctlr_refreq when intrp_trans else '0';
		dmactlr_e : entity hdl4fpga.dmactlr
		generic map (
			burst_length => burst_length,
			data_gear    => gear,
			bank_size    => ctlrphy_b'length,
			addr_size    => ctlrphy_a'length,
			coln_size    => coln_size)
		port map (
			devcfg_clk   => si_clk,
			devcfg_req   => dmacfg_req,
			devcfg_rdy   => dmacfg_rdy,
			dev_len      => dev_len,
			dev_addr     => dev_addr,
			dev_we       => dev_we,

			dev_req      => dev_req,
			dev_gnt      => dev_gnt,
			dev_rdy      => dma_rdy,

			ctlr_clk     => ctlr_clk,
			ctlr_cl      => ctlr_cl,

			ctlr_inirdy  => ctlr_inirdy,
			ctlr_refreq  => burst_ref,

			ctlr_frm     => ctlr_frm,
			ctlr_trdy    => ctlr_trdy,
			ctlr_fch     => ctlr_fch,
			ctlr_cmd     => ctlr_cmd,
			ctlr_rw      => ctlr_rw,
			ctlr_alat    => ctlr_alat,
			ctlr_blat    => ctlr_blat,
			ctlr_b       => ctlr_b,
			ctlr_a       => ctlr_a);

		gntlat_e : entity hdl4fpga.latency
		generic map (
			n => dev_gnt'length,               -- Latency value depends on DRAM CAS latency.
			d => (0 to dev_gnt'length-1 => 4)) -- It should be dynamic. A fix value of 4 seems to work.
		port map (                             -- A wrong value jams transfer between host and fpga.
			clk => ctlr_clk,
			di  => dev_gnt,
			do  => gnt_dv);
		dev_do_dv <= (dev_gnt'range => ctlr_do_dv(0)) and gnt_dv;

		dmadv_e : entity hdl4fpga.latency
		generic map (
			n => 2,
			d => (0 to 2-1 => buffdo_lat))
		port map (
			clk   => ctlr_clk,
			di => dev_do_dv,
			do => dma_do_dv);

		dma_rdy_e : entity hdl4fpga.latency
		generic map (
			n => 2,
			d => (0 to 2-1 => buffdo_lat))
		port map (
			clk   => ctlr_clk,
			di => dma_rdy,
			do => dev_rdy);

		dmado_e : entity hdl4fpga.latency
		generic map (
			n => ctlr_do'length,
			d => (0 to ctlr_do'length-1 => buffdo_lat))
		port map (
			clk => ctlr_clk,
			di  => ctlr_do,
			do  => dma_do);

	end block;

	sdrctlr_b : block
		signal inirdy    : std_logic;
	begin
		sdrctlr_e : entity hdl4fpga.sdram_ctlr
		generic map (
			debug        => debug,
			chip_data    => chip_data,
			ctlr_tcp     => 1.0/sdram_freq,

			phy_data     => phy_data)
		port map (
			ctlr_alat    => ctlr_alat,
			ctlr_blat    => ctlr_blat,
			ctlr_al      => ctlr_al,
			ctlr_bl      => ctlr_bl,
			ctlr_cl      => ctlr_cl,

			ctlr_cwl     => ctlr_cwl,
			ctlr_rtt     => ctlr_rtt,

			ctlr_rst     => ctlr_rst,
			ctlr_clk     => ctlr_clk,
			ctlr_inirdy  => inirdy,

			ctlr_frm     => ctlr_frm,
			ctlr_trdy    => ctlr_trdy,
			ctlr_fch     => ctlr_fch,
			ctlr_rw      => ctlr_rw,
			ctlr_b       => ctlr_b,
			ctlr_a       => ctlr_a,
			ctlr_cmd     => ctlr_cmd,
			ctlr_di_dv   => ctlr_di_dv,
			ctlr_di_req  => ctlr_di_req,
			ctlr_di      => ctlr_di,
			ctlr_dm      => (ctlrphy_dmi'range => '0'),
			ctlr_do_dv   => ctlr_do_dv,
			ctlr_do      => ctlr_do,
			ctlr_refreq  => ctlr_refreq,
			phy_inirdy   => ctlrphy_ini,
			phy_frm      => ctlrphy_irdy,
			phy_trdy     => ctlrphy_trdy,
			phy_rw       => ctlrphy_rw,
			phy_wlrdy    => ctlrphy_wlrdy,
			phy_wlreq    => ctlrphy_wlreq,
			phy_rlrdy    => ctlrphy_rlrdy,
			phy_rlreq    => ctlrphy_rlreq,
			phy_rst      => ctlrphy_rst,
			phy_cke      => ctlrphy_cke,
			phy_cs       => ctlrphy_cs,
			phy_ras      => ctlrphy_ras,
			phy_cas      => ctlrphy_cas,
			phy_odt      => ctlrphy_odt,
			phy_we       => ctlrphy_we,
			phy_b        => ctlrphy_b,
			phy_a        => ctlrphy_a,
			phy_dmi      => ctlrphy_dmi,
			phy_dmo      => ctlrphy_dmo,

			phy_dqi      => ctlrphy_dqi,
			phy_dqt      => ctlrphy_dqt,
			phy_dqo      => ctlrphy_dqo,
			phy_sti      => ctlrphy_sti,
			phy_sto      => ctlrphy_sto,

			phy_dqv      => ctlrphy_dqv,
			phy_dqso     => ctlrphy_dqso,
			phy_dqst     => ctlrphy_dqst);

		inirdy_e : entity hdl4fpga.latency
		generic map (
			n => 1,
			d => (0 to 0 => 0))
		port map (
			clk => ctlr_clk,
			di(0) => inirdy,
			do(0) => ctlr_inirdy);

	end block;
end;
