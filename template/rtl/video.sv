// Video output of the skeleton: 640x360 (x3 = 1920x1080), colour bars, a square and the debug strip.
// 848 x 393 pixels at 20 MHz: 23.58 kHz, 60.0 Hz. License: GPL-3.0 or later.
module video
(
	input             clk,          // 40 MHz
	output reg        ce_pix = 0,
	input       [9:0] box_x,
	input       [8:0] box_y,
	input      [39:0] debug,        // debug strip at the top: 40 squares, bit 39 on the left; green = 1, red = 0
	input             debug_on,
	output reg  [7:0] r, g, b,
	output reg        hblank, vblank, hsync, vsync
);
reg [9:0] h = 0;
reg [8:0] v = 0;
always @(posedge clk) ce_pix <= ~ce_pix;

wire [2:0] bar    = ~h[9:7];     // 5 bars of 128 pixels: white, yellow, magenta, red, cyan
wire       in_box = h >= box_x && h < box_x + 10'd16 && v >= box_y && v < box_y + 9'd16;

always @(posedge clk) if (ce_pix) begin
	h <= h + 1'd1;
	if (h == 847) begin
		h <= 0;
		v <= v == 392 ? 9'd0 : v + 1'd1;
	end
	hblank <= h >= 640;
	vblank <= v >= 360;
	hsync  <= h >= 688 && h < 752;
	vsync  <= v >= 370 && v < 374;
	{r, g, b} <= {{8{bar[2]}}, {8{bar[1]}}, {8{bar[0]}}} & 24'hC0C0C0;
	if (in_box) {r, g, b} <= 24'hFFFFFF;
	if (v < 28) {r, g, b} <= 24'h202428;
	if (debug_on && h < 640 && v >= 8 && v < 20 && h[3:0] < 12) {r, g, b} <= debug[6'd39 - h[9:4]] ? 24'h40FF40 : 24'hC02020;
end
endmodule
