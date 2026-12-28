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
use hdl4fpga.sdrampkg.all;

architecture tb_hdo of testbench is
	constant descriptor : string  := "{"                &
    		"device:{"                                  &
    			"bLength             :0x12,"            &
    			"bDescriptorType     :0x01,"            &
    			"bcdUSB              :0x0110,"          &
    			"bDeviceClass        :0x00,"            &
    			"bDeviceSubClass     :0x00,"            &
    			"bDeviceProtocol     :0x00,"            &
    			"bMaxPacketSize0     :0x40,"            &
    			"idVendor            :0x1234,"          &
    			"idProduct           :0xabcd,"          &
    			"bcdDevice           :0x0100,"          &
    			"iManufacturer       :0x01,"            &
    			"iProduct            :0x00,"            &
    			"iSerialNumber       :0x00,"            &
    			"bNumConfigurations  :0x01},"           &
    		"configurations:[{"                         &
    			"configuration:{"                       &
    			"bLength             :0x09,"            &
    			"bDescriptorType     :0x02,"            &
    			"wTotalLength        :0x0020,"          &
    			"bNumInterfaces      :0x01,"            &
    			"bConfigurationValue :0x01,"            &
    			"iConfiguration      :0x00,"            &
    			"bmAttribute         :0xc0,"            &
    			"MaxPower            :0x32},"           &
    			"interfaces:[{"                         &
    				"interface:{"                       &
    				"bLength            :0x09,"         &
    				"bDescriptorType    :0x04,"         &
    				"bInterfaceNumber   :0x00,"         &
    				"bAlternateSetting  :0x00,"         &
    				"bNumEndpoints      :0x02,"         &
    				"bInterfaceClass    :0x00,"         &
    				"bInterfaceSubClass :0x00,"         &
    				"bIntefaceProtocol  :0x00,"         &
    				"iInterface         :0x00},"        &
    				"endpoints:[{"                      &
    					"bLength          :0x07,"       &
    					"bDescriptorType  :0x05,"       &
    					"bEndpointAddress :0x01,"       &
    					"bmAttibutes      :0x02,"       &
    					"wMaxPacketSize   :0x0040,"     &
    					"bInterval        :0x00},"      &
    					"{"                             &
    					"bLength          :0x07,"       &
    					"bDescriptorType  :0x05,"       &
    					"bEndpointAddress :0x81,"       &
    					"bmAttibutes      :0x02,"       &
    					"wMaxPacketSize   :0x0040,"     &
    					"bInterval        :0x00}]}]}]," &
    		"strings:["                                 &
    			"string:{"                              &
    				"bLength             :0x04,"        &
    				"bDescriptorType     :0x03},"       &
    			"wLANGID:["                             &
    				"0x0409],"                          &
    			"unicodes:[{"                           &
    				"bLength            :0x12,"         & 
    				"bDescriptorType    :0x03,"         &
    				"bString            :0x"&to_string(to_utf16("HDL4FPGA"),16)&"}]]}";

	constant vt_step  : real := 1.0/2.0**16; -- Volts
	constant settings : string := "{" &   
		"inputs:" & "9"                                                                                        & ',' &
		"waveform:{"                                                                                           &
			"video:{"                                                                                          &
				"dcm:"     & string'(hdl4fpga.xc7a_profiles.video_dcm(".'100mhz'.'64mhz'"))                   & ',' &
				"timings:" & string'(hdl4fpga.videopkg.timings_db**".'1920x1080'.'@60'.'150mhz'")              & ',' &
				"pixel:"   & "{R:8,G:8,B:8}}"                                                                  & ',' &
				"max_delay:"       & hdl4fpga.hdo.to_string(2**14)                                                & ',' &
			"min_storage:"     & "256"                                                                         & ',' & -- samples, storage size will be equal or larger than this
			"num_of_segments:" & "4"                                                                           & ',' &
			"grid:{"                                                                                           &
					"width:"  & hdl4fpga.hdo.to_string(50*32+1)                                                   & ',' &
					"height:" & hdl4fpga.hdo.to_string( 8*32+1)                                                   & ',' &
				"color:"  & "0xff_ff_00_ff"                                                                    & ',' &
				"background-color:" & "0xff_00_00_00}"                                                         & ',' &
			"axis:{"                                                                                           &
				"horizontal:{"                                                                                 &
					"unit:"    & "31.25e-6"                                                                    & ',' &
					"scales:["                                                                                 &
						hdl4fpga.hdo.to_string(2**(0+0)*5**(0+0))                                             & ',' & -- [0]
						hdl4fpga.hdo.to_string(2**(0+0)*5**(0+0))                                             & ',' & -- [1]
						hdl4fpga.hdo.to_string(2**(0+0)*5**(0+0))                                             & ',' & -- [2]
						hdl4fpga.hdo.to_string(2**(0+0)*5**(0+0))                                             & ',' & -- [3]
						hdl4fpga.hdo.to_string(2**(0+0)*5**(0+0))                                             & ',' & -- [4]
						hdl4fpga.hdo.to_string(2**(1+0)*5**(0+0))                                             & ',' & -- [5]
						hdl4fpga.hdo.to_string(2**(2+0)*5**(0+0))                                             & ',' & -- [6]
						hdl4fpga.hdo.to_string(2**(0+0)*5**(1+0))                                             & ',' & -- [7]
						hdl4fpga.hdo.to_string(2**(0+1)*5**(0+1))                                             & ',' & -- [8]
						hdl4fpga.hdo.to_string(2**(1+1)*5**(0+1))                                             & ',' & -- [9]
						hdl4fpga.hdo.to_string(2**(2+1)*5**(0+1))                                             & ',' & -- [10]
						hdl4fpga.hdo.to_string(2**(0+1)*5**(1+1))                                             & ',' & -- [11]
						hdl4fpga.hdo.to_string(2**(0+2)*5**(0+2))                                             & ',' & -- [12]
						hdl4fpga.hdo.to_string(2**(1+2)*5**(0+2))                                             & ',' & -- [13]
						hdl4fpga.hdo.to_string(2**(2+2)*5**(0+2))                                             & ',' & -- [14]
						hdl4fpga.hdo.to_string(2**(0+2)*5**(1+2)) & ']'                                       & ',' &  -- [15]
					"color:"   & "0xff_00_00_00"                                                               & ',' &
					"background-color:" & "0xff_00_ff_ff}"                                                     & ',' &
				"vertical:{"                                                                                   &
					"unit:"  & "2.0e-3"                                                                        & ',' &
					"width:" & hdl4fpga.hdo.to_string(6*8)                                                    & ',' &
					"color:" & "0xff_00_00_00"                                                                 & ',' &
					"background-color : 0xff_00_ff_ff}},"                                                      &
			"textbox:{"                                                                                        &
				"width:"     & hdl4fpga.hdo.to_string(33*8)                                                   & ',' &
				"color:"     & "0xff_ff_00_ff"                                                                 & ',' &
				"background-color:" & "0xff_00_00_00}"                                                         & ',' &
			"main:{"                                                                                           &
				"top:5, left:1, right:0, bottom:0, vertical:1, horizontal:1, background-color: 0xff_00_00_00}" & ',' &
			"segment:{"                                                                                        &
				"top:1, left:1, right:1, bottom:1, vertical:0, horizontal:1, background-color: 0xff_ff_ff_ff}" & ',' &
			"vt:["                                                                                             &
				"{text: 'V P+ V N-', " & "step:1.52587890625e-5"   & ',' & "color: 0xff_00_ff_ff}"    & ',' & -- vt(0)
				"{text: 'A6+  A7-',  " & "step:1.52587890625e-5"   & ',' & "color: 0xff_ff_ff_ff}"    & ',' & -- vt(1)
				"{text: 'A8+  A9-',  " & "step:1.52587890625e-5"   & ',' & "color: 0xff_00_ff_ff}"    & ',' & -- vt(2)
				"{text: 'A10+ A11-', " & "step:1.52587890625e-5"   & ',' & "color: 0xff_ff_ff_ff}"    & ',' & -- vt(3)
				"{text: 'A0',"         & "step:5.0811767578125e-5" & ',' & "color: 0xff_00_ff_ff}"    & ',' & -- vt(4)
				"{text: 'A1',"         & "step:5.0811767578125e-5" & ',' & "color: 0xff_ff_ff_ff}"    & ',' & -- vt(5)
				"{text: 'A2',"         & "step:5.0811767578125e-5" & ',' & "color: 0xff_00_ff_ff}"    & ',' & -- vt(6)
				"{text: 'A3',"         & "step:5.0811767578125e-5" & ',' & "color: 0xff_ff_ff_ff}"    & ',' & -- vt(7)
				"{text: 'A4',"         & "step:5.0811767578125e-5" & ',' & "color: 0xff_00_ff_ff}]}"  & ',' & -- vt(8)
		"sdram:{"                                                                                              &
			"dcm:"       & string'(hdl4fpga.xc7a_profiles.sdram_dcm(".'100mhz'.'400mhz'"))                     & ',' &
			"chip_data:" & string'(hdo(sdram_db)**".MT41K128M16-125")                                          & ',' &
			"phy_data:"  & string'(hdo(phy_db)**".xc7vg4")                                                     & ',' &
			"cwl:"       & "'000'"                                              & ',' &
			"cl:"        & "'0100'}}";

	constant document : string :=
		"{outer:{items:[{value:1},{value:2}],gear:2,enabled:true}," &
		"bits:0b1010,hex:0x2a,ratio:3.5}";
	constant square_items : string := "{items:[1,2,3]}";
	constant brace_items  : string := "{items:{1,2,3}}";
	constant keyed_items  : string := "{items:[value:1,2]}";
	constant stress_document : string :=
		"{a:{b:[{c:{d:{e:42}}}]}," &
		"signed:-17,zero:0,flags:0b1010," &
		"keys:{'4':'001','6':'010','14':'110'}," &
		"duplicate:{x:1,x:2},empty:{},large:[0,1,2,3,4,5,6,7]}";
	constant mixed_document : string := "{root:[{v:{n:9}},{v:[8,7]}]}";
	constant empty_document : string := "{empty:{},list:[],nested:{empty:{}}}";
	constant quoted_document : string :=
		"{text:'a b',quoted:'ab',slash:'ab'}";
	constant deep_document : string :=
		"{a:{b:{c:{d:{e:{f:{g:{h:{i:{j:10}}}}}}}}}}";
	constant numeric_document : string :=
		"{zero:0,negative:-2147483647,hex:0x7f,binary:0b1010_0101}";
	constant long_document : string :=
		"{values:[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]," &
		"text:'abcdefghijklmnopqrstuvwxyz0123456789'}";
	constant large_document : string :=
		"{values:[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63]}";
begin
	process
		constant item : hdo := document**".outer.items[1]";
		variable bits : std_logic_vector(0 to 3);
		variable widebits : std_logic_vector(0 to 7);
		variable keybits : std_logic_vector(0 to 2);
		variable ubits : unsigned(0 to 3);
		variable ubit : std_ulogic;
		variable ivalue : integer;
		variable bvalue : boolean;
		variable rvalue : real;
		variable cvalue : character;
	begin
		-- USB descriptor database generated by the testbench.
		ivalue := descriptor**".device.bLength";
		assert ivalue = 16#12# report "descriptor length lookup failed" severity failure;
		ivalue := descriptor**".device.idVendor";
		assert ivalue = 16#1234# report "descriptor vendor lookup failed" severity failure;
		ivalue := descriptor**".configurations[0].configuration.wTotalLength";
		assert ivalue = 16#20# report "descriptor configuration lookup failed" severity failure;
		ivalue := descriptor**".configurations[0].interfaces[0].endpoints[1].bEndpointAddress";
		assert ivalue = 16#81# report "descriptor endpoint lookup failed" severity failure;

		-- Graphics/SDRAM settings database generated by the testbench.
		ivalue := settings**".inputs";
		assert ivalue = 9 report "settings inputs lookup failed" severity failure;
		ivalue := settings**".waveform.video.pixel.R";
		assert ivalue = 8 report "settings pixel lookup failed" severity failure;
		ivalue := settings**".waveform.max_delay";
		assert ivalue = 2**14 report "settings delay lookup failed" severity failure;
		ivalue := settings**".waveform.grid.width";
		assert ivalue = 50*32+1 report "settings grid width lookup failed" severity failure;
		ivalue := settings**".waveform.grid.height";
		assert ivalue = 8*32+1 report "settings grid height lookup failed" severity failure;
		ivalue := settings**".waveform.axis.horizontal.scales[15]";
		assert ivalue = 2**2*5**3 report "settings scale lookup failed" severity failure;
		rvalue := settings**".waveform.vt[0].step";
		assert abs(rvalue-vt_step) < 1.0e-15 report "settings VT step lookup failed" severity failure;

		ivalue := document**".outer.items[0].value";
		assert ivalue = 1 report "nested item 0 lookup failed" severity failure;
		ivalue := document**".outer.items[1].value";
		assert ivalue = 2 report "nested item 1 lookup failed" severity failure;
		ivalue := document**".outer.gear";
		assert ivalue = 2 report "nested scalar lookup failed" severity failure;
		bvalue := document**".outer.enabled";
		assert bvalue report "boolean lookup failed" severity failure;

		ivalue := item**".value";
		assert ivalue = 2 report "object-valued lookup failed" severity failure;
		ivalue := document**".hex";
		assert ivalue = 16#2a# report "hexadecimal conversion failed" severity failure;
		rvalue := document**".ratio";
		assert rvalue = 3.5 report "real conversion failed" severity failure;
		bits := document**".bits";
		assert bits = "1010" report "binary conversion failed" severity failure;
		ubits := document**".bits";
		assert ubits = "1010" report "unsigned conversion failed" severity failure;
		ubit := document**".bits";
		assert ubit = '0' report "std_ulogic conversion failed" severity failure;

		ivalue := square_items**".items[0]";
		assert ivalue = 1 report "square index 0 failed" severity failure;
		ivalue := square_items**".items[2]";
		assert ivalue = 3 report "square index 2 failed" severity failure;
		ivalue := brace_items**".items[1]";
		assert ivalue = 2 report "brace index 1 failed" severity failure;
		ivalue := keyed_items**".items.value";
		assert ivalue = 1 report "keyed lookup failed" severity failure;
		ivalue := keyed_items**".items[1]";
		assert ivalue = 2 report "mixed lookup failed" severity failure;

		assert length(square_items) = 1 report "length() failed" severity failure;
		assert length(descriptor) = 3 report "descriptor length failed" severity failure;
		assert length(settings) = 3 report "settings length failed" severity failure;
		assert escaped("'a\\\\b'") = "a\\b"
			report "escaped() failed" severity failure;

		-- Empty containers and quoted delimiters.
		assert length(empty_document) = 3 report "empty container length failed" severity failure;
		assert string'(empty_document**".empty") = "{}"
			report "empty object lookup failed" severity failure;
		assert string'(empty_document**".list") = "[]"
			report "empty array lookup failed" severity failure;
		assert string'(quoted_document**".text") = "'a b'"
			report "quoted whitespace lookup failed" severity failure;

		-- Deep nesting and scalar overload coverage.
		ivalue := deep_document**".a.b.c.d.e.f.g.h.i.j";
		assert ivalue = 10 report "deep nesting stress failed" severity failure;
		cvalue := "{ch:\A}"**".ch";
		assert cvalue = 'A' report "character overload failed" severity failure;
		bvalue := "{flag:true}"**".flag";
		assert bvalue report "boolean overload stress failed" severity failure;

		-- Numeric boundary and representation coverage.
		ivalue := numeric_document**".zero";
		assert ivalue = 0 report "numeric zero stress failed" severity failure;
		ivalue := numeric_document**".negative";
		assert ivalue = -2147483647 report "negative boundary failed" severity failure;
		ivalue := numeric_document**".hex";
		assert ivalue = 16#7f# report "hexadecimal stress failed" severity failure;
		widebits := numeric_document**".binary";
		assert widebits = "10100101" report "binary underscore stress failed" severity failure;

		-- Duplicate keys, long arrays, long values, and nested defaults.
		ivalue := "{x:1,x:2,x:3}"**".x";
		assert ivalue = 1 report "duplicate-key stress failed" severity failure;
		ivalue := long_document**".values[15]";
		assert ivalue = 15 report "long-array final index failed" severity failure;
		ivalue := large_document**".values[63]";
		assert ivalue = 63 report "large-array final index failed" severity failure;
		assert string'(long_document**".text") = "'abcdefghijklmnopqrstuvwxyz0123456789'"
			report "long-value lookup failed" severity failure;
		ivalue := deep_document**".a.b.missing=99";
		assert ivalue = 99 report "nested default stress failed" severity failure;

		-- Deep nesting, mixed delimiters, signed values, and zero.
		ivalue := stress_document**".a.b[0].c.d.e";
		assert ivalue = 42 report "deep nesting failed" severity failure;
		ivalue := mixed_document**".root[0].v.n";
		assert ivalue = 9 report "mixed nesting failed" severity failure;
		ivalue := mixed_document**".root[1].v[0]";
		assert ivalue = 8 report "nested array failed" severity failure;
		ivalue := stress_document**".signed";
		assert ivalue = -17 report "signed integer failed" severity failure;
		ivalue := stress_document**".zero";
		assert ivalue = 0 report "zero conversion failed" severity failure;
		ivalue := stress_document**".missing=7";
		assert ivalue = 7 report "default value failed" severity failure;

		-- Quoted numeric keys are distinct from positional indexes.
		keybits := stress_document**".keys.'4'";
		assert keybits = "001" report "quoted key 4 failed" severity failure;
		keybits := stress_document**".keys.'6'";
		assert keybits = "010" report "quoted key 6 failed" severity failure;
		keybits := stress_document**".keys.'14'";
		assert keybits = "110" report "quoted key 14 failed" severity failure;

		-- Duplicate tags resolve consistently, and larger arrays retain order.
		ivalue := stress_document**".duplicate.x";
		assert ivalue = 1 report "duplicate tag resolution failed" severity failure;
		ivalue := stress_document**".large[7]";
		assert ivalue = 7 report "large array boundary failed" severity failure;
		assert length(stress_document) = 8 report "stress object length failed" severity failure;

		report "tb_hdo: all checks passed" severity note;
		wait;
	end process;
end tb_hdo;
