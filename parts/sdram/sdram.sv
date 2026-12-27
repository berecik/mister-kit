// SDRAM for the Z88 core: single byte reads and writes in a fixed pattern of 6 clocks. License: GPL-3.0 or later.
//
// A request (req, in clock s) is answered as follows: ACTIVE in s+1, READ or WRITE with auto precharge in s+2,
// read data taken in the middle of s+4 and shown on q from s+5. A new request may come in s+6.
// "refresh" in place of "req" starts one AUTO REFRESH. clk is 39.3216 MHz; SDRAM_CLK is its inverse, so the chip
// sees every command in the middle of the clock (CAS latency 2). The chip holds the read data from about 6 ns after
// its clock edge in s+3 until about 3 ns after its edge in s+4; with the delays of the board this window lies around
// the falling edge of clk in s+4, so the data is taken there.
// The byte masks go out on A12 and A11 too, because the MiSTer SDRAM boards take DQMH and DQML from there.
module sdram
(
	input             clk, init,
	output reg        ready,
	input             req, we, refresh,
	input      [21:0] addr,
	input       [7:0] d,
	output reg  [7:0] q,

	inout      [15:0] SDRAM_DQ,
	output reg [12:0] SDRAM_A,
	output reg  [1:0] SDRAM_BA,
	output            SDRAM_CLK, SDRAM_CKE, SDRAM_nCS,
	output reg        SDRAM_DQML, SDRAM_DQMH, SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE
);
localparam [2:0] NOP = 3'b111, ACTIVE = 3'b011, READ = 3'b101, WRITE = 3'b100, PRECHARGE = 3'b010, REFRESH = 3'b001, MODE = 3'b000;
localparam [12:0] MODE_REG = 13'b000_1_00_010_0_000;    // single write, CAS latency 2, burst length 1

assign SDRAM_CKE = 1;
assign SDRAM_nCS = 0;

reg  [2:0] cmd = NOP;
always @* {SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} = cmd;

reg [15:0] dq_out;
reg        dq_oe;
assign SDRAM_DQ = dq_oe ? dq_out : 16'hZZZZ;
reg [15:0] dq_in;
always @(negedge clk) dq_in <= SDRAM_DQ;

reg [13:0] init_cnt = 0;     // 16383 clocks = 416 us
reg  [3:0] step = 0;
reg        writing, low_byte;
reg  [7:0] col, data;

always @(posedge clk) begin
	cmd        <= NOP;
	dq_oe      <= 0;
	SDRAM_DQML <= 1;
	SDRAM_DQMH <= 1;
	if (step != 0) step <= step + 1'd1;

	if (!ready) begin
		init_cnt <= init_cnt + 1'd1;
		case (init_cnt)
			14'd8000:  begin cmd <= PRECHARGE; SDRAM_A <= 13'h400; end
			14'd8010, 14'd8020, 14'd8030, 14'd8040, 14'd8050, 14'd8060, 14'd8070, 14'd8080: cmd <= REFRESH;
			14'd8090:  begin cmd <= MODE; SDRAM_A <= MODE_REG; SDRAM_BA <= 0; end
			14'd8100:  ready <= 1;
			default: ;
		endcase
	end
	else begin
		if (req) begin                        // clock s
			cmd      <= ACTIVE;
			SDRAM_BA <= 0;
			SDRAM_A  <= addr[21:9];
			col      <= addr[8:1];
			low_byte <= ~addr[0];
			writing  <= we;
			data     <= d;
			step     <= 1;
		end
		else if (refresh) cmd <= REFRESH;
		if (step == 1) begin                  // clock s+1
			cmd        <= writing ? WRITE : READ;
			// A10: auto precharge. On the MiSTer SDRAM boards DQMH and DQML are wired to A12 and A11.
			SDRAM_A    <= {writing & low_byte, writing & ~low_byte, 3'b100, col};
			dq_out     <= {data, data};
			dq_oe      <= writing;
			SDRAM_DQML <= writing & ~low_byte;
			SDRAM_DQMH <= writing & low_byte;
		end
		if (step == 2) begin                  // DQM for the read data, two clocks ahead
			SDRAM_DQML <= 0;
			SDRAM_DQMH <= 0;
		end
		if (step == 4) begin                  // clock s+4: dq_in holds the data
			if (!writing) q <= low_byte ? dq_in[7:0] : dq_in[15:8];
			step <= 0;
		end
	end
	if (init) begin
		ready    <= 0;
		init_cnt <= 0;
		step     <= 0;
	end
end

altddio_out #(.extend_oe_disable("OFF"), .intended_device_family("Cyclone V"), .invert_output("OFF"), .lpm_hint("UNUSED"),
              .lpm_type("altddio_out"), .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(1)) sdram_clk
(
	.datain_h(1'b0), .datain_l(1'b1), .outclock(clk), .dataout(SDRAM_CLK),
	.aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0)
);
endmodule
