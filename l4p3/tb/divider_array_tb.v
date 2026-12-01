`ifndef LAB1_L4P3_TB_DIVIDER_ARRAY_TB_V
`define LAB1_L4P3_TB_DIVIDER_ARRAY_TB_V

`timescale 1ns / 1ps

`include "../l1p4/src/divider_array.v"

module divider_array_tb;

    localparam int N = 4;
    localparam int D = 1;

    // Latest structural input-to-output arrival; see ../TIMING.md.
    localparam int ANALYTICAL_DELAY = (2 * N * N + 6 * N + 2) * D;
    localparam int SETTLE = ANALYTICAL_DELAY + 20;

    reg  [N-1:0] dividend;
    reg  [N-1:0] divisor;
    wire [N-1:0] quotient;
    wire [N-1:0] remainder;

    integer errors;
    integer tests;
    reg     verbose;

    time t_drive;
    time last_change = 0;
    int unsigned measured = 0;
    int unsigned no_change = 0;
    time dly_min, dly_max;
    time dly_sum = 0;

    divider_array #(
        .N(N),
        .D(D)
    ) dut (
        .dividend (dividend),
        .divisor  (divisor),
        .quotient (quotient),
        .remainder(remainder)
    );

    // This measures data-dependent output activity, not the analytical path.
    always @(quotient or remainder) last_change = $time;

    task automatic run_test;
        input [N-1:0] dvd;
        input [N-1:0] dvr;
        reg [N-1:0] exp_q;
        reg [N-1:0] exp_r;
        time dly;
        begin
            exp_q = dvd / dvr;
            exp_r = dvd % dvr;

            // Start every delay measurement from a clean, unknown state.
            dividend = 'x;
            divisor = 'x;
            #(SETTLE);

            dividend = dvd;
            divisor = dvr;
            t_drive = $time;
            #(SETTLE);

            tests = tests + 1;
            if (last_change > t_drive) begin
                dly = last_change - t_drive;
                if (measured == 0 || dly < dly_min) dly_min = dly;
                if (measured == 0 || dly > dly_max) dly_max = dly;
                dly_sum += dly;
                measured++;
            end else begin
                no_change++;
            end

            if (quotient === exp_q && remainder === exp_r) begin
                if (verbose)
                    $display("PASS: %0d / %0d = %0d remainder %0d", dvd, dvr, quotient, remainder);
            end else begin
                errors = errors + 1;
                $display("FAIL: %0d / %0d got q=%0d r=%0d, expected q=%0d r=%0d", dvd, dvr,
                         quotient, remainder, exp_q, exp_r);
            end
        end
    endtask

    integer a, b;
    initial begin
        errors = 0;
        tests = 0;
        verbose = 1'b1;
        dividend = {N{1'b0}};
        divisor = {N{1'b0}};

        $display("TIMING N=%0d D=%0d: analytical bound=%0d ns, settle=%0d ns", N, D,
                 ANALYTICAL_DELAY, SETTLE);

        // Required Lab 4 examples.
        run_test(4'd7, 4'd2);
        run_test(4'd6, 4'd2);
        run_test(4'd9, 4'd4);

        // Directed edge cases. Divide-by-zero is outside the DUT's contract.
        run_test(4'd0, 4'd1);
        run_test(4'd15, 4'd15);
        run_test(4'd15, 4'd13);
        run_test(4'd15, 4'd1);

        // All 16 * 15 valid 4-bit input pairs.
        verbose = 1'b0;
        for (a = 0; a < (1 << N); a = a + 1) begin
            for (b = 1; b < (1 << N); b = b + 1) begin
                run_test(a[N-1:0], b[N-1:0]);
            end
        end

        if (D > 0 && measured > 0 && dly_max > ANALYTICAL_DELAY) begin
            errors = errors + 1;
            $display("FAIL: observed delay %0d ns exceeds analytical bound %0d ns", dly_max,
                     ANALYTICAL_DELAY);
        end

        $display("------------------------------------------------");
        $display("vectors tested : %0d", tests);
        if (errors == 0) $display("correctness    : PASS - q and r match divmod for every vector");
        else $display("correctness    : %0d FAILURE(S)", errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else $display("TEST(S) FAILED");
        $display("------------------------------------------------");

        if (D > 0) begin
            if (measured > 0)
                $display(
                    "OBSERVED DELAY N=%0d: min=%0d avg=%0d max=%0d spread=%0d (%0d changed, %0d no-change)",
                    N, dly_min, dly_sum / time'(measured), dly_max, dly_max - dly_min, measured,
                    no_change);
            else $display("OBSERVED DELAY N=%0d: no output transitions measured", N);
        end

        $finish;
    end

    initial begin
        $dumpfile("sim/divider_array_tb.vcd");
        $dumpvars(0);
    end

endmodule

`endif // LAB1_L4P3_TB_DIVIDER_ARRAY_TB_V
