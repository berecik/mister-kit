// Simple model of a 16-bit SDRAM chip for the simulator: CAS latency 2, burst length 1, bank 0, 4 MB used.
// It checks the order and distance of the commands and reports errors. Not for synthesis.
// As on the MiSTer SDRAM boards, the byte masks are taken from A12 (high byte) and A11 (low byte), not from the DQM pins.
module sdram_model
(
	input         SDRAM_CLK, SDRAM_CKE, SDRAM_nCS, SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE, SDRAM_DQML, SDRAM_DQMH,
	input  [12:0] SDRAM_A,
	input   [1:0] SDRAM_BA,
	inout  [15:0] SDRAM_DQ,
	output reg [31:0] errors = 0,
	output reg [31:0] refreshes = 0    // number of AUTO REFRESH commands, for the test bench
);
reg [15:0] mem[0:2097151];
reg [12:0] row;
reg        row_open = 0, mode_set = 0;
integer    edge_no = 0, free_at = 0;     // free_at: first clock edge at which a new ACTIVE or REFRESH is allowed
reg [15:0] out1;                         // read data
reg        oe1 = 0, valid = 0, late = 0;
reg  [1:0] dqm1;
reg [15:0] dq_drive;
assign SDRAM_DQ = (valid && late) ? dq_drive : 16'hZZZZ;
wire [2:0] cmd = {SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE};
wire [20:0] wa = {row, SDRAM_A[7:0]};
wire        dqmh = SDRAM_A[12], dqml = SDRAM_A[11];

// Read data timing, as a real chip seen from the FPGA pins: the data is not there at once (access time and wire
// delays), so it appears half a clock after the first edge following READ, and it goes away right after the second edge.
always @(negedge SDRAM_CLK) begin
	late     <= valid;
	dq_drive <= {dqm1[1] ? 8'hZZ : out1[15:8], dqm1[0] ? 8'hZZ : out1[7:0]};
end

always @(posedge SDRAM_CLK) begin
	edge_no <= edge_no + 1;
	valid   <= oe1;
	oe1  <= 0;
	dqm1 <= {dqmh, dqml};
	if (!SDRAM_nCS && SDRAM_CKE) case (cmd)
		3'b011: begin  // ACTIVE
			if (row_open || edge_no < free_at || !mode_set) begin errors <= errors + 1; $display("SDRAM model: ACTIVE too early (edge %0d, free at %0d)", edge_no, free_at); end
			row      <= SDRAM_A;
			row_open <= 1;
			if (SDRAM_BA != 0) begin errors <= errors + 1; $display("SDRAM model: bank is not 0"); end
		end
		3'b101: begin  // READ
			if (!row_open || !SDRAM_A[10]) begin errors <= errors + 1; $display("SDRAM model: bad READ"); end
			out1     <= mem[wa];
			oe1      <= 1;
			row_open <= 0;
			free_at  <= edge_no + 3;
		end
		3'b100: begin  // WRITE
			if (!row_open || !SDRAM_A[10]) begin errors <= errors + 1; $display("SDRAM model: bad WRITE"); end
			if (!dqml) mem[wa][7:0]  <= SDRAM_DQ[7:0];
			if (!dqmh) mem[wa][15:8] <= SDRAM_DQ[15:8];
			row_open <= 0;
			free_at  <= edge_no + 4;
		end
		3'b010: begin row_open <= 0; free_at <= edge_no + 2; end  // PRECHARGE
		3'b001: begin  // AUTO REFRESH
			if (row_open || edge_no < free_at) begin errors <= errors + 1; $display("SDRAM model: REFRESH too early"); end
			free_at <= edge_no + 3;
			refreshes <= refreshes + 1;
		end
		3'b000: begin  // MODE REGISTER
			if (SDRAM_A[6:4] != 2 || SDRAM_A[2:0] != 0) begin errors <= errors + 1; $display("SDRAM model: unexpected mode %x", SDRAM_A); end
			mode_set <= 1;
			free_at  <= edge_no + 2;
		end
		default: ;
	endcase
end
endmodule

// stand-in for the Altera output cell: on the falling edge of the clock the output goes high (datain_l = 1)
module altddio_out #(parameter extend_oe_disable = "", intended_device_family = "", invert_output = "", lpm_hint = "", lpm_type = "", oe_reg = "", power_up_high = "", width = 1)
(
	input datain_h, datain_l, outclock, aclr, aset, oe, outclocken, sclr, sset,
	output dataout
);
assign dataout = outclock ? datain_h : datain_l;
endmodule

