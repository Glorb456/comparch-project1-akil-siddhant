module controller(
    input logic clk,
    input logic [31:0] instruction,
    input logic [2:0] funct3,
    input logic branch_taken,
    input logic rst,
    output logic pc_sel,
    output logic [1:0] rd_sel,
    output logic sel_op1,
    output logic sel_op2,
    output logic reg_file_wren,
    output logic dmem_wren,
    output logic pc_wren,
    output logic [2:0] alu_funct3,
    output logic funct7_control

);

    // logic [31:0] program_count;

    logic [6:0] opcode;
    logic [6:0] funct7;

    assign opcode = instruction[6:0];
    assign funct7 = instruction[31:25];

    logic isR;
    logic isI;
    logic isload;
    logic isstore;
    logic isbranch;
    logic isjalr;
    logic isjal;
    logic islui;
    logic isauipc;
    logic taken_reg;
    
typedef enum logic [2:0] {
        F, //fetch
        D, //decode
        E, //execute
        M, //memory
        W  //writeback
    } state_t;

state_t current_state;
state_t next_state;

//instruction step
always_ff @(negedge clk) begin
    //state transition for every clock hit
    if (rst) current_state <= F;
    else current_state <= next_state;

    if (current_state == E) taken_reg <= branch_taken;
end 

//decoder, splits instruction and classifies (needs to be fixed)
always_comb begin
    //reset instruction type flags
    isR = 1'b0;
    isI = 1'b0;
    isload = 1'b0;
    isstore = 1'b0;
    isbranch = 1'b0;
    isjalr = 1'b0;
    isjal = 1'b0;
    islui = 1'b0;
    isauipc = 1'b0;

    case(opcode)
        //R type
        7'b0110011: begin
            isR = 1'b1;
        end 

        // I-type arithmetic
        7'b0010011: begin
            isI = 1'b1;
        end

        // Loads
        7'b0000011: begin
            isload = 1'b1;
        end

        // Stores
        7'b0100011: begin
            isstore = 1'b1;
        end

        // Branches
        7'b1100011: begin
            isbranch = 1'b1;
        end

        // JALR
        7'b1100111: begin
            isjalr = 1'b1;
        end

        // JAL
        7'b1101111: begin
            isjal = 1'b1;
        end

        // LUI
        7'b0110111: begin
            islui = 1'b1;
        end

        // AUIPC
        7'b0010111: begin
            isauipc = 1'b1;
        end

        default: begin
        end
    endcase 
end 



//next state logic, chooses next state based on current state and instruction
always_comb begin
//which instructions need which state
// I ALU: F, D, E, W
// Load: F, D, E, M, W
// Store: F, D, E, M
// Branch: F, D, E, W
// Jal: F, D, E, W
// Jalr: F, D, E, W
// Lui: F, D, E, W
// AUIPC: F, D, E, W
    next_state = F;
    case (current_state)
        F: begin
            next_state = D;
        end
        D: begin
            next_state = E;
        end
        E: begin
            // check instruction type and set next state accordingly
            if (isload) next_state = M;
            else if (isstore) next_state = M;
            else next_state = W;
        end
        M: begin
            if (isload) next_state = W;
            else next_state = F;
        end
        W: begin
            next_state = F;
        end
        default: begin
            next_state = F;
        end
    endcase
end 

//output logic, sets control signals
always_comb begin
    pc_sel = 1'b0;
    rd_sel = 2'b00;
    reg_file_wren = 1'b0;
    dmem_wren = 1'b0;
    pc_wren = 1'b0;

    case (current_state)
        M: begin
            dmem_wren = isstore ? 1'b1 : 1'b0;
            pc_wren = isstore ? 1'b1 : 1'b0;
        end
        W: begin
            reg_file_wren = isbranch ? 1'b0 : 1'b1;
            pc_wren = 1'b1;

            // writing to rd
            if (isload) begin
                // load from memory
                rd_sel = 2'b01; 
            end 
            else if (isjal || isjalr) begin
                // write PC+4 to rd
                rd_sel = 2'b10; 
            end 
            else if (islui) begin
                // write immediate to rd
                rd_sel = 2'b11; 
            end 
            else begin
                // write ALU result to rd
                rd_sel = 2'b00;
            end

            // PC selection logic
            if (isjal || isjalr) begin
                // jump to target address
                pc_sel = 1'b1; 
            end 
            else if (isbranch) begin
                // branch to target address
                pc_sel = taken_reg; 
            end 
            else begin
                // next sequential instruction
                pc_sel = 1'b0; 
            end
        end
        default: ;
    endcase
end 

//computes alu_funct3 and funct7 control from instruction type
always_comb begin
    sel_op1 = 1'b0;
    sel_op2 = 1'b0;
    alu_funct3 = 3'b000;
    funct7_control = 1'b0;

    if (isR) begin
        alu_funct3 = funct3;
        funct7_control = funct7[5];
    end
    else if (isI) begin
        sel_op2 = 1'b1;
        alu_funct3 = funct3;
        funct7_control = (funct3 == 3'b101) && funct7[5];
    end
    else if (isload || isstore || isjalr) begin
        sel_op2 = 1'b1;
    end
    else if (isjal || isauipc) begin
        sel_op1 = 1'b1;
        sel_op2 = 1'b1;
    end
    else if (isbranch) begin
        if (current_state == W) begin
            sel_op1 = 1'b1;
            sel_op2 = 1'b1;
        end
        else begin
            case (funct3)
                3'b000, 3'b001: begin
                    // BEQ, BNE
                    alu_funct3 = 3'b000; 
                    funct7_control = 1'b1;
                end
                3'b100, 3'b101: begin
                    // BLT, BGE
                    alu_funct3 = 3'b010; 
                end
                default: begin
                    // BLTU, BGEU
                    alu_funct3 = 3'b011;
                end
            endcase
        end
    end 
end 

endmodule