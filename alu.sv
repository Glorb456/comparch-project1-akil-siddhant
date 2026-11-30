module alu(
    input logic [2:0] alu_funct3,
    input logic [6:0] funct7_control,
    input logic [31:0] op1,
    input logic [31:0] op2,
    output logic [31:0] result
);
// Create variables for all operation results to be held
logic [31:0] add_result;
logic [31:0] sub_result;
logic [31:0] bitwise_and_result;
logic [31:0] bitwise_or_result;
logic [31:0] bitwise_xor_result;
logic [31:0] sll_result; // Shift left logical result
logic [31:0] srl_result; // Shift right logical result
logic [31:0] sra_result; // Shift right arithmetic result
logic [31:0] slt_result; // set less than result
logic [31:0] sltu_result; // set less than unsigned result

always_comb begin
    unique case(alu_funct3)
        3'b000: // subtraction result
        begin
            if (funct7_control) begin
                sub_result = op1 - op2;
                result = sub_result;
            end 
            // addition result
            else begin
                add_result = op1 + op2;
                result = add_result;
            end 
        end 
        3'b001: // shift left logical result
            begin
                sll_result = op1 << op2[4:0];
                result = sll_result;
            end
        3'b010: // set less than result
            begin
                slt_result = $signed(op1) < $signed(op2);
                result = slt_result;
            end 
        3'b011: // set less than unsigned result
            begin
                sltu_result = op1 < op2;
                result = sltu_result;
            end 

        3'b100: // bitwise xor result
            begin
                bitwise_xor_result = op1 ^ op2;
                result = bitwise_xor_result;
            end

        3'b101: 
            if (funct7_control) begin
                //shift right arithmetic
                begin
                    sra_result = $signed(op1) >>> op2[4:0];
                    result = sra_result;
                end 
            end 
            else begin
                //shift right logical
                begin
                    srl_result = op1 >> op2[4:0];
                    result = srl_result;
                end 
            end 
        3'b110: // bitwise or result
            begin
                bitwise_or_result = op1 | op2;
                result = bitwise_or_result;
            end 
        3'b111: // bitwise and result
            begin
                bitwise_and_result = op1 & op2;
                result = bitwise_and_result;
            end 
        default: begin
            add_result = op1 + op2;
            result = add_result;
        end 

    endcase 
end


endmodule 