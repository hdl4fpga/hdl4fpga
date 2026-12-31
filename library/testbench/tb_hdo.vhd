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
				"max_delay:"       & natural'image(2**14)                                                & ',' &
			"min_storage:"     & "256"                                                                         & ',' & -- samples, storage size will be equal or larger than this
			"num_of_segments:" & "4"                                                                           & ',' &
			"grid:{"                                                                                           &
					"width:"  & natural'image(50*32+1)                                                   & ',' &
					"height:" & natural'image( 8*32+1)                                                   & ',' &
				"color:"  & "0xff_ff_00_ff"                                                                    & ',' &
				"background-color:" & "0xff_00_00_00}"                                                         & ',' &
			"axis:{"                                                                                           &
				"horizontal:{"                                                                                 &
					"unit:"    & "31.25e-6"                                                                    & ',' &
					"scales:["                                                                                 &
						natural'image(2**(0+0)*5**(0+0))                                             & ',' & -- [0]
						natural'image(2**(0+0)*5**(0+0))                                             & ',' & -- [1]
						natural'image(2**(0+0)*5**(0+0))                                             & ',' & -- [2]
						natural'image(2**(0+0)*5**(0+0))                                             & ',' & -- [3]
						natural'image(2**(0+0)*5**(0+0))                                             & ',' & -- [4]
						natural'image(2**(1+0)*5**(0+0))                                             & ',' & -- [5]
						natural'image(2**(2+0)*5**(0+0))                                             & ',' & -- [6]
						natural'image(2**(0+0)*5**(1+0))                                             & ',' & -- [7]
						natural'image(2**(0+1)*5**(0+1))                                             & ',' & -- [8]
						natural'image(2**(1+1)*5**(0+1))                                             & ',' & -- [9]
						natural'image(2**(2+1)*5**(0+1))                                             & ',' & -- [10]
						natural'image(2**(0+1)*5**(1+1))                                             & ',' & -- [11]
						natural'image(2**(0+2)*5**(0+2))                                             & ',' & -- [12]
						natural'image(2**(1+2)*5**(0+2))                                             & ',' & -- [13]
						natural'image(2**(2+2)*5**(0+2))                                             & ',' & -- [14]
						natural'image(2**(0+2)*5**(1+2)) & ']'                                       & ',' &  -- [15]
					"color:"   & "0xff_00_00_00"                                                               & ',' &
					"background-color:" & "0xff_00_ff_ff}"                                                     & ',' &
				"vertical:{"                                                                                   &
					"unit:"  & "2.0e-3"                                                                        & ',' &
					"width:" & natural'image(6*8)                                                    & ',' &
					"color:" & "0xff_00_00_00"                                                                 & ',' &
					"background-color : 0xff_00_ff_ff}},"                                                      &
			"textbox:{"                                                                                        &
				"width:"     & natural'image(33*8)                                                   & ',' &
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
	constant sliced_items : string(10 to 22) := "[{a:1},{b:2}]";
	constant empty_string : string := "";
	constant ws_document : string :=
		"   {   a  :  1 ,   b :  [  {  c :  2  } ,  {  d :  3  }  ]  ,  e :  'x , y ] z'   }   ";
	constant deep20_document : string :=
		"{l0:{l1:{l2:{l3:{l4:{l5:{l6:{l7:{l8:{l9:{l10:{l11:{l12:{l13:{l14:{l15:{l16:{l17:{l18:{l19:77}}}}}}}}}}}}}}}}}}}}";
	constant deep32_document : string :=
		"{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{a:{v:32}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}}";
	constant arr128_document : string :=
		"{v:[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31," &
		"32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63," &
		"64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95," &
		"96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115,116,117,118,119,120,121,122,123,124,125,126,127]}";
	constant ctrlws_document : string :=
		HT & "{" & LF & CR & " a" & HT & ":" & CR & " 1 ," & LF & " b : [" & HT & "2" & LF & "," & CR & " 3 ] }" & HT;
	constant special_keys_document : string :=
		"{'background-color':0x1f_00_00_00,'@60':60,'a.b':7," &
		"dq:" & '"' & "x,y:z[1]{2}'q'" & '"' & ",sq:'p,q:r" & '"' & "d" & '"' & "'}";
	constant high_slice : string(50 to 70) := "{p:[{q:11},{q:22}]}  ";
	constant compact_slice : string(20 to 30) := "abc  d'e f'";
	constant escaped_slice : string(15 to 28) := "pre 'a b' post";
	constant cmp_slice_a   : string(30 to 34) := "alpha";
	constant cmp_slice_b   : string(40 to 44) := "alpha";
	constant cmp_slice_c   : string(50 to 54) := "alpxa";
begin
	process
		function is_empty_slv (
			constant v : std_logic_vector)
			return boolean is
		begin
			return v'length = 0;
		end;
		function str_len (
			constant s : string)
			return natural is
		begin
			return s'length;
		end;
		-- Builds {k0:{v:0,r:0.5},k1:{v:1,r:1.5},...} to stress long objects.
		function many_keys (
			constant n : positive)
			return string is
			variable buf : string(1 to 32*n+2);
			variable len : natural := 0;
			procedure add (
				constant t : in string) is
			begin
				buf(len+1 to len+t'length) := t;
				len := len + t'length;
			end;
		begin
			add("{");
			for i in 0 to n-1 loop
				if i > 0 then
					add(",");
				end if;
				add("k" & natural'image(i) & ":{v:" & natural'image(i) & ",r:" & natural'image(i) & ".5}");
			end loop;
			add("}");
			return buf(1 to len);
		end;
		constant keys200 : string := many_keys(200);
		constant proc_doc : string(11 to 17) := "k:[1,2]";
		variable vpos, tpos : positive;
		variable vlen, tlen : natural;
		variable ebuf : string(1 to 16);
		variable elen : natural;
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
		ubits := unsigned(std_logic_vector'(document**".bits"));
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

		-- length() edge cases: empty, whitespace, scalars, nested containers, quotes, escapes, paths.
		assert length(empty_string) = 0 report "empty string length failed" severity failure;
		assert length("   ") = 0 report "whitespace-only length failed" severity failure;
		assert length("abc") = 1 report "scalar length failed" severity failure;
		assert length("'a{b,c}'") = 1 report "quoted scalar with braces length failed" severity failure;
		assert length("{}") = 0 report "empty object length failed" severity failure;
		assert length("[]") = 0 report "empty array length failed" severity failure;
		assert length("{,}") = 0 report "empty comma object length failed" severity failure;
		assert length("{a:1,b:2,}") = 2 report "trailing comma length failed" severity failure;
		assert length("[{a:1},{b:2}]") = 2 report "nested object array length failed" severity failure;
		assert length("[[1,2],[3,4]]") = 2 report "nested array length failed" severity failure;
		assert length("[{}]") = 1 report "single empty object elem length failed" severity failure;
		assert length("[{},{}]") = 2 report "multiple empty object elem length failed" severity failure;
		assert length("[1,{a:2},3]") = 3 report "mixed array length failed" severity failure;
		assert length("[{a:1},2,[3,4]]") = 3 report "mixed nested array length failed" severity failure;
		assert length(hdo(sdr_init_data)**".ddr3.seq") = 16 report "ddr3 init seq length failed" severity failure;
		assert length("foo:{a:1,b:2}") = 2 report "tagged object length failed" severity failure;
		assert length("foo:[{a:1},{b:2}]") = 2 report "tagged nested array length failed" severity failure;
		assert length("{a:'x,y',b:" & '"' & "it's,ok" & '"' & "}") = 2 report "mismatched quote length failed" severity failure;
		assert length("{a:'[1,2]',b:" & '"' & "{x:1,y:2}" & '"' & "}") = 2 report "quoted delimiter length failed" severity failure;
		assert length("{a:'x\\',b:2}") = 2 report "escaped backslash length failed" severity failure;
		assert length("{a:'x\'y,z',b:2}") = 2 report "escaped quote length failed" severity failure;
		assert length("{a:[1,2],b:3}.a") = 2 report "trailing path array length failed" severity failure;
		assert length("{a:1,b:2}.a") = 1 report "trailing path scalar length failed" severity failure;
		assert length("{a:1}[0]") = 1 report "trailing index length failed" severity failure;
		assert length("{a:1,b:2}.missing") = 0 report "trailing missing path length failed" severity failure;
		assert length("{a:1,b:2}.missing={x:1,y:2,z:3}") = 3 report "trailing default length failed" severity failure;
		assert length(sliced_items) = 2 report "non-unit sliced array length failed" severity failure;
		assert length(large_document**".values") = 64 report "large array length failed" severity failure;

		-- Embedded paths, defaults, pathless resolve/tag, whitespace, and non-unit slices.
		assert tag("foo:{a:1,b:2}") = "foo" report "tag() stress failed" severity failure;
		assert string'(resolve("foo:{a:1,b:2}")) = "{a:1,b:2}" report "pathless resolve() failed" severity failure;
		assert string'(resolve("0x2a")) = "0x2a" report "scalar resolve() failed" severity failure;
		assert string'(hdo'("{a:1,b:2}")**"") = "{a:1,b:2}" report "empty path ** failed" severity failure;
		assert string'(hdo'("{a:1}")**"   ") = "{a:1}" report "whitespace path ** failed" severity failure;
		assert string'(hdo'("{a:1}")**"   .a") = "1" report "leading whitespace path ** failed" severity failure;
		assert string'(hdo'("{a:1}")**"=[2]") = "{a:1}" report "leading = without obj path failed" severity failure;
		assert string'(hdo'("[xx:{yy:4}].xx")**".yy") = "4" report "embedded path ** failed" severity failure;
		assert string'(hdo'("[xx:{yy:4}].missing={yy:7}")**".yy") = "{yy:7}" report "embedded default swallow failed" severity failure;
		assert string'(hdo'("{a:1}.a=99")**".yy") = "1" report "embedded hit with default swallow failed" severity failure;
		assert string'(hdo'("[xx:{yy:4}].missing")**".yy=9") = "9" report "embedded miss with path default failed" severity failure;
		assert string'(hdo'("[xx:{yy:4}].missing")**"=99") = "99" report "embedded miss with =default failed" severity failure;
		assert string'(hdo'("{a:1}")**".missing=foo:bar") = "bar" report "tagged default ** failed" severity failure;
		assert string'(hdo'("{a:1}")**".missing") = "" report "missing without default ** failed" severity failure;
		assert string'(hdo'("{a:1}")**".a.b=99") = "99" report "step 2 miss default ** failed" severity failure;
		assert string'(hdo'(sliced_items)**"[1].b") = "2" report "non-unit sliced ** failed" severity failure;
		assert string'(hdo'("[10,20,30]")**2) = "30" report "natural index ** failed" severity failure;
		assert to_integer(hdo'(settings)**".waveform.axis.horizontal.scales"**15) = 2**2*5**3
			report "settings scale natural ** failed" severity failure;

		-- Whitespace-heavy, quoted/escaped values, and 20-level deep nesting.
		assert string'(hdo'(ws_document)**".b[1].d") = "3" report "ws_document nested lookup failed" severity failure;
		assert string'(hdo'(ws_document)**".e") = "'x , y ] z'" report "ws_document quoted delimiter failed" severity failure;
		assert string'(hdo'("{a:'x\'y',b:2}")**".a") = "'x\'y'" report "escaped quote value failed" severity failure;
		assert integer'(hdo'(deep20_document)**".l0.l1.l2.l3.l4.l5.l6.l7.l8.l9.l10.l11.l12.l13.l14.l15.l16.l17.l18.l19") = 77
			report "20-level deep nesting stress failed" severity failure;

		-- Key comparison edge cases via lookup (plain, prefix, quoted, escaped).
		assert integer'(hdo'("{ab:1,abc:2,abcd:3}")**".ab") = 1 report "prefix key ab failed" severity failure;
		assert integer'(hdo'("{ab:1,abc:2,abcd:3}")**".abc") = 2 report "prefix key abc failed" severity failure;
		assert integer'(hdo'("{ab:1,abc:2,abcd:3}")**".abcd") = 3 report "prefix key abcd failed" severity failure;
		assert integer'(hdo'("{bLength:1,idVendor:2}")**".idVendor") = 2 report "plain key mismatch scan failed" severity failure;

		-- escaped(), to_stdlogicvector(), to_real(), std_ulogic, and scalar defaults.
		assert escaped("plain") = "plain" report "escaped plain fast path failed" severity failure;
		assert escaped("") = "" report "escaped empty failed" severity failure;
		assert escaped("'a\\b'") = "a\b" report "escaped backslash failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0x2a")) = "00101010" report "to_stdlogicvector hex failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0b1010_0101")) = "10100101" report "to_stdlogicvector bin underscore failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0b-XZ")) = "-XZ" report "to_stdlogicvector meta failed" severity failure;
		assert abs(real'(hdo'("{s:1.52587890625e-5}")**".s") - 1.0/2.0**16) < 1.0e-15 report "to_real vt_step failed" severity failure;
		assert abs(real'(hdo'("{s:31.25e-6}")**".s") - 31.25e-6) < 1.0e-15 report "to_real 31.25e-6 failed" severity failure;
		assert abs(real'(hdo'("{s:-2.25}")**".s") - (-2.25)) < 1.0e-15 report "to_real -2.25 failed" severity failure;
		assert abs(real'(hdo'("{s:1.25e+2}")**".s") - 125.0) < 1.0e-12 report "to_real 1.25e+2 failed" severity failure;
		assert std_ulogic'(hdo'("{b:1}")**".b") = '1' report "std_ulogic plain 1 failed" severity failure;
		assert std_ulogic'(hdo'("{b:  '0'}")**".b") = '0' report "std_ulogic ws quoted 0 failed" severity failure;
		assert std_ulogic'(hdo'("{b:\1}")**".b") = '1' report "std_ulogic escaped 1 failed" severity failure;
		assert std_ulogic'(hdo'("{b:a}")**".b") = '-' report "std_ulogic other failed" severity failure;
		assert std_ulogic'(hdo'("{b:1}")**".missing") = 'X' report "std_ulogic missing failed" severity failure;
		assert boolean'(hdo'("{ok:true}")**".ok") report "boolean ** failed" severity failure;
		assert not boolean'(hdo'("{ok:true}")**".missing=false") report "boolean default ** failed" severity failure;
		assert integer'(hdo'("{n:42}")**".missing=7") = 7 report "integer default ** failed" severity failure;
		assert real'(hdo'("{r:3.5}")**".missing=2") = 2.0 report "real default ** failed" severity failure;
		assert std_logic_vector'(hdo'("{v:0b1010}")**".missing=0b0101") = "0101" report "slv default ** failed" severity failure;
		assert character'(hdo'("{c:\A}")**".missing=Z") = 'Z' report "character default ** failed" severity failure;

		-- Exact 32-level nesting limit (parse_value stack bound) and 128-element array.
		assert integer'(hdo'(deep32_document)**".a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.v") = 32
			report "32-level deep nesting limit failed" severity failure;
		assert length(hdo'(arr128_document)**".v") = 128 report "128-element array length failed" severity failure;
		assert integer'(hdo'(arr128_document)**".v[0]") = 0 report "128-element array [0] failed" severity failure;
		assert integer'(hdo'(arr128_document)**".v[64]") = 64 report "128-element array [64] failed" severity failure;
		assert integer'(hdo'(arr128_document)**".v[127]") = 127 report "128-element array [127] failed" severity failure;

		-- Brace/bracket key paths, tagged arrays, whitespace in paths, and control whitespace.
		assert integer'(hdo'("{a:1,b:2}")**"{b}") = 2 report "brace key path failed" severity failure;
		assert integer'(hdo'("{a:1,b:2}")**"['b']") = 2 report "bracket quoted key path failed" severity failure;
		assert integer'(hdo'("foo:[10,20,30]")**"[2]") = 30 report "tagged array element lookup failed" severity failure;
		assert integer'(hdo'("{a:foo:[10,20,30]}")**".a[2]") = 30 report "double-tagged array element lookup failed" severity failure;
		assert integer'(hdo'("{a:foo:{b:17}}")**".a.b") = 17 report "double-tagged object lookup failed" severity failure;
		assert integer'(hdo'("{a:foo:bar:[4,5,6]}")**".a[1]") = 5 report "triple-tagged array element lookup failed" severity failure;
		assert string'(hdo'("{content:0x1122,content:0x3344}")**"[ 0].content=") = "0x1122" report "indexed scalar keyed lookup [ 0].content failed" severity failure;
		assert string'(hdo'("{content:0x1122,content:0x3344}")**"[ 1].content=") = "0x3344" report "indexed scalar keyed lookup [ 1].content failed" severity failure;
		assert string'(hdo'("{content:0x1122,content:0x3344}")**"[0].other=fallback") = "fallback" report "indexed scalar keyed mismatch default failed" severity failure;
		assert integer'(hdo'("{a:1,b:2}")**" . b ") = 2 report "whitespace in path failed" severity failure;
		assert integer'(hdo'(ctrlws_document)**".a") = 1 report "control whitespace key a failed" severity failure;
		assert integer'(hdo'(ctrlws_document)**".b[1]") = 3 report "control whitespace array [1] failed" severity failure;
		assert length(ctrlws_document) = 2 report "control whitespace length failed" severity failure;

		-- Special-character quoted keys and mixed quote delimiters in values.
		assert integer'(hdo'(special_keys_document)**".'background-color'") = 16#1f000000#
			report "dashed quoted key hex lookup failed" severity failure;
		assert integer'(hdo'(special_keys_document)**".'@60'") = 60 report "@ quoted key failed" severity failure;
		assert integer'(hdo'(special_keys_document)**".'a.b'") = 7 report "dotted quoted key failed" severity failure;
		assert string'(hdo'(special_keys_document)**".dq") = '"' & "x,y:z[1]{2}'q'" & '"'
			report "double-quoted delimiters value failed" severity failure;
		assert string'(hdo'(special_keys_document)**".sq") = "'p,q:r" & '"' & "d" & '"' & "'"
			report "single-quoted delimiters value failed" severity failure;

		-- Out-of-range array defaults, nested hit/miss defaults, duplicate nested keys, and high slices.
		assert integer'(hdo'("{items:[1]}")**".items[4]=99") = 99 report "out-of-range array default failed" severity failure;
		assert string'(hdo'("{items:[1]}")**".items[4]") = "" report "out-of-range array string failed" severity failure;
		assert length("{items:[1]}.items[4]") = 0 report "out-of-range array length failed" severity failure;
		assert integer'(hdo'("{a:{b:1}}")**".a.b=42") = 1 report "step 2 hit with default failed" severity failure;
		assert integer'(hdo'("{a:{b:1}}")**".a.missing=42") = 42 report "step 2 missing with default failed" severity failure;
		assert integer'(hdo'("{x:{y:1},x:{y:2}}")**".x.y") = 1 report "duplicate nested key failed" severity failure;
		assert integer'(hdo'(high_slice)**".p[1].q") = 22 report "high-offset slice lookup failed" severity failure;
		assert length(high_slice) = 1 report "high-offset slice length failed" severity failure;

		-- Extended numeric, SLV, real, std_ulogic, length(), and escaped() edge cases.
		assert integer'(hdo'("{v:0X7f}")**".v") = 16#7f# report "uppercase 0X hex failed" severity failure;
		assert integer'(hdo'("{v:0B10_01}")**".v") = 9 report "uppercase 0B binary failed" severity failure;
		assert integer'(hdo'("{v:0x7fff_ffff}")**".v") = 2147483647 report "INT_MAX hex failed" severity failure;
		assert integer'(hdo'("{v:0b111_1111_1111_1111_1111_1111_1111_1111}")**".v") = 2147483647
			report "INT_MAX binary failed" severity failure;
		assert integer'(hdo'("{v:007}")**".v") = 7 report "leading-zero decimal failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0X_F_")) = "1111" report "SLV uppercase hex underscore trim failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0xA__B")) = "10101011" report "SLV double underscore hex failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0b_1__0_")) = "10" report "SLV binary underscore trim failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0x-XZ")) = "----XXXXZZZZ" report "SLV hex meta-value failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0bUXZWLH-")) = "UXZWLH-" report "SLV full meta-value failed" severity failure;
		assert abs(real'(hdo'("{s:1E3}")**".s") - 1000.0) < 1.0e-12 report "to_real 1E3 failed" severity failure;
		assert abs(real'(hdo'("{s:1.5E-2}")**".s") - 0.015) < 1.0e-15 report "to_real 1.5E-2 failed" severity failure;
		assert abs(real'(hdo'("{s:+3.5}")**".s") - 3.5) < 1.0e-15 report "to_real +3.5 failed" severity failure;
		assert abs(real'(hdo'("{s:5.}")**".s") - 5.0) < 1.0e-15 report "to_real 5. failed" severity failure;
		assert abs(real'(hdo'("{s:1e3}")**".s") - 1000.0) < 1.0e-12 report "to_real 1e3 failed" severity failure;
		assert abs(real'(hdo'("{s:1.5e-2}")**".s") - 0.015) < 1.0e-15 report "to_real 1.5e-2 failed" severity failure;
		assert std_ulogic'(hdo'("{b:" & '"' & "1" & '"' & "}")**".b") = '1' report "std_ulogic double-quoted 1 failed" severity failure;
		assert std_ulogic'(hdo'("{b:" & '"' & "0" & '"' & "}")**".b") = '0' report "std_ulogic double-quoted 0 failed" severity failure;
		assert length("{arr:[{a:1,},{b:2,},]}") = 1 report "nested trailing comma object length failed" severity failure;
		assert length(hdo'("{arr:[{a:1,},{b:2,},]}")**".arr") = 2 report "nested trailing comma array length failed" severity failure;
		assert length("   [  1 , 2 , 3  ]   ") = 3 report "padded array length failed" severity failure;
		assert length("{a:[1,2]}.a[1]") = 1 report "trailing nested index length failed" severity failure;
		assert length("1,2") = 1 report "unbracketed comma scalar length failed" severity failure;
		assert length("{a:1,b:2}.a=99") = 1 report "trailing hit default length failed" severity failure;
		assert escaped('"' & "a\" & '"' & "b" & '"') = "a" & '"' & "b" report "escaped double quote failed" severity failure;
		assert escaped("''") = "" report "escaped empty single quotes failed" severity failure;
		assert escaped('"' & '"') = "" report "escaped empty double quotes failed" severity failure;
		assert escaped("  'a b'  ") = "a b" report "escaped outer whitespace trim failed" severity failure;
		assert escaped("'a\\'") = "a\" report "escaped trailing backslash failed" severity failure;

		-- Optimization-path and edge-case regression checks.
		assert compact("") = "" report "compact empty failed" severity failure;
		assert compact("abc123") = "abc123" report "compact clean fast-path failed" severity failure;
		assert compact("  abc  def  ") = "abcdef" report "compact ws trim failed" severity failure;
		assert compact(compact_slice) = "abcd'e f'" report "compact non-unit slice failed" severity failure;
		assert compact("pre'x y'  z") = "pre'x y'z" report "compact prefix+quoted failed" severity failure;
		assert compact("pre\  z") = "pre\ z" report "compact prefix+backslash failed" severity failure;
		assert escaped("pre" & " " & "'a b' post") = "prea bpost" report "escaped prefix+quoted failed" severity failure;
		assert escaped(escaped_slice) = "prea bpost" report "escaped non-unit slice failed" severity failure;
		assert escaped("pre'x\'y'z") = "prex'yz" report "escaped prefix+escaped quote failed" severity failure;

		assert compare_string_test("abcdef", "abcdef") report "compare_string equal failed" severity failure;
		assert not compare_string_test("abcdef", "abcxef") report "compare_string mismatch failed" severity failure;
		assert compare_string_test("a b", "ab") report "compare_string ws equivalence failed" severity failure;
		assert compare_string_test("'ab'", "ab") report "compare_string quote equivalence failed" severity failure;
		assert not compare_string_test("'a b'", "ab") report "compare_string quoted ws preserved failed" severity failure;
		assert compare_string_test("\a", "a") report "compare_string slash equivalence failed" severity failure;
		assert compare_string_test(cmp_slice_a, cmp_slice_b) report "compare_string equal non-unit slice failed" severity failure;
		assert not compare_string_test(cmp_slice_a, cmp_slice_c) report "compare_string mismatch non-unit slice failed" severity failure;

		assert hdo_tostring(0) = " 0" report "hdo_tostring(0) failed" severity failure;
		assert hdo_tostring(1) = " 1" report "hdo_tostring(1) failed" severity failure;
		assert hdo_tostring(9) = " 9" report "hdo_tostring(9) failed" severity failure;
		assert hdo_tostring(10) = " 10" report "hdo_tostring(10) failed" severity failure;
		assert hdo_tostring(99) = " 99" report "hdo_tostring(99) failed" severity failure;
		assert hdo_tostring(100) = " 100" report "hdo_tostring(100) failed" severity failure;
		assert hdo_tostring(2147483647) = " 2147483647" report "hdo_tostring(INT_MAX) failed" severity failure;

		assert hdl4fpga.hdo.to_stdlogicvector(string'("0x0123456789abcdef")) =
			x"0123456789abcdef" report "SLV lowercase hex table failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0xABCDEF")) =
			x"ABCDEF" report "SLV uppercase hex table failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0x-ZXUWLH")) =
			"----ZZZZXXXXUUUUWWWWLLLLHHHH" report "SLV all hex meta failed" severity failure;
		assert hdl4fpga.hdo.to_stdlogicvector(string'("0b01-ZXUWLH")) =
			"01-ZXUWLH" report "SLV all bin meta failed" severity failure;
		assert is_empty_slv(hdl4fpga.hdo.to_stdlogicvector(string'("0b___")))
			report "SLV all-underscore binary failed" severity failure;
		assert is_empty_slv(hdl4fpga.hdo.to_stdlogicvector(string'("0x___")))
			report "SLV all-underscore hex failed" severity failure;

		assert string'(hdo'("[10,20,30]")**2) = "30" report "natural index array failed" severity failure;
		assert string'(hdo'("{10,20,30}")**1) = "20" report "natural index brace failed" severity failure;
		assert string'(hdo'("[10,20,30]")**5) = "" report "natural index out-of-range failed" severity failure;
		assert string'(hdo'("{a:[10,20,30]}.a")**2) = "30" report "natural index after embedded path failed" severity failure;
		assert string'(hdo'("foo:42")**0) = "42" report "natural index scalar keyed [0] failed" severity failure;
		assert std_ulogic'(hdo'("{b:1}")**".b") = '1' report "std_ulogic 1 failed" severity failure;
		assert std_ulogic'(hdo'("{b:0}")**".b") = '0' report "std_ulogic 0 failed" severity failure;
		assert std_ulogic'(hdo'("{b:-}")**".b") = '-' report "std_ulogic - failed" severity failure;
		assert std_ulogic'(hdo'("{b:'1'}")**".b") = '1' report "std_ulogic single-quoted 1 failed" severity failure;
		assert std_ulogic'(hdo'("{b:\0}")**".b") = '0' report "std_ulogic escaped 0 failed" severity failure;
		assert std_ulogic'(hdo'("{b: 1}")**".b") = '1' report "std_ulogic leading ws failed" severity failure;
		assert std_ulogic'(hdo'("{b:1}")**".missing=1") = '1' report "std_ulogic default failed" severity failure;
		assert std_ulogic'(hdo'("{b:1}")**".missing") = 'X' report "std_ulogic missing failed" severity failure;
		assert character'(hdo'("{c:A}")**".c") = 'A' report "character plain failed" severity failure;
		assert character'(hdo'("{c:\A}")**".c") = 'A' report "character escaped failed" severity failure;
		assert character'(hdo'("{c:A}")**".missing=Z") = 'Z' report "character default failed" severity failure;
		assert character'(hdo'("{c:A}")**".missing=\Q") = 'Q' report "character escaped default failed" severity failure;

		assert string'(hdo'("{a:1,b:2}.missing={x:1,y:2,z:3}")**".y") = "{x:1,y:2,z:3}"
			report "embedded miss root default object swallow failed" severity failure;
		assert integer'(hdo'("{a:{b:{c:7}}}.a.b.c")**".d=99") = 99
			report "embedded multi-hop scalar miss default failed" severity failure;
		assert string'(hdo'("{k:10,k:20}")**"[0].k=") = "10"
			report "indexed scalar self-tag [0] failed" severity failure;
		assert string'(hdo'("{k:10,k:20}")**"[1].k=") = "20"
			report "indexed scalar self-tag [1] failed" severity failure;
		assert string'(hdo'("{k:10,k:20}")**"[0].other=99") = "99"
			report "indexed scalar self-tag mismatch default failed" severity failure;
		assert integer'(hdo'("{a:b:c:[10,20,30]}")**".a[2]") = 30
			report "chained tag array lookup failed" severity failure;
		assert integer'(hdo'("{a:b:42}")**".a.b") = 42
			report "chained tag scalar lookup failed" severity failure;

		-- Repeated tight-loop stress test across lookup and conversion paths.
		for iter in 1 to 500 loop
			ivalue := stress_document**".a.b[0].c.d.e";
			assert ivalue = 42 report "stress loop nested lookup failed" severity failure;
			ivalue := arr128_document**".v[127]";
			assert ivalue = 127 report "stress loop arr128[127] failed" severity failure;
			ivalue := deep32_document**".a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.v";
			assert ivalue = 32 report "stress loop deep32 failed" severity failure;
			case iter mod 3 is
			when 0 =>
				assert string'(hdo'("[10,20,30]")**(iter mod 3)) = "10"
					report "stress loop natural index 0 failed" severity failure;
			when 1 =>
				assert string'(hdo'("[10,20,30]")**(iter mod 3)) = "20"
					report "stress loop natural index 1 failed" severity failure;
			when others =>
				assert string'(hdo'("[10,20,30]")**(iter mod 3)) = "30"
					report "stress loop natural index 2 failed" severity failure;
			end case;
			assert compact("  abc'd e'  ") = "abc'd e'"
				report "stress loop compact failed" severity failure;
			assert escaped("pre 'a b' post") = "prea bpost"
				report "stress loop escaped failed" severity failure;
			assert compare_string_test(cmp_slice_a, cmp_slice_b)
				report "stress loop compare_string_test failed" severity failure;
			assert hdl4fpga.hdo.to_stdlogicvector(string'("0x5a_c3")) = x"5ac3"
				report "stress loop to_stdlogicvector failed" severity failure;
			assert str_len(hdo_tostring(iter)) >= 2
				report "stress loop hdo_tostring failed" severity failure;
		end loop;

		-- Long object: 200 keys, first, middle, last and missing.
		assert length(keys200) = 200 report "200-key length failed" severity failure;
		assert integer'(hdo'(keys200)**".k0.v") = 0 report "200-key first failed" severity failure;
		assert integer'(hdo'(keys200)**".k100.v") = 100 report "200-key middle failed" severity failure;
		assert integer'(hdo'(keys200)**".k199.v") = 199 report "200-key last failed" severity failure;
		assert integer'(hdo'(keys200)**".k200=7") = 7 report "200-key missing failed" severity failure;
		assert abs(real'(hdo'(keys200)**".k199.r") - 199.5) < 1.0e-12 report "200-key real failed" severity failure;

		-- Decimal numbers must not be read as a value followed by a path.
		assert string'(hdo'("3.14")**"") = "3.14" report "root decimal failed" severity failure;
		assert abs(real'(hdo'("[3.14,2]")**"[0]") - 3.14) < 1.0e-12 report "decimal element failed" severity failure;
		assert abs(real'(hdo'("{v:[1.5,2.5]}")**".v[1]") - 2.5) < 1.0e-12 report "nested decimal failed" severity failure;
		assert abs(real'(hdo'("[2.5e+3]")**"[0]") - 2500.0) < 1.0e-9 report "positive exponent element failed" severity failure;
		assert abs(real'(hdo'("[2.5e-3]")**"[0]") - 0.0025) < 1.0e-15 report "negative exponent element failed" severity failure;
		assert abs(real'(hdo'("{}")**".x=1.25") - 1.25) < 1.0e-12 report "decimal default failed" severity failure;
		assert integer'(hdo'("{a:[[1,2],[3,4]]}")**".a.1.0") = 3 report "dotted index path failed" severity failure;

		-- A string closes only with the quote that opened it.
		assert compare_string_test("'aaaaa'", '"' & "aaaaa" & '"') report "quote styles differ" severity failure;
		assert integer'(hdo'("{a:" & '"' & "x',y" & '"' & ",b:2}")**".b") = 2 report "single quote inside double failed" severity failure;
		assert integer'(hdo'("{a:'x" & '"' & ",y',b:2}")**".b") = 2 report "double quote inside single failed" severity failure;

		-- Procedure forms of resolve() and escaped().
		resolve(proc_doc, vpos, vlen, tpos, tlen);
		assert vpos = 13 and vlen = 5 and tpos = 11 and tlen = 1 report "resolve procedure failed" severity failure;
		escaped(ebuf, elen, "a 'b c'");
		assert ebuf(1 to elen) = "ab c" report "escaped procedure failed" severity failure;

		-- Empty list followed by a further step is a miss, not an abort.
		assert integer'(hdo'("{a:[]}")**".a[0].x=5") = 5 report "empty list step failed" severity failure;

		-- The other quote character is ordinary text inside a string.
		assert escaped('"' & "it's" & '"') = "it's" report "escaped apostrophe failed" severity failure;
		assert compact('"' & "a ' b" & '"' & " c") = '"' & "a ' b" & '"' & "c" report "compact mixed quotes failed" severity failure;
		assert not compare_string_test('"' & "it's" & '"', "its") report "compare apostrophe failed" severity failure;

		assert character'(hdo'("{c:'xy'}")**".c") = 'x' report "quoted character failed" severity failure;
		assert abs(real'(hdo'("[+4.5]")**"[0]") - 4.5) < 1.0e-12 report "leading plus element failed" severity failure;

		report "tb_hdo: all checks passed" severity note;
		wait;
	end process;
end tb_hdo;
