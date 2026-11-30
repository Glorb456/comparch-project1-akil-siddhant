module register_file(
    input logic clk,
    input logic reg_file_wren,
    input logic [4:0] rs1,
    input logic [4:0] rs2,
    input logic [4:0] rd,
    input logic [31:0] rdv,
    output logic [31:0] rs1v,
    output logic [31:0] rs2v
);

logic [31:0] registers [31:0]; // 32 registers of 32 bits each
initial begin
    for (int i = 0; i < 32; i++)
        registers[i] = '0;
    end 

always_ff @(posedge clk) begin
    if (reg_file_wren && rd != 5'b0) begin
        registers[rd] <= rdv;
    end
end

always_comb begin
    rs1v = registers[rs1];
    rs2v = registers[rs2];
end

endmodule