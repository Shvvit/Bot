// ASTRA-OS DVI transmitter for Gowin GW2AR-18.
// Four 10:1 DDR serializers feed the Tang Nano 20K differential HDMI connector.
module astra_dvi_tx (
    input wire pixel_clock,
    input wire serial_clock,
    input wire reset,
    input wire [7:0] red,
    input wire [7:0] green,
    input wire [7:0] blue,
    input wire data_enable,
    input wire hsync,
    input wire vsync,
    output wire tmds_clock_p,
    output wire tmds_clock_n,
    output wire [2:0] tmds_data_p,
    output wire [2:0] tmds_data_n
);
    wire [9:0] symbols [0:3];
    wire [3:0] serial_data;

    astra_tmds_encoder enc_blue (
        .clk(pixel_clock), .reset(reset), .data(blue),
        .control({vsync, hsync}), .data_enable(data_enable),
        .tmds(symbols[0])
    );
    astra_tmds_encoder enc_green (
        .clk(pixel_clock), .reset(reset), .data(green),
        .control(2'b00), .data_enable(data_enable),
        .tmds(symbols[1])
    );
    astra_tmds_encoder enc_red (
        .clk(pixel_clock), .reset(reset), .data(red),
        .control(2'b00), .data_enable(data_enable),
        .tmds(symbols[2])
    );

    // TMDS clock lane: five high bits followed by five low bits.
    assign symbols[3] = 10'b0000011111;

    genvar lane;
    generate
        for (lane = 0; lane < 4; lane = lane + 1) begin : g_serializer
            OSER10 serializer (
                .D0(symbols[lane][0]), .D1(symbols[lane][1]),
                .D2(symbols[lane][2]), .D3(symbols[lane][3]),
                .D4(symbols[lane][4]), .D5(symbols[lane][5]),
                .D6(symbols[lane][6]), .D7(symbols[lane][7]),
                .D8(symbols[lane][8]), .D9(symbols[lane][9]),
                .PCLK(pixel_clock), .FCLK(serial_clock),
                .RESET(reset), .Q(serial_data[lane])
            );
        end
    endgenerate

    TLVDS_OBUF output_clock (
        .I(serial_data[3]), .O(tmds_clock_p), .OB(tmds_clock_n)
    );
    generate
        for (lane = 0; lane < 3; lane = lane + 1) begin : g_output
            TLVDS_OBUF output_data (
                .I(serial_data[lane]),
                .O(tmds_data_p[lane]),
                .OB(tmds_data_n[lane])
            );
        end
    endgenerate
endmodule
