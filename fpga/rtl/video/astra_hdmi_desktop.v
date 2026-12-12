// ASTRA-OS 2.0 HDMI desktop renderer.
// 1280x720 framebuffer-free UI: geometry and a compact 5x7 ROM font are
// generated directly from pixel coordinates, so no external framebuffer is
// required and SDRAM remains reserved for the system.
module astra_hdmi_desktop (
    input wire [10:0] x,
    input wire [9:0] y,
    output reg [7:0] red,
    output reg [7:0] green,
    output reg [7:0] blue
);
    function [255:0] text_row;
        input [3:0] row;
        begin
            case (row)
                4'd0: text_row = "ASTRA OS 2.0";
                4'd1: text_row = "TANG NANO 20K / FPGA WORKSTATION";
                4'd2: text_row = "SYSTEM OVERVIEW";
                4'd3: text_row = "CPU SPARROWRV";
                4'd4: text_row = "CLOCK 27 MHZ";
                4'd5: text_row = "SRAM 16 KB";
                4'd6: text_row = "SDRAM 8 MB";
                4'd7: text_row = "FLASH 8 MB";
                4'd8: text_row = "VIDEO 720P60";
                4'd9: text_row = "UART 115200";
                4'd10: text_row = "CONTROL CENTER";
                4'd11: text_row = "KERNEL READY";
                4'd12: text_row = "HDMI VIDEO ACTIVE";
                4'd13: text_row = "WORKSPACE RAM ONLY";
                4'd14: text_row = "NEXT: BOARD TEST";
                4'd15: text_row = "ASTRA OS 2.0 PREVIEW";
                default: text_row = 256'd0;
            endcase
        end
    endfunction

    function [7:0] text_char;
        input [3:0] row;
        input [5:0] column;
        reg [255:0] packed_text;
        begin
            packed_text = text_row(row);
            if (column < 6'd32)
                text_char = packed_text[255 - (column * 8) -: 8];
            else
                text_char = 8'd0;
        end
    endfunction

    function [34:0] glyph;
        input [7:0] ch;
        begin
            case (ch)
                "A": glyph={5'b01110,5'b10001,5'b10001,5'b11111,5'b10001,5'b10001,5'b10001};
                "B": glyph={5'b11110,5'b10001,5'b10001,5'b11110,5'b10001,5'b10001,5'b11110};
                "C": glyph={5'b01111,5'b10000,5'b10000,5'b10000,5'b10000,5'b10000,5'b01111};
                "D": glyph={5'b11110,5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b11110};
                "E": glyph={5'b11111,5'b10000,5'b10000,5'b11110,5'b10000,5'b10000,5'b11111};
                "F": glyph={5'b11111,5'b10000,5'b10000,5'b11110,5'b10000,5'b10000,5'b10000};
                "G": glyph={5'b01111,5'b10000,5'b10000,5'b10111,5'b10001,5'b10001,5'b01111};
                "H": glyph={5'b10001,5'b10001,5'b10001,5'b11111,5'b10001,5'b10001,5'b10001};
                "I": glyph={5'b11111,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100,5'b11111};
                "J": glyph={5'b00111,5'b00010,5'b00010,5'b00010,5'b10010,5'b10010,5'b01100};
                "K": glyph={5'b10001,5'b10010,5'b10100,5'b11000,5'b10100,5'b10010,5'b10001};
                "L": glyph={5'b10000,5'b10000,5'b10000,5'b10000,5'b10000,5'b10000,5'b11111};
                "M": glyph={5'b10001,5'b11011,5'b10101,5'b10101,5'b10001,5'b10001,5'b10001};
                "N": glyph={5'b10001,5'b11001,5'b10101,5'b10011,5'b10001,5'b10001,5'b10001};
                "O": glyph={5'b01110,5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b01110};
                "P": glyph={5'b11110,5'b10001,5'b10001,5'b11110,5'b10000,5'b10000,5'b10000};
                "Q": glyph={5'b01110,5'b10001,5'b10001,5'b10001,5'b10101,5'b10010,5'b01101};
                "R": glyph={5'b11110,5'b10001,5'b10001,5'b11110,5'b10100,5'b10010,5'b10001};
                "S": glyph={5'b01111,5'b10000,5'b10000,5'b01110,5'b00001,5'b00001,5'b11110};
                "T": glyph={5'b11111,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100};
                "U": glyph={5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b01110};
                "V": glyph={5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b01010,5'b00100};
                "W": glyph={5'b10001,5'b10001,5'b10001,5'b10101,5'b10101,5'b10101,5'b01010};
                "X": glyph={5'b10001,5'b10001,5'b01010,5'b00100,5'b01010,5'b10001,5'b10001};
                "Y": glyph={5'b10001,5'b10001,5'b01010,5'b00100,5'b00100,5'b00100,5'b00100};
                "Z": glyph={5'b11111,5'b00001,5'b00010,5'b00100,5'b01000,5'b10000,5'b11111};
                "0": glyph={5'b01110,5'b10001,5'b10011,5'b10101,5'b11001,5'b10001,5'b01110};
                "1": glyph={5'b00100,5'b01100,5'b00100,5'b00100,5'b00100,5'b00100,5'b01110};
                "2": glyph={5'b01110,5'b10001,5'b00001,5'b00010,5'b00100,5'b01000,5'b11111};
                "3": glyph={5'b11110,5'b00001,5'b00001,5'b01110,5'b00001,5'b00001,5'b11110};
                "4": glyph={5'b00010,5'b00110,5'b01010,5'b10010,5'b11111,5'b00010,5'b00010};
                "5": glyph={5'b11111,5'b10000,5'b10000,5'b11110,5'b00001,5'b00001,5'b11110};
                "6": glyph={5'b01110,5'b10000,5'b10000,5'b11110,5'b10001,5'b10001,5'b01110};
                "7": glyph={5'b11111,5'b00001,5'b00010,5'b00100,5'b01000,5'b01000,5'b01000};
                "8": glyph={5'b01110,5'b10001,5'b10001,5'b01110,5'b10001,5'b10001,5'b01110};
                "9": glyph={5'b01110,5'b10001,5'b10001,5'b01111,5'b00001,5'b00001,5'b01110};
                ":": glyph={5'b00000,5'b00100,5'b00100,5'b00000,5'b00100,5'b00100,5'b00000};
                "/": glyph={5'b00001,5'b00010,5'b00010,5'b00100,5'b01000,5'b01000,5'b10000};
                "-": glyph={5'b00000,5'b00000,5'b00000,5'b11111,5'b00000,5'b00000,5'b00000};
                ".": glyph={5'b00000,5'b00000,5'b00000,5'b00000,5'b00000,5'b00110,5'b00110};
                default: glyph=35'd0;
            endcase
        end
    endfunction

    function text_pixel;
        input [3:0] row;
        input [10:0] px;
        input [9:0] py;
        input [10:0] origin_x;
        input [9:0] origin_y;
        integer dx;
        integer dy;
        integer column;
        integer gx;
        integer gy;
        reg [7:0] ch;
        reg [34:0] bitmap;
        begin
            dx = px - origin_x;
            dy = py - origin_y;
            text_pixel = 1'b0;
            if ((dx >= 0) && (dy >= 0) && (dx < 384) && (dy < 14)) begin
                column = dx / 12;
                gx = (dx % 12) / 2;
                gy = dy / 2;
                ch = text_char(row, column[5:0]);
                bitmap = glyph(ch);
                if ((dx % 12) < 10)
                    text_pixel = bitmap[34 - (gy * 5 + gx)];
            end
        end
    endfunction

    wire panel_left = (x >= 11'd48) && (x < 11'd420) &&
                      (y >= 10'd150) && (y < 10'd660);
    wire panel_right = (x >= 11'd450) && (x < 11'd1232) &&
                       (y >= 10'd150) && (y < 10'd660);
    wire header = (y < 10'd112);
    wire accent = (y >= 10'd108) && (y < 10'd114);
    wire text_white =
        text_pixel(4'd0,x,y,11'd80,10'd38)  ||
        text_pixel(4'd1,x,y,11'd80,10'd76)  ||
        text_pixel(4'd2,x,y,11'd80,10'd184) ||
        text_pixel(4'd3,x,y,11'd82,10'd244) ||
        text_pixel(4'd4,x,y,11'd82,10'd284) ||
        text_pixel(4'd5,x,y,11'd82,10'd324) ||
        text_pixel(4'd6,x,y,11'd82,10'd364) ||
        text_pixel(4'd7,x,y,11'd82,10'd404) ||
        text_pixel(4'd8,x,y,11'd82,10'd444) ||
        text_pixel(4'd9,x,y,11'd82,10'd484) ||
        text_pixel(4'd10,x,y,11'd482,10'd184) ||
        text_pixel(4'd11,x,y,11'd490,10'd250) ||
        text_pixel(4'd12,x,y,11'd490,10'd314) ||
        text_pixel(4'd13,x,y,11'd490,10'd378) ||
        text_pixel(4'd14,x,y,11'd490,10'd442) ||
        text_pixel(4'd15,x,y,11'd80,10'd676);

    always @* begin
        red = 8'd7;
        green = 8'd15;
        blue = 8'd28;
        if (header) begin
            red = 8'd15; green = 8'd29; blue = 8'd48;
        end
        if (panel_left || panel_right) begin
            red = 8'd18; green = 8'd38; blue = 8'd58;
        end
        if (accent) begin
            red = 8'd0; green = 8'd210; blue = 8'd175;
        end
        if ((y == 10'd218) && (panel_left || panel_right)) begin
            red = 8'd35; green = 8'd70; blue = 8'd92;
        end
        if ((x >= 11'd470) && (x < 11'd1210) &&
            ((y == 10'd232) || (y == 10'd296) ||
             (y == 10'd360) || (y == 10'd424) || (y == 10'd488))) begin
            red = 8'd0; green = 8'd110; blue = 8'd105;
        end
        if (text_white) begin
            red = 8'd235; green = 8'd244; blue = 8'd250;
        end
    end
endmodule
