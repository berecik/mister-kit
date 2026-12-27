// MyCore for MiSTer FPGA. License: GPL-3.0 or later.
// This file joins the machine (rtl/mycore.sv) with the MiSTer framework (sys/). Keep the machine itself free of
// anything from sys/: the simulator runs rtl/mycore.sv alone.
module emu
(
	`include "sys/emu_ports.vh"
);
assign ADC_BUS  = 'Z;
assign USER_OUT = '1;
assign {UART_RTS, UART_TXD, UART_DTR} = 0;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;
assign {SDRAM_DQ, SDRAM_A, SDRAM_BA, SDRAM_CLK, SDRAM_CKE, SDRAM_DQML, SDRAM_DQMH, SDRAM_nWE, SDRAM_nCAS, SDRAM_nRAS, SDRAM_nCS} = 'Z;
assign {DDRAM_CLK, DDRAM_BURSTCNT, DDRAM_ADDR, DDRAM_DIN, DDRAM_BE, DDRAM_RD, DDRAM_WE} = '0;
assign {VGA_F1, VGA_SCALER, VGA_DISABLE, HDMI_FREEZE, HDMI_BLACKOUT, HDMI_BOB_DEINT} = '0;
assign VGA_SL = 0;
assign {LED_DISK, LED_POWER, BUTTONS} = '0;
assign LED_USER = ioctl_download;

// The menu. The first word is the core name: the MiSTer uses it for games/MyCore, config/MyCore.CFG and
// /tmp/CORENAME. F0 is boot.rom (loaded by itself at the start), F1.. are files chosen by the user.
`include "build_id.v"
localparam CONF_STR = {
	"MyCore;;",
	"-;",
	"F1,BIN,Load file;",
	"-;",
	"O[1],Debug strip,On,Off;",
	"-;",
	"R[0],Reset;",
	"V,v",`BUILD_DATE
};

wire         clk_sys, pll_locked, ioctl_download, ioctl_wr;
wire   [1:0] buttons;
wire [127:0] status;
wire  [10:0] ps2_key;
wire  [15:0] ioctl_index;
wire  [26:0] ioctl_addr;
wire   [7:0] ioctl_dout;

hps_io #(.CONF_STR(CONF_STR)) hps_io
(
	.clk_sys(clk_sys), .HPS_BUS(HPS_BUS), .EXT_BUS(), .gamma_bus(),
	.buttons(buttons), .status(status), .status_menumask(16'd0),
	.ioctl_download(ioctl_download), .ioctl_wr(ioctl_wr), .ioctl_index(ioctl_index), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wait(1'b0),
	.ps2_key(ps2_key)
);

// 40 MHz. Another rate: change output_clock_frequency0 in rtl/pll/pll_0002.v and CLK_HZ in core.mk.
pll pll(.refclk(CLK_50M), .rst(1'b0), .outclk_0(clk_sys), .locked(pll_locked));

wire rom_load = ioctl_download && !ioctl_index[5:0];
wire reset = RESET | status[0] | buttons[1] | rom_load | ~pll_locked;

wire  [7:0] r, g, b;
wire [15:0] audio;
wire        hblank, vblank, hsync, vsync, ce_pix;
mycore mycore
(
	.clk(clk_sys), .reset(reset),
	.ps2_key(ps2_key),
	.ioctl_download(ioctl_download), .ioctl_wr(ioctl_wr), .ioctl_index(ioctl_index[7:0]), .ioctl_addr(ioctl_addr[24:0]), .ioctl_dout(ioctl_dout),
	.strip_on(~status[1]),
	.ce_pix(ce_pix), .r(r), .g(g), .b(b), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync),
	.audio(audio)
);

assign AUDIO_S   = 1;       // signed samples
assign AUDIO_MIX = 0;
assign AUDIO_L   = audio;
assign AUDIO_R   = audio;

// 640x360 picture, 16:9 (x3 = 1920x1080)
assign CLK_VIDEO = clk_sys;
assign CE_PIXEL  = ce_pix;
assign VIDEO_ARX = 13'd16;
assign VIDEO_ARY = 13'd9;
assign {VGA_R, VGA_G, VGA_B} = {r, g, b};
assign VGA_HS = hsync;
assign VGA_VS = vsync;
assign VGA_DE = ~(hblank | vblank);
endmodule
