`timescale 1ns/1ps
module tb_astra_hdmi_desktop;
    reg [10:0] x = 0;
    reg [9:0] y = 10'd120;
    wire [7:0] red, green, blue;
    astra_hdmi_desktop dut(.x(x),.y(y),.red(red),.green(green),.blue(blue));

    initial begin
        #1;
        if ({red,green,blue} !== {8'd7,8'd15,8'd28})
            $fatal(1,"desktop background pixel mismatch");
        x=11'd50; y=10'd160; #1;
        if ({red,green,blue} !== {8'd18,8'd38,8'd58})
            $fatal(1,"desktop panel pixel mismatch");
        x=11'd82; y=10'd38; #1;
        if ({red,green,blue} !== {8'd235,8'd244,8'd250})
            $fatal(1,"desktop title glyph pixel mismatch");
        x=11'd0; y=10'd110; #1;
        if ({red,green,blue} !== {8'd0,8'd210,8'd175})
            $fatal(1,"desktop accent stripe pixel mismatch");
        $display("ASTRA HDMI desktop renderer: PASS");
        $finish;
    end
endmodule
