/* Copyright (c) 2024 Tobias Scheipel, David Beikircher, Florian Riedl
 * Embedded Architectures & Systems Group, Graz University of Technology
 * SPDX-License-Identifier: MIT
 * ---------------------------------------------------------------------
 * File: fetch_stage.sv
 */



module fetch_stage (
    input logic clk,
    input logic rst,

    // Memory interface
    wishbone_interface.master wb,

    //  Output data
    output logic [31:0] instruction_reg_out,
    output logic [31:0] program_counter_reg_out,

    // Pipeline control
    output pipeline_status::forwards_t  status_forwards_out,
    input  pipeline_status::backwards_t status_backwards_in,
    input  logic [31:0] jump_address_backwards_in
);

    logic [31:0] pc,pc_next;
    
   always_comb begin

        pc_next = pc + 32'd4;
        status_forwards_out = pipeline_status::VALID;

        case (status_backwards_in)

            pipeline_status::STALL: begin
                pc_next = pc;
                status_forwards_out = pipeline_status::VALID;
            end

            pipeline_status::JUMP: begin
                pc_next = jump_address_backwards_in;
                status_forwards_out = pipeline_status::BUBBLE;
            end

            pipeline_status::READY: begin
                pc_next = pc + 32'd4;
                status_forwards_out = pipeline_status::VALID;
            end

            default: begin
                pc_next = pc + 32'd4;
                status_forwards_out = pipeline_status::VALID;
            end

        endcase

        // Memory error handling
        if (wb.err) begin
            status_forwards_out = pipeline_status::FETCH_FAULT;
        end

        // Memory not ready yet
        if (!wb.ack) begin
            pc_next = pc;
            status_forwards_out = pipeline_status::BUBBLE;
        end

    end

    always_ff @(posedge clk or posedge rst) begin

        if (rst) begin
            pc <= 32'b0;
        end
        else begin
            pc <= pc_next;
        end

    end

    // Wishbone Read Interface
    assign wb.adr      = pc;
    assign wb.sel      = 4'b1111;
    assign wb.cyc      = 1'b1;
    assign wb.stb      = 1'b1;
    assign wb.we       = 1'b0;
    assign wb.dat_mosi = 32'b0;

    assign instruction_reg_out     = wb.dat_miso;
    assign program_counter_reg_out = pc;

endmodule
      
endmodule
