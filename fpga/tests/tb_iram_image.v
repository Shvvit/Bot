`timescale 1ns/1ps
module tb_iram_image;
    reg clk = 1'b0;
    reg [12:0] reset_addr = 13'd0;
    reg [12:0] app_addr = 13'd2048;
    wire [31:0] reset_word;
    wire [31:0] app_word;

    always #5 clk = ~clk;

    dpram #(
        .RAM_WIDTH(32),
        .RAM_DEPTH(8192),
        .RAM_SEL("RTL_MODEL"),
        .BRAM_EN("32K"),
        .MODE("DP"),
        .INIT_FILE("fpga/build/astra-iram.hex")
    ) dut (
        .addra(reset_addr),
        .addrb(app_addr),
        .dina(32'b0),
        .dinb(32'b0),
        .clk(clk),
        .wea(1'b0),
        .web(1'b0),
        .wema(4'b0),
        .wemb(4'b0),
        .ena(1'b1),
        .enb(1'b1),
        .douta(reset_word),
        .doutb(app_word)
    );

    initial begin
        repeat (2) @(posedge clk);
        #1;
        if (reset_word !== 32'h0000206f)
            $fatal(1, "bad reset vector: got %08x expected 0000206f", reset_word);
        if (app_word === 32'h00000000)
            $fatal(1, "ASTRA application entry word is empty");
        $display("ASTRA IRAM image: PASS (reset jump=%08x app entry=%08x)",
                 reset_word, app_word);
        $finish;
    end
endmodule
