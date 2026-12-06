`timescale 1ns / 1ps

module tb_alarm_guard;

    logic           tb_Clock = 1'b0;
    logic           tb_Reset = 1'b1;
    logic [3:0]     tb_Fault_Vec = 4'b0000;
    
    wire [3:0]      tb_Fault_Latched;
    wire            tb_Alarm_Any;
    
    //Design Under Test
    alarm_guard DUT (
        .i_Clock            (tb_Clock),
        .i_Reset            (tb_Reset),
        .i_Fault_Vec        (tb_Fault_Vec),
        .o_Fault_Latched    (tb_Fault_Latched),
        .o_Alarm_Any        (tb_Alarm_Any)
    );
    
    always #5 tb_Clock = ~tb_Clock;
    
    //Check expected fault status
    task automatic check_faults(
    
        input logic [3:0]   expected_faults,
        input logic         expected_alarm
        
    );
        begin  
        
            if (tb_Fault_Latched !== expected_faults || tb_Alarm_Any !== expected_alarm)
                $fatal(1, "FAIL: Expected=%b Alarm=&b, Actual=%b Alarm=%b", expected_faults, expected_alarm, tb_Fault_Latched, tb_Alarm_Any);
                
            $display("PASS: Faults=%b Alarm=%b", tb_Fault_Latched, tb_Alarm_Any);
            
        end
    endtask
    
    
    
    initial begin
    
        $display("Alarm Guard Testbench Initializing");
        
        
        
        
        //Test 1: Synchronous Reset
        repeat (2) @(posedge tb_Clock);
        #1;
        check_faults(4'b0000, 1'b0);
        
        @(negedge tb_Clock);
        tb_Reset = 1'b0;
        
        
        
        
        //Test 2: Capture one-cycle fault
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0001;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b0001, 1'b1);
        
        
        
        
        //Test 3: Fault must remain stored
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0000;
        
        @(posedge tb_Clock);
        check_faults(4'b0001, 1'b1);
        
        
        
        
        //Test 4: Capture another fault
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0100;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b0101, 1'b1);
        
        
        
        
        //Test 5: Extended fault persistence
        
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0000;
        
        repeat (5) begin
            @(posedge  tb_Clock);
            #1;
            check_faults(4'b0101, 1'b1);
        end
        
        $display("PASS: Extended fault persistence");
        
        
        
        
        
        //Test 6: Independent fault channels
        
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0010;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b0111, 1'b1);
        
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b1000;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b1111, 1'b1);
        
        $display("PASS: All four fault channels captured");
        
        
        
        
        
        //Test 7: Reset priority
        
        @(negedge tb_Clock);
        tb_Reset = 1'b1; 
        tb_Fault_Vec = 4'b111;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b0000, 1'b0);
        
        //Release reset
        @(negedge tb_Clock);
        tb_Reset = 1'b0;
        tb_Fault_Vec = 4'b0000;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b0000, 1'b0);
        
        $display("PASS: Reset priority");
        
        
        
        //Test 8: Simultaneous faults
        
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b1010;
        
        @(posedge tb_Clock);
        #1; 
        check_faults(4'b1010, 1'b1);
        
        @(negedge tb_Clock);
        tb_Fault_Vec = 4'b0000;
        
        @(posedge tb_Clock);
        #1;
        check_faults(4'b1010, 1'b1);
        
        $display("PASS:Simultaneous fault capture");
        
        
        $display("--------------------------------");
        $display("ALARM GUARD REGRESSION SUMMARY");
        $display("Tests Passed: 8/8");
        $display("RESULT: ALL TESTS PASSED");
        $display("--------------------------------");

        $finish;
        
    end
    
endmodule
        
                        
                
                
                
                