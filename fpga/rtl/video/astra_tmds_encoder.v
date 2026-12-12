// ASTRA-OS DVI 1.0 TMDS encoder.
// Encodes one 8-bit channel per pixel clock; q[0] is transmitted first.
module astra_tmds_encoder (
    input wire clk,
    input wire reset,
    input wire [7:0] data,
    input wire [1:0] control,
    input wire data_enable,
    output reg [9:0] tmds
);
    function [3:0] count_ones;
        input [7:0] value;
        integer bit_index;
        begin
            count_ones = 4'd0;
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1)
                count_ones = count_ones + value[bit_index];
        end
    endfunction

    wire [3:0] input_ones = count_ones(data);
    wire use_xnor = (input_ones > 4'd4) ||
                    ((input_ones == 4'd4) && !data[0]);

    reg [8:0] transition_minimized;
    integer index;
    always @* begin
        transition_minimized[0] = data[0];
        for (index = 1; index < 8; index = index + 1) begin
            if (use_xnor)
                transition_minimized[index] =
                    ~(transition_minimized[index-1] ^ data[index]);
            else
                transition_minimized[index] =
                    transition_minimized[index-1] ^ data[index];
        end
        transition_minimized[8] = ~use_xnor;
    end

    wire signed [5:0] disparity =
        $signed({1'b0, count_ones(transition_minimized[7:0]), 1'b0}) - 6'sd8;
    reg signed [5:0] running_disparity;

    always @(posedge clk) begin
        if (reset) begin
            running_disparity <= 6'sd0;
            tmds <= 10'd0;
        end else if (!data_enable) begin
            running_disparity <= 6'sd0;
            case (control)
                2'b00: tmds <= 10'b1101010100;
                2'b01: tmds <= 10'b0010101011;
                2'b10: tmds <= 10'b0101010100;
                default: tmds <= 10'b1010101011;
            endcase
        end else if ((running_disparity == 0) || (disparity == 0)) begin
            tmds <= {~transition_minimized[8],
                     transition_minimized[8],
                     transition_minimized[8] ?
                         transition_minimized[7:0] :
                         ~transition_minimized[7:0]};
            if (transition_minimized[8])
                running_disparity <= running_disparity + disparity;
            else
                running_disparity <= running_disparity - disparity;
        end else if (((running_disparity > 0) && (disparity > 0)) ||
                     ((running_disparity < 0) && (disparity < 0))) begin
            tmds <= {1'b1, transition_minimized[8],
                     ~transition_minimized[7:0]};
            running_disparity <= running_disparity - disparity +
                (transition_minimized[8] ? 6'sd2 : 6'sd0);
        end else begin
            tmds <= {1'b0, transition_minimized[8],
                     transition_minimized[7:0]};
            running_disparity <= running_disparity + disparity -
                (transition_minimized[8] ? 6'sd0 : 6'sd2);
        end
    end
endmodule
