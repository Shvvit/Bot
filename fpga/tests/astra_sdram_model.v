// Behavioral 64-Mbit SDR SDRAM model used by full-SoC UART/CPU tests.
module tang_nano_sdram_model (
    input wire resetn,
    input wire sdram_clk,
    input wire cke,
    input wire cs_n,
    input wire ras_n,
    input wire cas_n,
    input wire we_n,
    input wire [10:0] address,
    input wire [1:0] bank,
    input wire [3:0] dqm,
    inout wire [31:0] dq
);
    reg [31:0] memory [0:2097151];
    reg [10:0] open_row [0:3];
    reg [3:0] bank_open = 4'b0000;
    reg [31:0] dq_read_data = 32'b0;
    reg dq_drive = 1'b0;
    integer read_hold = 0;
    integer memory_index;

    assign dq = dq_drive ? dq_read_data : 32'bz;

    always @(posedge sdram_clk) begin
        #1;
        if (!resetn) begin
            bank_open = 4'b0000;
            dq_drive = 1'b0;
            read_hold = 0;
        end else if (cs_n == 1'b0 && cke == 1'b1) begin
            case ({ras_n, cas_n, we_n})
                3'b011: begin
                    open_row[bank] = address;
                    bank_open[bank] = 1'b1;
                end
                3'b101: begin
                    if (!bank_open[bank]) $fatal(1, "SDRAM READ without ACTIVE");
                    memory_index = {bank, open_row[bank], address[7:0]};
                    dq_read_data = memory[memory_index];
                    dq_drive = 1'b1;
                    read_hold = 3;
                    bank_open[bank] = 1'b0;
                end
                3'b100: begin
                    if (!bank_open[bank]) $fatal(1, "SDRAM WRITE without ACTIVE");
                    if (dq === 32'bz) $fatal(1, "SDRAM WRITE has no DQ driver");
                    memory_index = {bank, open_row[bank], address[7:0]};
                    if (!dqm[0]) memory[memory_index][7:0]   = dq[7:0];
                    if (!dqm[1]) memory[memory_index][15:8]  = dq[15:8];
                    if (!dqm[2]) memory[memory_index][23:16] = dq[23:16];
                    if (!dqm[3]) memory[memory_index][31:24] = dq[31:24];
                    bank_open[bank] = 1'b0;
                end
                default: begin end
            endcase
        end
        if (dq_drive) begin
            if (read_hold == 0) dq_drive = 1'b0;
            else read_hold = read_hold - 1;
        end
    end
endmodule
