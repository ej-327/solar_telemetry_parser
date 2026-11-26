`timescale 1ns / 1ps

module tb_dsp_filter;
    
    //Testbench input signals
    logic       tb_Clock = 1'b0;
    logic       tb_Reset = 1'b1;
    logic       tb_Pkt_Valid = 1'b0;
    logic [15:0] tb_Pkt_Data = 16'd0;
    
    //DUT output signals
    wire [15:0] tb_Filtered_Data;
    wire        tb_Filtered_Val;
    
    
    
     // Design Under Test
    dsp_filter DUT (
        .i_Clock          (tb_Clock),
        .i_Reset          (tb_Reset),
        .i_Pkt_Valid      (tb_Pkt_Valid),
        .i_Pkt_Data       (tb_Pkt_Data),
        .o_Filtered_Data  (tb_Filtered_Data),
        .o_Filtered_Val   (tb_Filtered_Val)
    );
    
    
    
    //100 MHz Clock, 10 ns period
    always #5 tb_Clock = ~tb_Clock;
    
    
    
    task automatic send_sample(
        input logic [15:0]  sample,
        input logic         expected_valid,
        input logic [15:0]  expected_data
    );
        begin
            
            @(negedge tb_Clock);
            tb_Pkt_Data = sample;
            tb_Pkt_Valid = 1'b1;
            
            @(posedge tb_Clock);
            #1;
            
            //Look into tb bug
            $display("DEBUG: Time=%0t Sample=%0d", $time, sample);
            $display("DEBUG: Reset=%b Pkt_Valid=%b", tb_Reset, tb_Pkt_Valid);
            $display("DEBUG: Actual Valid=%b Expected Valid=%b",
                    tb_Filtered_Val, expected_valid);
            $display("DEBUG: Sample Count=%d", DUT.r_Sample_Count);
            
            if (tb_Filtered_Val !== expected_valid)
                $fatal(1, "FAIL: Incorrect filtered valid pulse");
                
            //2nd tb Bug check    
            $display("DEBUG: Actual Data=%0d Expected Data=%0d",
                    tb_Filtered_Data, expected_data);



            $display("DEBUG: Sample 1=%0d", DUT.r_Sample_1);
            $display("DEBUG: Sample 2=%0d", DUT.r_Sample_2);
            $display("DEBUG: Sample 3=%0d", DUT.r_Sample_3);
            $display("DEBUG: Current Sum=%0d", DUT.w_Sum);

            if (tb_Filtered_Data !== expected_data)
                $fatal(1, "FAIL: Incorrect filtered data");
                
            $display("PASS: Input=%0d Output=%0d Valid=%0b", sample, tb_Filtered_Data, tb_Filtered_Val);
            
            @(negedge tb_Clock);
            tb_Pkt_Valid = 1'b0;
            
            @(posedge tb_Clock);
            #1;
            
            if (tb_Filtered_Val !== 1'b0)
                $fatal(1, "FAIL: Valid pulse longer than 1 cycle");
        end
    endtask
    
    
    //Main Tests
    initial begin
    
        $display("Starting DSP Filter Testbench");
        
        //Test 1: Apply synchronous reset
        repeat (3) @(posedge tb_Clock);
        #1;
        
        if (tb_Filtered_Data !== 16'd0 || tb_Filtered_Val !== 1'b0)
            $fatal(1, "FAIL: Reset behavior incorrect");
            
        $display("PASS: Reset behavior");
        
        
        
        @(negedge tb_Clock);
        tb_Reset = 1'b0;
        
        //Test 2: Filter initialization
        send_sample(16'd100, 1'b0, 16'd0);
        send_sample(16'd102, 1'b0, 16'd0);
        send_sample(16'd98, 1'b0, 16'd0);
        send_sample(16'd100, 1'b1, 16'd100);
        
        $display("--------------------------------");
        $display("DSP FILTER INITIAL TEST PASSED");
        $display("--------------------------------");
        
        $finish;
        
    end
        
endmodule
