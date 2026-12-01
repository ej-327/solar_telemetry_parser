`timescale 1ns / 1ps

module alarm_guard (

    input wire          i_Clock,
    input wire          i_Reset,
    input wire [3:0]    i_Fault_Vec,
    
    output reg [3:0]    o_Fault_Latched,
    output wire         o_Alarm_Any
);

    //Alarm if any fault has been recorded
    assign o_Alarm_Any = |o_Fault_Latched;


    //Sticky fault register
    always @(posedge i_Clock) begin
    
        if (i_Reset) begin
            
            o_Fault_Latched <= 4'b0000;
        
        end
        else begin
        
            o_Fault_Latched <= o_Fault_Latched | i_Fault_Vec;
            
        end
    end



endmodule
