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

library hdl4fpga;
use hdl4fpga.base.all;

entity src_skid is
	port (
		mode     : in  std_logic_vector(0 to 1);
		clk      : in  std_logic;
		src_irdy : in  std_logic; 
		src_trdy : out std_logic;
		src_data : in  std_logic_vector;
		dst_irdy : out std_logic; 
		dst_trdy : in  std_logic;
		dst_data : out std_logic_vector);

	constant flush : std_logic_vector := "00";
end;

architecture beh of src_skid is
	signal loaded : std_logic := '0';
	signal buffr  : std_logic_vector(src_data'range);
begin
		
	process (clk)
	begin
		if rising_edge(clk) then
			if mode=flush then
				loaded <= src_irdy;
			elsif dst_trdy='1' then
				if loaded='1' then
					loaded <= src_irdy;
				end if;
			end if;
			if src_irdy='1' then
				buffr <= src_data;
			end if;
		end if;
	end process;

	src_trdy <= '1' when mode=flush else dst_trdy;
	dst_irdy <= loaded or src_irdy;
	dst_data <= buffr when loaded='1' else src_data;
end;

library ieee;
use ieee.std_logic_1164.all;

library hdl4fpga;
use hdl4fpga.base.all;

entity dst_skid is
	generic (
		check_dov : boolean);
	port (
		mode     : in  std_logic_vector(0 to 1);
		clk      : in  std_logic;
		src_irdy : in  std_logic; 
		src_trdy : out std_logic;
		src_data : in  std_logic_vector;
		dst_irdy : buffer std_logic; 
		dst_trdy : in  std_logic;
		dst_data : out std_logic_vector);

	constant flush : std_logic_vector := "00";
end;

architecture beh of dst_skid is
	signal valid  : std_logic := '0';
	signal loaded : std_logic := '0';
	signal buffr  : std_logic_vector(src_data'range);
begin
		
	process (mode, clk)
	begin
		if mode=flush then
			loaded <= '0';
			valid  <= '0';
		elsif rising_edge(clk) then
			if dst_trdy='1' then
				if valid='0' then
					loaded <= '0';
				end if;
			elsif valid='1' then
				loaded <= '1';
			end if;
			valid <= (dst_trdy and (src_irdy or not setif(check_dov))) or (not dst_irdy and src_irdy);
		end if;
	end process;

	process (mode, clk)
	begin
		if rising_edge(clk) then
			if valid='1' then
				buffr <= src_data;
			end if;
		end if;
	end process;

	dst_irdy <= valid or loaded;
	dst_data <= buffr when loaded='1' else src_data;
	src_trdy <= dst_trdy or (not dst_irdy and src_irdy);
end;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library hdl4fpga;
use hdl4fpga.base.all;

entity fifo is
	generic (
		debug      : boolean := false;
		max_depth  : natural;
		mem_data   : std_logic_vector := (0 to 0 => '0');
		latency    : natural := 0;
		check_sov  : boolean := false;
		check_dov  : boolean := false);
	port (
		mode       : in  std_logic_vector(0 to 1) := "10";

		src_clk    : in  std_logic;
		src_irdy   : in  std_logic := '1';
		src_trdy   : buffer std_logic;
		src_data   : in  std_logic_vector;


		dst_clk    : in  std_logic;
		dst_irdy   : buffer std_logic;
		dst_trdy   : in  std_logic := '1';
		dst_data   : buffer std_logic_vector);

	constant addr_length : natural := unsigned_num_bits(max_depth)-1;
	constant flush       : std_logic_vector := "00";
	constant rollback    : std_logic_vector := "01";
	constant commit      : std_logic_vector := "10";
	constant queue       : std_logic_vector := "11";

end;

architecture def of fifo is

	subtype addr_range is natural range 1 to addr_length;
	signal rd_data     : std_logic_vector(0 to src_data'length-1);

	signal src_bptr    : std_logic_vector(0 to addr_length);

	signal sskid_irdy  : std_logic;
	signal sskid_trdy  : std_logic;
	signal sskid_data  : std_logic_vector(src_data'range);

	signal src_fwdaddr : std_logic_vector(0 to 0);
	signal dst_fwdaddr : std_logic_vector(0 to 0);

	signal srccmp_req  : std_logic_vector(0 to 0);
	signal srccmp_rdy  : std_logic_vector(0 to 0);
	signal dstcmp_req  : std_logic_vector(0 to 0);
	signal dstcmp_rdy  : std_logic_vector(0 to 0);

begin

	assert max_depth=2**addr_length
		report "fifo_depth should be a power of 2"
		severity FAILURE;

	wr_b : block
		signal fwd_addr : std_logic_vector(0 to 0);
    	signal cmp : unsigned(wr_gptr'range) := (others => '0');
	begin

    	srcskid_e : entity hdl4fpga.src_skid
    	port map(
    		mode     => mode,
    		clk      => src_clk,
    		src_irdy => src_irdy,
    		src_trdy => src_trdy,
    		src_data => src_data,
    		dst_irdy => sskid_irdy,
    		dst_trdy => sskid_trdy,
    		dst_data => sskid_data);
    		
    	process(src_clk)
    		variable cntr : unsigned(wr_gptr'range) := (others => '0');
    	begin
    		if rising_edge(src_clk) then
    			case mode is
    			when flush =>
    				cntr := src_cmp;
    				cmp  <= cntr;
    			when rollback =>
    				cntr := cmp;
    			when others =>
    				if sskid_irdy='1' then
    					if sskid_trdy='1' or not check_sov then
    						cntr := cntr + 1;
    					end if;
    				end if;
    				if mode=commit then
    					cmp <= cntr;
    				end if;
    			end case;
    			src_bptr <= std_logic_vector(cntr);
				src_fwdaddr(0) <= not srccmp_rdy;
				srccmp_rdy <= srccmp_req;
    		end if;
    	end process;

   		forward_i : entity hdl4fpga.dpram
   		port map(
   			wr_clk  => src_clk,
   			wr_addr => srccmp_rdy,
   			wr_data => src_bptr,
   			rd_addr => dst_fwdaddr;
   			rd_data => dst_cmp);

	end block;

	sskid_trdy <= '1' when src_bptr(addr_range) /= src_cmp(addr_range) and src_bptr(0)=src_cmp(0) else '0';

	fifo_b : block

		signal rd_addr : std_logic_vector(addr_range);
		signal wr_addr : std_logic_vector(addr_range);
		signal wr_ena  : std_logic;

	begin

		wr_ena  <= sskid_irdy and sskid_trdy when check_sov else sskid_irdy;
		wr_addr <= src_bptr(addr_range);
		rd_addr <= dst_bptr(addr_range);

		mem_e : entity hdl4fpga.dpram(def)
		generic map (
			synchronous_rdaddr => false,
			synchronous_rddata => setif(latency > 0),
			bitdata => mem_data)
		port map (
			wr_clk  => src_clk,
			wr_ena  => wr_ena,
			wr_addr => wr_addr,
			wr_data => sskid_data,

			rd_clk  => dst_clk,
			rd_addr => rd_addr,
			rd_data => rd_data);

	end block;

	rd_b : block
		signal lat_irdy : std_logic;
		signal lat_trdy : std_logic;
		signal fwd_addr : std_logic_vector(0 to 0);

	begin
    	lat_irdy <= '1' when wr_gcmp /= rd_gptr else '0';

    	process(src_clk, dst_clk)
    		variable cntr : unsigned(rd_gptr'range) := (others => '0');
    	begin
    		if rising_edge(dst_clk) then
    			if (lat_irdy='1' or not check_dov) and lat_trdy='1' then
    				cntr := cntr + 1;
    			end if;
    			dst_bptr <= std_logic_vector(cntr(dst_bptr'range));
    		end if;
			dst_fwdaddr(0) <= not dstcmp_rdy;
			srccmp_rdy <= srccmp_req;
    	end process;

   		forward_i : entity hdl4fpga.dpram
   		port map(
   			wr_clk  => dst_clk,
   			wr_addr => srccmp_rdy,
   			wr_data => dst_bptr,
   			rd_addr => src_fwdaddr;
   			rd_data => src_cmp);

    	latency_g : if latency > 0 generate 
    		dstskid_i : entity hdl4fpga.dst_skid
    		generic map (
    			check_dov => check_dov)
    		port map (
    			mode     => mode,
    			clk      => dst_clk,
    			src_irdy => lat_irdy,
    			src_trdy => lat_trdy,
    			src_data => rd_data,
    			dst_irdy => dst_irdy,
    			dst_trdy => dst_trdy,
    			dst_data => dst_data);
    	end generate;

		latency0_g : if latency = 0 generate
			dst_irdy <= lat_irdy;
			lat_trdy <= dst_trdy;
			dst_data <= rd_data;
		end generate;

	end block;
end;
