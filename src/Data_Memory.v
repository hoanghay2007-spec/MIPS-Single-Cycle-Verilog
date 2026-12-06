module Data_Memory(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
); 
    reg [31:0] memory [0:255];
    wire [7:0] word_index;
    wire valid_address;

    assign word_index = address[9:2];
    assign valid_address = (address[31:10] == 0) && (address[1:0] == 2'b00);

    assign read_data = (mem_read && valid_address) ? memory[word_index] : 32'd0;
    always @(posedge clk) begin
        if (mem_write && valid_address) begin
            memory[word_index] <= write_data;
        end
    end

endmodule