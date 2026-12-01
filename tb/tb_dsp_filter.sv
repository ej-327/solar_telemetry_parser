`timescale 1ns / 1ps

module tb_dsp_filter;
    
    //Testbench input signals
    logic       tb_Clock = 1'b0;
    logic       tb_Reset = 1'b1;
    logic       tb_Pkt_Valid = 1'b0;
    logic [15:0] tb_Pkt_Data = 16'd0;
    logic       tb_Done = 1'b0;
    
    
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
    
    
    
    //Apply invalid measurement + verify it is ignored
    task automatic reject_sample(
        input logic [15:0] sample,
        input logic [15:0] expected_data
    );
        logic [15:0] saved_1, saved_2, saved_3;
        logic  [1:0] saved_count;
        
        begin
            
            //Save filter history
            saved_1 = DUT.r_Sample_1;
            saved_2 = DUT.r_Sample_2;
            saved_3 = DUT.r_Sample_3;
            saved_count = DUT.r_Sample_Count;
            
            //Data w/out valid pulse
            @(negedge tb_Clock);
            tb_Pkt_Data = sample;
            tb_Pkt_Valid = 1'b0;
            
            //Verify filter ignores for three cycles
            repeat (3) begin 
                
                @(posedge tb_Clock);
                #1;
                
                if (tb_Filtered_Val !== 1'b0)
                    $fatal(1, "FAIL: Invalid sample asserted output valid");
                    
                if (tb_Filtered_Data !== expected_data)
                    $fatal(1, "FAIL: Invalid sample changed filtered data");
                    
                if (DUT.r_Sample_1 !== saved_1 ||
                    DUT.r_Sample_2 !== saved_2 ||
                    DUT.r_Sample_3 !== saved_3 ||
                    DUT.r_Sample_Count !== saved_count)
                    $fatal(1, "FAIL: Invalid sample changed filter history");
            end
        
            $display("PASS: Invalid sample %0d ignored", sample);
            
            @(negedge tb_Clock);
            tb_Pkt_Data = 16'd0;
        end
    endtask
            
    
    
    //Send Sample w/out inserting an idle cycle
    task automatic send_gapless_sample(
        input logic [15:0] sample,
        input logic [15:0] expected_data
    );
        begin
            
            @(negedge tb_Clock);
            tb_Pkt_Data = sample;
            tb_Pkt_Valid = 1'b1;
            
            @(posedge tb_Clock);
            #1;
            
            if (tb_Filtered_Val !== 1'b1)
                $fatal(1, "FAIL: Gapless sample valid not seen");
            
            if (tb_Filtered_Data !== expected_data)
                $fatal(1, "FAIL: Gapless Input=%0d Expected=%0d Actual=%0d", sample, expected_data, tb_Filtered_Data);
                
            $display("PASS: Gapless Input=%0d Output=%0d", sample, tb_Filtered_Data);
        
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
        
        //Test 3: Single sample spike attenuation
        send_sample(16'd500, 1'b1, 16'd200);
        
        //Test 4: Verify average after spike
        send_sample(16'd100, 1'b1, 16'd199);
        
        //Test 5: Invalid measurement must be ignored
        reject_sample(16'd60000, 16'd199);
        
        send_sample(16'd101, 1'b1, 16'd200);
        
        
        //Test 6: Max-Valuse arithmetic and overflow protection
        send_sample(16'd65535, 1'b1, 16'd16559);
        send_sample(16'd65535, 1'b1, 16'd32817);
        send_sample(16'd65535, 1'b1, 16'd49176);
        send_sample(16'd65535, 1'b1, 16'd65535);
        
        $display("PASS: Maximum-value arithmetic and overflow test");
        
        
        $display("DEBUG: Test 7 Start");
        
        //Test 7: Reset Recovery
        
        @(negedge tb_Clock);
        tb_Reset = 1'b1;
        tb_Pkt_Valid = 1'b0;
        
        @(posedge tb_Clock);
        #1;
        
        //Verify reset cleared outputs & state)
        if (tb_Filtered_Data !== 16'd0 || tb_Filtered_Val !== 1'b0 || DUT.r_Sample_1 !== 16'd0 || DUT.r_Sample_2 !== 16'd0 || DUT.r_Sample_3 !== 16'd0 || DUT.r_Sample_Count != 2'd0)
            $fatal(1, "FAIL: Reset did not clear filter state");
        
        $display("PASS: Filter state cleared correctly");
        
        // Release reset
        @(negedge tb_Clock);
        tb_Reset = 1'b0;
        
        $display("DEBUG: Reset Complete");
        // Verify filter must initialize again
        send_sample(16'd10, 1'b0, 16'd0);
        send_sample(16'd20, 1'b0, 16'd0);
        send_sample(16'd30, 1'b0, 16'd0);
        send_sample(16'd40, 1'b1, 16'd25);

        
        $display("PASS: DSP filter reset recovery");
        
        $display("DEGUB: Test 7 complete");
        
        
        
        //Test 8: Back-to-Back Packets
        
        send_gapless_sample(16'd50, 16'd35);
        send_gapless_sample(16'd60, 16'd45);
        send_gapless_sample(16'd70, 16'd55);
        send_gapless_sample(16'd80, 16'd65);
        
        //End consecutive valid signal
        
        @(negedge tb_Clock);
        tb_Pkt_Valid = 1'b0;
        
        @(posedge tb_Clock);
        #1;
        
        if (tb_Filtered_Val !== 1'b0)
            $fatal(1, "FAIL: Valid did not clear after gapless run");
            
        if (tb_Filtered_Data !== 16'd65)
            $fatal(1, "FAIL: last gapless output was lost");
        
        $display("PASS: Back to Back valid packet test");
        
        
        
        
        
        $display("--------------------------------");
        $display("DPS FILTER REGRESSION");
        $display("Test Passed: 8/8");
        $display("RESULT: All tests passed");
        $display("--------------------------------");
        
        tb_Done = 1'b1;
        $finish;
        
    end
     
     
     // Simulation timeout protection
    initial begin
        #1000;

        if (!tb_Done)
            $fatal(1, "TIMEOUT: DSP filter testbench did not finish");

        $finish;
    end
      
endmodule
