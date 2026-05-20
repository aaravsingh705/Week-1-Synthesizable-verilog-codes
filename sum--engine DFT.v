`timescale 1ns / 1ps
// =============================================================================
// sum_engine.v
// Improved DFT Phasor Estimator
//
// PURPOSE:
//   Computes:
//      Si = sum of original samples
//      Sy = sum of downsampled samples
//
// PAPER USE:
//      E = (Si / Sy) - 1
//
// NOTES:
//   - Accumulates exactly N enabled samples
//   - done stays HIGH after completion
//   - clear or reset starts new window
// =============================================================================

module sum_engine #(
    parameter N         = 16,
    parameter IN_WIDTH  = 16,
    parameter OUT_WIDTH = 32
)(
    input  wire                         clk,
    input  wire                         rstn,
    input  wire                         clear,
    input  wire                         en,

    input  wire signed [IN_WIDTH-1:0]   sample_in,
    input  wire signed [IN_WIDTH-1:0]   y_in,

    output reg  signed [OUT_WIDTH-1:0]  Si,
    output reg  signed [OUT_WIDTH-1:0]  Sy,
    output reg                          done
);

localparam CNT_W = $clog2(N+1);

reg [CNT_W-1:0] count;

reg signed [OUT_WIDTH-1:0] si_acc;
reg signed [OUT_WIDTH-1:0] sy_acc;

// sign-extended inputs
wire signed [OUT_WIDTH-1:0] sx;
wire signed [OUT_WIDTH-1:0] yx;

assign sx = {{(OUT_WIDTH-IN_WIDTH){sample_in[IN_WIDTH-1]}}, sample_in};
assign yx = {{(OUT_WIDTH-IN_WIDTH){y_in[IN_WIDTH-1]}}, y_in};

always @(posedge clk) begin
    if (!rstn || clear) begin
        count <= 0;
        si_acc <= 0;
        sy_acc <= 0;
        Si <= 0;
        Sy <= 0;
        done <= 1'b0;
    end
    else begin
        if (en && !done) begin
            si_acc <= si_acc + sx;
            sy_acc <= sy_acc + yx;
            count <= count + 1'b1;

            // final sample included here
            if (count == N-1) begin
                Si   <= si_acc + sx;
                Sy   <= sy_acc + yx;
                done <= 1'b1;
            end
        end
    end
end

endmodule
