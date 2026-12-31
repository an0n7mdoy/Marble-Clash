`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: adxl362_ctrl
// Description: Minimal SPI master (mode 0) for the ADXL362 on the Nexys4 DDR.
//   1. Waits ~10 ms after reset.
//   2. Writes POWER_CTL (0x2D) = 0x02  -> measurement mode.
//   3. Continuously burst-reads XDATA (0x08) and YDATA (0x09).
//
//   Outputs are the 8-bit signed X/Y registers (range +/-2 g, ~16 mg per LSB).
//   Tilting the board by theta gives roughly 64*sin(theta) counts.
//
//   SCLK frequency = clk / (2*CLK_DIV)  ->  50 MHz / 50 = 1 MHz (max is 8 MHz).
//   All times below are for clk = 50 MHz.
//////////////////////////////////////////////////////////////////////////////////

module adxl362_ctrl #(
    parameter integer CLK_DIV = 25
)(
    input  clk,
    input  rst_n,               // active low
    input  miso,
    output reg mosi,
    output reg sclk,
    output reg csn,
    output reg signed [7:0] ax,     // latest X reading, updated after every burst
    output reg signed [7:0] ay
);

//   POWERUP -> START -> XFER -> END -> GAP -> START -> ...
localparam [2:0] S_POWERUP = 3'd0,      // wait for the sensor to wake up
                 S_GAP     = 3'd1,      // chip select high between transfers
                 S_START   = 3'd2,      // chip select low, first bit out
                 S_XFER    = 3'd3,      // clock xfer_bits bits out and in
                 S_END     = 3'd4;      // chip select high, store the reading

reg [2:0]  state;
reg [19:0] wait_cnt;                    // clocks spent in POWERUP or GAP
reg [15:0] div_cnt;                     // clocks since the last SCLK edge
reg [31:0] tx_shift;                    // bits to send, next one at the top
reg [31:0] rx_shift;                    // bits received, latest one at the bottom
reg [5:0]  bits_left;
reg [5:0]  xfer_bits;                   // length of this transfer
reg        init_done;                   // 0 = the first transfer (the POWER_CTL write)

// synchronise MISO
reg miso_s1, miso_s2;
always @(posedge clk) begin
    miso_s1 <= miso;
    miso_s2 <= miso_s1;
end

always @(posedge clk) begin
    if (!rst_n) begin
        state     <= S_POWERUP;
        wait_cnt  <= 0;
        div_cnt   <= 0;
        tx_shift  <= 0;
        rx_shift  <= 0;
        bits_left <= 0;
        xfer_bits <= 0;
        init_done <= 0;
        mosi      <= 0;
        sclk      <= 0;
        csn       <= 1;
        ax        <= 0;
        ay        <= 0;
    end else begin
        case (state)
            //----------------------------------------------------------
            S_POWERUP: begin
                csn  <= 1;
                sclk <= 0;
                wait_cnt <= wait_cnt + 1;
                if (wait_cnt[19]) begin                 // ~10.5 ms
                    tx_shift  <= {8'h0A, 8'h2D, 8'h02, 8'h00}; // write POWER_CTL = measure
                    xfer_bits <= 6'd24;
                    state     <= S_START;
                end
            end
            //----------------------------------------------------------
            S_START: begin
                csn       <= 0;
                sclk      <= 0;
                mosi      <= tx_shift[31];
                bits_left <= xfer_bits;
                div_cnt   <= 0;
                state     <= S_XFER;
            end
            //----------------------------------------------------------
            S_XFER: begin
                if (div_cnt == CLK_DIV-1) begin
                    div_cnt <= 0;
                    if (!sclk) begin                    // rising edge: sample
                        sclk      <= 1;
                        rx_shift  <= {rx_shift[30:0], miso_s2};
                        bits_left <= bits_left - 1;
                    end else begin                      // falling edge: shift out
                        sclk <= 0;
                        if (bits_left == 0) begin
                            state <= S_END;
                        end else begin
                            tx_shift <= tx_shift << 1;
                            mosi     <= tx_shift[30];    // bit 31 after the shift
                        end
                    end
                end else begin
                    div_cnt <= div_cnt + 1;
                end
            end
            //----------------------------------------------------------
            S_END: begin
                csn  <= 1;
                sclk <= 0;
                mosi <= 0;
                if (!init_done) begin
                    init_done <= 1;
                end else begin
                    ax <= rx_shift[15:8];                  // XDATA
                    ay <= rx_shift[7:0];                   // YDATA
                end
                wait_cnt <= 0;
                state    <= S_GAP;
            end
            //----------------------------------------------------------
            S_GAP: begin                                // CS high between transfers
                csn  <= 1;
                sclk <= 0;
                wait_cnt <= wait_cnt + 1;
                if (wait_cnt[15:0] == 16'hFFFF) begin   // ~1.3 ms
                    tx_shift  <= {8'h0B, 8'h08, 8'h00, 8'h00}; // read from XDATA, 2 bytes
                    xfer_bits <= 6'd32;
                    state     <= S_START;
                end
            end
            default: state <= S_POWERUP;
        endcase
    end
end

endmodule
