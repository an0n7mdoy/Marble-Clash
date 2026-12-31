`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: vga
// Description: 1440 x 900 VGA timing, about 60 Hz with a 106.25 MHz pixel clock.
//   Gives drawcon the pixel to draw (curr_x, curr_y) and sends its colour to the pins.
//
//   Horizontal, 1904 clocks : hsync 0 - 151, visible 384 - 1823
//   Vertical, 931 lines     : vsync 0 - 2,   visible 31 - 930
//////////////////////////////////////////////////////////////////////////////////


module vga(
    input         clk,              // pixel clock
    input         rst_n,            // active low
    input  [3:0]  draw_r,           // colour of pixel (curr_x, curr_y)
    input  [3:0]  draw_g,
    input  [3:0]  draw_b,
    output [10:0] curr_x,           // 0 .. 1439, then 0 in the blanking (1440 and 1441 show for one clock each)
    output [10:0] curr_y,           // 0 .. 899, then 0 in the blanking (900 shows for one line)
    output [3:0]  pix_r,
    output [3:0]  pix_g,
    output [3:0]  pix_b,
    output        hsync,
    output        vsync
);

// ---------------- internal signals ----------------
reg [10:0] hcount;
reg [9:0]  vcount;
reg [10:0] curr_x_r;
reg [10:0] curr_y_r;
reg [3:0]  pix_r_q = 4'd0, pix_g_q = 4'd0, pix_b_q = 4'd0;
reg        hsync_q = 1'b0, vsync_q = 1'b0;

wire line_end  = (hcount == 11'd1903);
wire frame_end = (vcount == 10'd931);

wire hsync_c        = (hcount <= 11'd151);
wire vsync_c        = (vcount <= 10'd2);
wire display_region = (hcount >= 11'd384) && (hcount <= 11'd1823) && (vcount >= 10'd31) && (vcount <= 10'd930);

// ---------------- line and frame counters ----------------
always @(posedge clk) begin
    if (!rst_n)
        hcount <= 11'd0;
    else begin
        if (line_end)
            hcount <= 11'd0;
        else
            hcount <= hcount + 11'd1;
    end
end

// frame_end does not wait for line_end, so vcount = 931 lasts one clock only
always @(posedge clk) begin
    if (!rst_n)
        vcount <= 10'd0;
    else begin
        if (frame_end) begin
            vcount <= 10'd0;
        end else begin
            if (line_end) begin
                vcount <= vcount + 1;
            end
        end
    end
end

// ---------------- pixel position ----------------
always @(posedge clk) begin
    if (!rst_n)
        curr_x_r <= 11'd0;
    else begin
        if ((hcount >= 11'd384) && (hcount <= 11'd1824)) begin
            curr_x_r <= curr_x_r + 11'd1;
        end else begin
            curr_x_r <= 11'd0;
        end
    end
end

always @(posedge clk) begin
    if (line_end) begin
        if ((vcount >= 11'd31) && (vcount <= 11'd930)) begin
            curr_y_r <= curr_y_r + 1;
        end else begin
            curr_y_r <= 11'd0;
        end
    end
end

// ---------------- output registers ----------------
// Colour and syncs all registered on the same edge: the pins change together,
// and drawcon's colour logic gets a full clock.
// Everything is one clock later than hcount/vcount, so the picture doesn't move.
always @(posedge clk) begin
    pix_r_q <= display_region ? draw_r : 4'b0000;
    pix_g_q <= display_region ? draw_g : 4'b0000;
    pix_b_q <= display_region ? draw_b : 4'b0000;
    hsync_q <= hsync_c;
    vsync_q <= vsync_c;
end

assign curr_x = curr_x_r;
assign curr_y = curr_y_r;
assign pix_r  = pix_r_q;
assign pix_g  = pix_g_q;
assign pix_b  = pix_b_q;
assign hsync  = hsync_q;
assign vsync  = vsync_q;

endmodule
