module alu(
    input logic [2:0] alu_funct3,
    input logic funct7_control,
    input logic [31:0] op1,
    input logic [31:0] op2,
    output logic [31:0] result
);
// Create variables for all operation results to be held
// logic [31:0] add_result;
// logic [31:0] sub_result;
// logic [31:0] bitwise_and_result;
// logic [31:0] bitwise_or_result;
// logic [31:0] bitwise_xor_result;
// logic [31:0] sll_result; // Shift left logical result
// logic [31:0] srl_result; // Shift right logical result
// logic [31:0] sra_result; // Shift right arithmetic result
// logic [31:0] slt_result; // set less than result
// logic [31:0] sltu_result; // set less than unsigned result

always_comb begin
    unique case(alu_funct3)
        3'b000: // subtraction result
        begin
            if (funct7_control) begin
                result = op1 - op2;
            end 
            // addition result
            else begin
                result = op1 + op2;
            end 
        end 
        3'b001: // shift left logical result
            begin
                result = op1 << op2[4:0];
            end
        3'b010: // set less than result
            begin
                result = $signed(op1) < $signed(op2);
            end 
        3'b011: // set less than unsigned result
            begin
                result = op1 < op2;
            end 

        3'b100: // bitwise xor result
            begin
                result = op1 ^ op2;
            end

        3'b101: 
            if (funct7_control) begin
                //shift right arithmetic
                begin
                    result = $signed(op1) >>> op2[4:0];
                end 
            end 
            else begin
                //shift right logical
                begin
                    result = op1 >> op2[4:0];
                end 
            end 
        3'b110: // bitwise or result
            begin
                result = op1 | op2;
            end 
        3'b111: // bitwise and result
            begin
                result = op1 & op2;
            end 
        default: begin
            result = op1 + op2;
        end 

    endcase 
end


endmodule 