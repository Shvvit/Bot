// ASTRA-OS AXI4-Lite to Tang Nano 20K byte-oriented SDRAM bridge.
// The SparrowRV interconnect exposes no slave B-channel signals; write completion
// is therefore represented by AW/W acceptance, as in its existing SRAM peripheral.
module astra_sdram_axi_bridge #(
    parameter integer REFRESH_INTERVAL_CYCLES = 400
) (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,

    input  wire [31:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output reg  [31:0] s_axi_rdata,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready,

    output wire        sdram_rd,
    output wire        sdram_wr,
    output wire        sdram_refresh,
    output wire [22:0] sdram_addr,
    output wire [7:0]  sdram_din,
    input  wire [7:0]  sdram_dout,
    input  wire        sdram_data_ready,
    input  wire        sdram_busy
);

    localparam [3:0] ST_IDLE       = 4'd0;
    localparam [3:0] ST_WR_SEND    = 4'd1;
    localparam [3:0] ST_WR_BUSY    = 4'd2;
    localparam [3:0] ST_WR_DONE    = 4'd3;
    localparam [3:0] ST_RD_SEND    = 4'd4;
    localparam [3:0] ST_RD_BUSY    = 4'd5;
    localparam [3:0] ST_RD_DATA    = 4'd6;
    localparam [3:0] ST_RD_DONE    = 4'd7;
    localparam [3:0] ST_REFRESH    = 4'd8;
    localparam [3:0] ST_REF_BUSY   = 4'd9;
    localparam [3:0] ST_REF_DONE   = 4'd10;
    localparam [3:0] ST_RSP        = 4'd11;
    localparam [3:0] ST_WR_RESP    = 4'd12;

    reg [3:0] state;
    reg aw_saved, w_saved;
    reg [31:0] awaddr_saved, wdata_saved;
    reg [3:0] wstrb_saved;
    reg [31:0] word_addr;
    reg [31:0] read_word;
    reg [1:0] byte_lane;
    reg [3:0] write_mask;
    reg [31:0] write_word;
    reg [22:0] sdram_offset;
    reg [31:0] refresh_count;
    reg refresh_pending;

    function [2:0] find_lane;
        input [3:0] mask;
        input [2:0] first;
        integer k;
        reg found;
        begin
            find_lane = 3'd4;
            found = 1'b0;
            for (k = 0; k < 4; k = k + 1) begin
                if ((k >= first) && mask[k] && !found) begin
                    find_lane = k[2:0];
                    found = 1'b1;
                end
            end
        end
    endfunction

    wire write_start = (state == ST_IDLE) && aw_saved && w_saved;
    wire address_valid = (word_addr[31:23] == 9'h060);

    assign s_axi_awready = (state == ST_WR_RESP);
    assign s_axi_wready  = (state == ST_WR_RESP);
    assign s_axi_arready = (state == ST_IDLE) && !aw_saved && !w_saved &&
                           !s_axi_awvalid && !s_axi_wvalid && !s_axi_rvalid;

    assign sdram_addr = sdram_offset;
    assign sdram_din = write_word[byte_lane * 8 +: 8];
    assign sdram_rd = (state == ST_RD_SEND) && !sdram_busy;
    assign sdram_wr = (state == ST_WR_SEND) && !sdram_busy;
    assign sdram_refresh = (state == ST_REFRESH) && !sdram_busy;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_IDLE;
            aw_saved <= 1'b0;
            w_saved <= 1'b0;
            awaddr_saved <= 32'b0;
            wdata_saved <= 32'b0;
            wstrb_saved <= 4'b0;
            word_addr <= 32'b0;
            read_word <= 32'b0;
            byte_lane <= 2'b0;
            write_mask <= 4'b0;
            write_word <= 32'b0;
            sdram_offset <= 23'b0;
            s_axi_rdata <= 32'b0;
            s_axi_rvalid <= 1'b0;
            refresh_count <= 32'b0;
            refresh_pending <= 1'b0;
        end else begin
            // Sample VALID speculatively while READY stays low. SparrowRV's
            // interconnect ties BVALID high, so AW/W handshakes must be delayed
            // until the physical SDRAM write has actually completed.
            if (state == ST_IDLE && s_axi_awvalid && !aw_saved) begin
                awaddr_saved <= s_axi_awaddr;
                aw_saved <= 1'b1;
            end
            if (state == ST_IDLE && s_axi_wvalid && !w_saved) begin
                wdata_saved <= s_axi_wdata;
                wstrb_saved <= s_axi_wstrb;
                w_saved <= 1'b1;
            end

            if (refresh_count >= REFRESH_INTERVAL_CYCLES - 1) begin
                refresh_count <= 32'b0;
                refresh_pending <= 1'b1;
            end else begin
                refresh_count <= refresh_count + 1'b1;
            end

            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 1'b0;

            case (state)
                ST_IDLE: begin
                    if (write_start) begin
                        word_addr <= {awaddr_saved[31:2], 2'b00};
                        write_word <= wdata_saved;
                        write_mask <= wstrb_saved;
                        if ((awaddr_saved[31:23] != 9'h060) ||
                            (wstrb_saved == 4'b0000)) begin
                            state <= ST_WR_RESP;
                        end else begin
                            byte_lane <= find_lane(wstrb_saved, 3'd0);
                            sdram_offset <= {awaddr_saved[22:2], 2'b00} +
                                            find_lane(wstrb_saved, 3'd0);
                            state <= ST_WR_SEND;
                        end
                    end else if (s_axi_arvalid && s_axi_arready) begin
                        word_addr <= {s_axi_araddr[31:2], 2'b00};
                        read_word <= 32'b0;
                        if (s_axi_araddr[31:23] != 9'h060) begin
                            s_axi_rdata <= 32'b0;
                            s_axi_rvalid <= 1'b1;
                            state <= ST_RSP;
                        end else begin
                            byte_lane <= 2'd0;
                            sdram_offset <= {s_axi_araddr[22:2], 2'b00};
                            state <= ST_RD_SEND;
                        end
                    end else if (refresh_pending) begin
                        state <= ST_REFRESH;
                    end
                end

                ST_WR_SEND: begin
                    if (!sdram_busy)
                        state <= ST_WR_BUSY;
                end
                ST_WR_BUSY: begin
                    if (sdram_busy)
                        state <= ST_WR_DONE;
                end
                ST_WR_DONE: begin
                    if (!sdram_busy) begin
                        if (find_lane(write_mask, {1'b0, byte_lane} + 3'd1) == 3'd4) begin
                            state <= ST_WR_RESP;
                        end else begin
                            byte_lane <= find_lane(write_mask, {1'b0, byte_lane} + 3'd1);
                            sdram_offset <= {word_addr[22:2], 2'b00} +
                                find_lane(write_mask, {1'b0, byte_lane} + 3'd1);
                            state <= ST_WR_SEND;
                        end
                    end
                end

                ST_RD_SEND: begin
                    if (!sdram_busy)
                        state <= ST_RD_BUSY;
                end
                ST_RD_BUSY: begin
                    if (sdram_busy)
                        state <= ST_RD_DATA;
                end
                ST_RD_DATA: begin
                    if (sdram_data_ready) begin
                        case (byte_lane)
                            2'd0: read_word[7:0] <= sdram_dout;
                            2'd1: read_word[15:8] <= sdram_dout;
                            2'd2: read_word[23:16] <= sdram_dout;
                            2'd3: begin
                                read_word[31:24] <= sdram_dout;
                                s_axi_rdata <= {sdram_dout, read_word[23:0]};
                            end
                        endcase
                        state <= ST_RD_DONE;
                    end
                end
                ST_RD_DONE: begin
                    if (!sdram_busy) begin
                        if (byte_lane == 2'd3) begin
                            s_axi_rvalid <= 1'b1;
                            state <= ST_RSP;
                        end else begin
                            byte_lane <= byte_lane + 1'b1;
                            sdram_offset <= {word_addr[22:2], 2'b00} +
                                            byte_lane + 1'b1;
                            state <= ST_RD_SEND;
                        end
                    end
                end

                ST_REFRESH: begin
                    if (!sdram_busy) begin
                        refresh_pending <= 1'b0;
                        refresh_count <= 32'b0;
                        state <= ST_REF_BUSY;
                    end
                end
                ST_REF_BUSY: begin
                    if (sdram_busy)
                        state <= ST_REF_DONE;
                end
                ST_REF_DONE: begin
                    if (!sdram_busy)
                        state <= ST_IDLE;
                end
                ST_RSP: begin
                    if (s_axi_rvalid && s_axi_rready)
                        state <= ST_IDLE;
                end
                ST_WR_RESP: begin
                    if (s_axi_awvalid && s_axi_awready &&
                        s_axi_wvalid && s_axi_wready) begin
                        aw_saved <= 1'b0;
                        w_saved <= 1'b0;
                        state <= ST_IDLE;
                    end
                end
                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
