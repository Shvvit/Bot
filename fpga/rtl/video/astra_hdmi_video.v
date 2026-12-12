// ASTRA-OS HDMI/DVI video bring-up for Sipeed Tang Nano 20K.
// 1280x720 @ 60 Hz using Sipeed's known-good Tang Nano 20K TMDS PLL setup.
// The initial screen is a colour-bar diagnostic; the later text desktop will
// replace only the RGB generator, leaving the verified TMDS/PHY path unchanged.
module astra_hdmi_video (
    input wire clk_27m,
    output wire tmds_clock_p,
    output wire tmds_clock_n,
    output wire [2:0] tmds_data_p,
    output wire [2:0] tmds_data_n
);
    // The full CPU/SDRAM SoC testbench uses ASTRA_SIM. Keep the independent
    // pixel renderer covered by its own unit test, but do not clock the entire
    // HDMI raster at the CPU simulation rate (which needlessly slows UART tests).
`ifdef ASTRA_SIM
    assign tmds_clock_p = 1'b0;
    assign tmds_clock_n = 1'b0;
    assign tmds_data_p = 3'b000;
    assign tmds_data_n = 3'b000;
`else
    wire serial_clock;
    wire pixel_clock;
    wire pll_locked;

    rPLL #(
        .FCLKIN("27"),
        .IDIV_SEL(3),       // Sipeed reference TMDS PLL settings
        .FBDIV_SEL(54),     // Sipeed reference TMDS PLL settings
        .ODIV_SEL(2),       // Sipeed reference TMDS PLL settings
        .DYN_DA_EN("true"),
        .DUTYDA_SEL("1000"),
        .DYN_SDIV_SEL(2),
        .CLKFB_SEL("internal"),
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
        .CALIB(1'b1),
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

    // 1280x720p60 timing, positive sync polarity, standard 1650x750 totals.
    reg [10:0] x = 11'd0;
    reg [9:0] y = 10'd0;
    always @(posedge pixel_clock) begin
        if (video_reset) begin
            x <= 11'd0;
            y <= 10'd0;
        end else if (x == 11'd1649) begin
            x <= 11'd0;
            if (y == 10'd749)
                y <= 10'd0;
            else
                y <= y + 1'b1;
        end else begin
            x <= x + 1'b1;
        end
    end

    wire active_video = (x < 11'd1280) && (y < 10'd720);
    wire hsync = (x >= 11'd1390) && (x < 11'd1430);
    wire vsync = (y >= 10'd725) && (y < 10'd730);

        // Render the ASTRA 2.0 dashboard directly from pixel coordinates.
    astra_hdmi_desktop u_desktop (
        .x(x), .y(y), .red(red), .green(green), .blue(blue)
    );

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
`endif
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
    parameter IDIV_SEL = 3,
    parameter DYN_FBDIV_SEL = "false",
    parameter FBDIV_SEL = 54,
    parameter DYN_ODIV_SEL = "false",
    parameter ODIV_SEL = 2,
    parameter DYN_DA_EN = "true",
    parameter DUTYDA_SEL = "1000",
    parameter DYN_SDIV_SEL = 2,
    parameter CLKFB_SEL = "internal",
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
