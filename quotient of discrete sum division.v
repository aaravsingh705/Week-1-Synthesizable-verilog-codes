`timescale 1ns / 1ps

module divider #(
    parameter W_NUM     = 32,
    parameter W_DEN     = 32,
    parameter W_QUO     = 48,
    parameter FRAC_BITS = 16
)(
    input  wire                     clk,
    input  wire                     rstn,
    input  wire                     start,

    input  wire signed [W_NUM-1:0]  num_in,
    input  wire signed [W_DEN-1:0]  den_in,

    output reg signed [W_QUO-1:0]   quotient,
    output reg                      ready,
    output reg                      busy,
    output reg                      div0
);

localparam ITER = W_NUM + FRAC_BITS;
localparam CW   = $clog2(ITER+1);

reg [CW-1:0] count;
reg [W_QUO-1:0] q;
reg [W_DEN:0]   r;
reg [W_DEN-1:0] d;
reg sign_out;

// absolute values
wire [W_QUO-1:0] abs_num =
    num_in[W_NUM-1] ? (~({{(W_QUO-W_NUM){1'b0}}, num_in}) + 1'b1)
                    : {{(W_QUO-W_NUM){1'b0}}, num_in};

wire [W_DEN-1:0] abs_den =
    den_in[W_DEN-1] ? (~den_in + 1'b1) : den_in;

// next-step wires
wire [W_DEN:0] r_shift = {r[W_DEN-1:0], q[W_QUO-1]};
wire [W_DEN:0] r_sub   = r_shift - {1'b0, d};

always @(posedge clk) begin
    if (!rstn) begin
        quotient <= 0;
        ready    <= 0;
        busy     <= 0;
        div0     <= 0;
        q <= 0; r <= 0; d <= 0; count <= 0;
    end
    else begin
        ready <= 0;

        // start
        if (start && !busy) begin
            if (den_in == 0) begin
                quotient <= 0;
                div0 <= 1'b1;
                ready <= 1'b1;
            end
            else begin
                div0 <= 1'b0;
                busy <= 1'b1;
                sign_out <= num_in[W_NUM-1] ^ den_in[W_DEN-1];
                q <= abs_num << FRAC_BITS;
                r <= 0;
                d <= abs_den;
                count <= ITER;
            end
        end

        // division loop
        else if (busy) begin
            if (!r_sub[W_DEN]) begin
                // subtraction successful
                r <= r_sub;
                q <= {q[W_QUO-2:0], 1'b1};
            end else begin
                // restore
                r <= r_shift;
                q <= {q[W_QUO-2:0], 1'b0};
            end

            count <= count - 1;

            if (count == 1) begin
                busy <= 0;
                ready <= 1;
                quotient <= sign_out ? (~q + 1'b1) : q;
            end
        end
    end
end

endmodule