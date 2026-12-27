// MyCore: the machine itself, with nothing of the MiSTer in it. This is the module the simulator runs
// (TOP in core.mk). License: GPL-3.0 or later.
//
// The skeleton is a small demonstration that uses every path a new core needs first: the keyboard, file
// loading, picture, sound and the debug strip. Replace the body with the real machine and keep the ports.
//   - any key: its code and the number of keys pressed appear on the debug strip, a tone sounds while it is held
//   - arrow keys: move the white square
//   - a loaded file (boot.rom or "Load file"): the sum of its bytes appears on the debug strip
// One clock only; slower parts use clock enables (never a divided clock).
module mycore
(
	input             clk,            // 40 MHz
	input             reset,
	input      [10:0] ps2_key,        // from hps_io: [10] changes on every event, [9] pressed, [8] extended, [7:0] code
	input             ioctl_download, // a file is coming: index 0 = boot.rom, 1.. = the F1.. lines of the menu
	input             ioctl_wr,
	input       [7:0] ioctl_index,
	input      [24:0] ioctl_addr,
	input       [7:0] ioctl_dout,
	input             strip_on,       // show the debug strip
	output            ce_pix,
	output      [7:0] r, g, b,
	output            hblank, vblank, hsync, vsync,
	output     [15:0] audio           // signed
);

// keyboard
reg       key_event;
reg       pressed;
reg [7:0] last_code, key_count;
reg [9:0] box_x;
reg [8:0] box_y;
always @(posedge clk) begin
	key_event <= ps2_key[10];
	if (key_event != ps2_key[10]) begin
		pressed <= ps2_key[9];
		if (ps2_key[9]) begin
			last_code <= ps2_key[7:0];
			key_count <= key_count + 1'd1;
			if (ps2_key[8]) case (ps2_key[7:0])
				8'h75: box_y <= box_y - 9'd8;     // up
				8'h72: box_y <= box_y + 9'd8;     // down
				8'h6B: box_x <= box_x - 10'd8;    // left
				8'h74: box_x <= box_x + 10'd8;    // right
				default: ;
			endcase
		end
	end
	if (reset) begin
		pressed   <= 0;
		last_code <= 0;
		key_count <= 0;
		box_x     <= 10'd312;
		box_y     <= 9'd172;
	end
end

// file loading: the sum of the bytes of the last file. Reset does not clear it (boot.rom arrives during reset).
reg [15:0] file_sum = 0;
reg  [2:0] file_index = 0;
reg        download_q = 0;
always @(posedge clk) begin
	download_q <= ioctl_download;
	if (ioctl_download && !download_q) begin file_sum <= 0; file_index <= ioctl_index[2:0]; end
	if (ioctl_download && ioctl_wr) file_sum <= file_sum + ioctl_dout;
end

// sound: 1 kHz while a key is held
reg [14:0] tone_cnt = 0;
reg        tone = 0;
always @(posedge clk) begin
	tone_cnt <= tone_cnt + 1'd1;
	if (tone_cnt == 19999) begin tone_cnt <= 0; tone <= ~tone; end
end
assign audio = !pressed ? 16'd0 : tone ? 16'h2000 : 16'hE000;

// the debug strip, read back by tools/strip.py from a picture of the simulator or a screenshot of the MiSTer
wire [39:0] debug = {last_code, key_count, file_sum, pressed, file_index, 4'hA};

video video
(
	.clk(clk), .ce_pix(ce_pix),
	.box_x(box_x), .box_y(box_y),
	.debug(debug), .debug_on(strip_on),
	.r(r), .g(g), .b(b), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync)
);
endmodule
