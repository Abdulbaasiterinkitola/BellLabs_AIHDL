`timescale 1ns/1ps
// ============================================================
// Bell Labs — University of Lagos, Nigeria
// AI Hardware Design League 2026 — Team #63
// DP1 Testbench: tqvp_belllabs_aes128
//
// NIST AES-128 test vector:
//   Key   : 000102030405060708090a0b0c0d0e0f
//   Plain : 00112233445566778899aabbccddeeff
//   Cipher: 69c4e0d86a7b04300d8a2e5ad8cf4c3f
// ============================================================

module tb_aes128;

    // ── DUT port declarations ─────────────────────────────
    reg         clk;
    reg         rst_n;
    reg  [7:0]  ui_in;
    wire [7:0]  uo_out;
    reg  [5:0]  address;
    reg  [31:0] data_in;
    reg  [1:0]  data_write_n;
    reg  [1:0]  data_read_n;
    wire [31:0] data_out;
    wire        data_ready;
    wire        user_interrupt;

    // ── Instantiate DUT ───────────────────────────────────
    tqvp_belllabs_aes128 dut (
        .clk            (clk),
        .rst_n          (rst_n),
        .ui_in          (ui_in),
        .uo_out         (uo_out),
        .address        (address),
        .data_in        (data_in),
        .data_write_n   (data_write_n),
        .data_read_n    (data_read_n),
        .data_out       (data_out),
        .data_ready     (data_ready),
        .user_interrupt (user_interrupt)
    );

    // ── Clock: 8ns high + 8ns low = 16ns period (~64MHz) ─
    initial clk = 0;
    always #8 clk = ~clk;

    // ── Waveform dump ─────────────────────────────────────
    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_aes128);
    end

    // ── 32-bit write task ─────────────────────────────────
    task write32;
        input [5:0]  addr;
        input [31:0] data;
        begin
            @(negedge clk);
            address      = addr;
            data_in      = data;
            data_write_n = 2'b10; // 32-bit write
            data_read_n  = 2'b11; // no read
            @(posedge clk); #1;
            data_write_n = 2'b11; // release bus
            data_read_n  = 2'b11;
        end
    endtask

    // ── 32-bit read task ──────────────────────────────────
    task read32;
        input  [5:0]  addr;
        output [31:0] rdata;
        begin
            @(negedge clk);
            address      = addr;
            data_write_n = 2'b11; // no write
            data_read_n  = 2'b10; // 32-bit read
            @(posedge clk); #1;
            rdata       = data_out;
            data_read_n = 2'b11; // release bus
        end
    endtask

    // ── Result storage ────────────────────────────────────
    reg [31:0] cipher0, cipher1, cipher2, cipher3;
    reg [31:0] status;
    integer    i;

    // ── Main test sequence ────────────────────────────────
    initial begin

        // Initialise all inputs
        rst_n        = 0;
        ui_in        = 8'h00;
        address      = 6'h00;
        data_in      = 32'h00000000;
        data_write_n = 2'b11;
        data_read_n  = 2'b11;

        // Assert reset for 5 clock cycles
        // rst_n=0 means reset is ACTIVE (active-low)
        repeat(5) @(posedge clk);
        #1;
        rst_n = 1; // Release reset — chip now running
        repeat(2) @(posedge clk);

        // ── Step 1: Write 128-bit AES key ─────────────────
        // Key: 000102030405060708090a0b0c0d0e0f
        write32(6'h00, 32'h00010203); // KEY_W0 bits [31:0]
        write32(6'h04, 32'h04050607); // KEY_W1 bits [63:32]
        write32(6'h08, 32'h08090a0b); // KEY_W2 bits [95:64]
        write32(6'h0C, 32'h0c0d0e0f); // KEY_W3 bits [127:96]

        // ── Step 2: Write 128-bit plaintext ───────────────
        // Plaintext: 00112233445566778899aabbccddeeff
        write32(6'h10, 32'h00112233); // PLAIN_W0 bits [31:0]
        write32(6'h14, 32'h44556677); // PLAIN_W1 bits [63:32]
        write32(6'h18, 32'h8899aabb); // PLAIN_W2 bits [95:64]
        write32(6'h1C, 32'hccddeeff); // PLAIN_W3 bits [127:96]

        // ── Step 3: Write CTRL START ───────────────────────
        // Address 6'h20, bit[0]=1 triggers encryption
        write32(6'h20, 32'h00000001);

        // ── Step 4: Wait 15 cycles (10 rounds + margin) ───
        repeat(15) @(posedge clk);

        // ── Step 5: Poll STATUS until DONE ────────────────
        // STATUS at address 6'h24
        // bit[0]=DONE, bit[1]=BUSY
        status = 32'h0;
        for (i = 0; i < 20; i = i + 1) begin
            read32(6'h24, status);
            if (status[0] == 1'b1) i = 99; // DONE — exit loop
        end

        if (status[0] !== 1'b1) begin
            $display("TIMEOUT: STATUS DONE bit never went high");
            $finish;
        end

        // ── Step 6: Read 128-bit ciphertext ───────────────
        read32(6'h28, cipher0); // CIPHER_W0 bits [31:0]
        read32(6'h2C, cipher1); // CIPHER_W1 bits [63:32]
        read32(6'h30, cipher2); // CIPHER_W2 bits [95:64]
        read32(6'h34, cipher3); // CIPHER_W3 bits [127:96]

        // ── Step 7: Compare and report ────────────────────
        $display("============================================");
        $display("Bell Labs AES-128 NIST Test Vector Check");
        $display("============================================");
        $display("Expected: 69c4e0d8  6a7b0430  d8cdb780  70b4c55a");
        $display("Got:      %08h  %08h  %08h  %08h",
                  cipher0, cipher1, cipher2, cipher3);
        $display("--------------------------------------------");

        if (cipher0 === 32'h69c4e0d8 &&
            cipher1 === 32'h6a7b0430 &&
            cipher2 === 32'hd8cdb780 &&
            cipher3 === 32'h70b4c55a) begin
            $display("TEST PASSED — AES-128 output matches NIST vector");
        end else begin
            $display("TEST FAILED — output does not match NIST expected");
        end

        $display("============================================");
        $finish;
    end

endmodule