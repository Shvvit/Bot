// ASTRA-OS HDMI/DVI video bring-up for Sipeed Tang Nano 20K.
// 640x480 @ 60 Hz: 27 MHz -> 126 MHz serial -> 25.2 MHz pixel clock.
// The initial screen is a colour-bar diagnostic; the later text desktop will
// replace only the RGB generator, leaving the verified TMDS/PHY path unchanged.
module astra_hdmi_video (
    input wire clk_27m,
    output wire tmds_clock_p,
    output wire tmds_clock_n,
    output wire [2:0] tmds_data_p,
    output wire [2:0] tmds_data_n
);
    wire serial_clock;
    wire pixel_clock;
    wire pll_locked;

    rPLL #(
        .FCLKIN("27"),
        .IDIV_SEL(2),       // 27 / 3 MHz reference
        .FBDIV_SEL(13),     // x14 -> 126 MHz
        .ODIV_SEL(4),       // VCO = 504 MHz
        .DEVICE("GW2AR-18C")
    ) u_hdmi_pll (
        .CLKIN(clk_27m),
        .CLKOUT(serial_clock),
        .LOCK(pll_locked),
        .CLKOUTP(), .CLKOUTD(), .CLKOUTD3(),
        .RESET(1'b0), .RESET_P(1'b0), .CLKFB(1'b0),
        .FBDSEL(6'b0), .IDSEL(6'b0), .ODSEL(6'b0),
        .PSDA(4'b0), .DUTYDA(4'b0), .FDLY(4'b0)
    );

    CLKDIV #(.DIV_MODE("5")) u_hdmi_pixel_divider (
        .HCLKIN(serial_clock),
        .RESETN(pll_locked),
        .CALIB(1'b0),
        .CLKOUT(pixel_clock)
    );

    reg [3:0] reset_pipe = 4'b0000;
    always @(posedge pixel_clock or negedge pll_locked) begin
        if (!pll_locked)
            reset_pipe <= 4'b0000;
        else
            reset_pipe <= {reset_pipe[2:0], 1'b1};
    end
    wire video_reset = !reset_pipe[3];

    // 640x480 timing, negative sync polarity, standard 800x525 totals.
    reg [9:0] x = 10'd0;
    reg [9:0] y = 10'd0;
    always @(posedge pixel_clock) begin
        if (video_reset) begin
            x <= 10'd0;
            y <= 10'd0;
        end else if (x == 10'd799) begin
            x <= 10'd0;
            if (y == 10'd524)
                y <= 10'd0;
            else
                y <= y + 1'b1;
        end else begin
            x <= x + 1'b1;
        end
    end

    wire active_video = (x < 10'd640) && (y < 10'd480);
    wire hsync = !((x >= 10'd656) && (x < 10'd752));
    wire vsync = !((y >= 10'd490) && (y < 10'd492));

    // Eight standard colour bars, ordered white through black.
    reg [7:0] red;
    reg [7:0] green;
    reg [7:0] blue;
    always @* begin
        red = 8'h00;
        green = 8'h00;
        blue = 8'h00;
        if (x < 10'd80) begin
            red = 8'hff; green = 8'hff; blue = 8'hff;
        end else if (x < 10'd160) begin
            red = 8'hff; green = 8'hff;
        end else if (x < 10'd240) begin
            green = 8'hff; blue = 8'hff;
        end else if (x < 10'd320) begin
            green = 8'hff;
        end else if (x < 10'd400) begin
            red = 8'hff; blue = 8'hff;
        end else if (x < 10'd480) begin
            red = 8'hff;
        end else if (x < 10'd560) begin
            blue = 8'hff;
        end
    end

    astra_dvi_tx u_dvi_tx (
        .pixel_clock(pixel_clock),
        .serial_clock(serial_clock),
        .reset(video_reset),
        .red(red), .green(green), .blue(blue),
        .data_enable(active_video),
        .hsync(hsync), .vsync(vsync),
        .tmds_clock_p(tmds_clock_p),
        .tmds_clock_n(tmds_clock_n),
        .tmds_data_p(tmds_data_p),
        .tmds_data_n(tmds_data_n)
    );
endmodule

// Simulation-only substitutes. They keep the CPU/SDRAM testbench independent
// of Gowin silicon primitives; they are never included in the Gowin project.
`ifdef ASTRA_SIM
module CLKDIV #(parameter DIV_MODE = "5", parameter GSREN = "false")
    (input HCLKIN, input RESETN, input CALIB, output CLKOUT);
    assign CLKOUT = HCLKIN;
endmodule
module OSER10 #(parameter GSREN = "false", parameter LSREN = "true")
    (input D0, input D1, input D2, input D3, input D4,
     input D5, input D6, input D7, input D8, input D9,
     input PCLK, input FCLK, input RESET, output Q);
    assign Q = D0;
endmodule
module TLVDS_OBUF (input I, output O, output OB);
    assign O = I;
    assign OB = ~I;
endmodule
module rPLL #(
    parameter FCLKIN = "27",
    parameter DYN_IDIV_SEL = "false",
    parameter IDIV_SEL = 2,
    parameter DYN_FBDIV_SEL = "false",
    parameter FBDIV_SEL = 13,
    parameter DYN_ODIV_SEL = "false",
    parameter ODIV_SEL = 4,
    parameter DEVICE = "GW2AR-18C"
) (
    output CLKOUT, output CLKOUTP, output CLKOUTD, output CLKOUTD3,
    output LOCK, input CLKIN, input CLKFB, input RESET, input RESET_P,
    input [5:0] FBDSEL, input [5:0] IDSEL, input [5:0] ODSEL,
    input [3:0] DUTYDA, input [3:0] PSDA, input [3:0] FDLY
);
    assign CLKOUT = CLKIN;
    assign CLKOUTP = 1'b0;
    assign CLKOUTD = 1'b0;
    assign CLKOUTD3 = 1'b0;
    assign LOCK = 1'b1;
endmodule
`endif
