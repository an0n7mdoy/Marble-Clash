`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Module Name: dash_trail
// Description: Dash afterimage trail: 3 fading ghosts behind each marble while it dashes,
//   mixed over the arena colour bg_rgb. rgb is lined up with curr_x.
//////////////////////////////////////////////////////////////////////////////////
module dash_trail (
    input         pixclk,
    input  [10:0] nx,                       // next pixel (curr_x + 1)
    input  [10:0] curr_y,
    input         frame_start,
    input         dim,                      // 1 = paused
    input         map_edit,
    input         round_end,
    input  [10:0] my_pos_x,
    input  [10:0] my_pos_y,
    input  [10:0] opp_pos_x,
    input  [10:0] opp_pos_y,
    input  [7:0]  my_dash_cd_p,             // dash cooldowns, already synced to pixclk
    input  [7:0]  opp_dash_cd_p,
    input  [11:0] bg_rgb,                   // arena colour under the ghosts
    output [11:0] rgb
);

localparam [11:0] MY_GHOST  = 12'h48F;   // blue, matches the {B,B,R} tint in drawcon
localparam [11:0] OPP_GHOST = 12'hF64;   // red, matches the {R,B,B} tint

// 1. Position history, shifted once per screen frame.
//    Entry 0 = latest; entries 3 / 7 / 11 are used for the ghosts.
//    Frozen while paused or in map edit, so the ghosts don't slide onto the marble.
reg [10:0] my_hist_x [0:11], my_hist_y [0:11], opp_hist_x [0:11], opp_hist_y [0:11];
integer i;
always @(posedge pixclk) begin
    if (frame_start && !dim && !map_edit) begin
        my_hist_x[0]  <= my_pos_x;   my_hist_y[0]  <= my_pos_y;
        opp_hist_x[0] <= opp_pos_x;  opp_hist_y[0] <= opp_pos_y;
        for (i = 1; i < 12; i = i + 1) begin
            my_hist_x[i]  <= my_hist_x[i-1];   my_hist_y[i]  <= my_hist_y[i-1];
            opp_hist_x[i] <= opp_hist_x[i-1];  opp_hist_y[i] <= opp_hist_y[i-1];
        end
    end
end

// 2. Circle test: is pixel (pix_x, pix_y) within a radius of (ghost_x, ghost_y)?
//    Only within +-32 px, so each square is 6-bit x 6-bit.
function ghost_hit;
    input [10:0] pix_x, pix_y, ghost_x, ghost_y;
    input [9:0]  radius_sq;
    reg signed [11:0] dist_x, dist_y;
    reg [5:0]  abs_x, abs_y;
    reg [12:0] dist_sq;                  // 13 bits so the sum can't overflow
    begin
        dist_x  = $signed({1'b0, pix_x}) - $signed({1'b0, ghost_x});
        dist_y  = $signed({1'b0, pix_y}) - $signed({1'b0, ghost_y});
        abs_x   = dist_x[11] ? -dist_x[5:0] : dist_x[5:0];
        abs_y   = dist_y[11] ? -dist_y[5:0] : dist_y[5:0];
        dist_sq = abs_x * abs_x + abs_y * abs_y;
        ghost_hit = (dist_x > -12'sd32) && (dist_x < 12'sd32) &&
                    (dist_y > -12'sd32) && (dist_y < 12'sd32) && (dist_sq < {3'd0, radius_sq});
    end
endfunction

// 3. When each ghost shows: it appears ghost_delay - 1 ticks after the press and goes once
//    it catches up with the marble, ghost_delay ticks after the 40-tick dash ends.
//    cd starts at 180, so 180 - cd = ticks since the press.
function ghost_on;
    input [7:0] cd, ghost_delay;
    reg   [7:0] age;
    begin
        age      = 8'd180 - cd;
        ghost_on = (cd != 8'd0) && (age >= ghost_delay - 8'd1) && (age < ghost_delay + 8'd40);
    end
endfunction

wire trail_ok = !map_edit && !round_end;

// newest ghost r 21 | middle r 18 | oldest r 15
wire my_ghost1  = trail_ok && ghost_on(my_dash_cd_p,  8'd4)  && ghost_hit(nx, curr_y, my_hist_x[3],   my_hist_y[3],   10'd441);
wire my_ghost2  = trail_ok && ghost_on(my_dash_cd_p,  8'd8)  && ghost_hit(nx, curr_y, my_hist_x[7],   my_hist_y[7],   10'd324);
wire my_ghost3  = trail_ok && ghost_on(my_dash_cd_p,  8'd12) && ghost_hit(nx, curr_y, my_hist_x[11],  my_hist_y[11],  10'd225);
wire opp_ghost1 = trail_ok && ghost_on(opp_dash_cd_p, 8'd4)  && ghost_hit(nx, curr_y, opp_hist_x[3],  opp_hist_y[3],  10'd441);
wire opp_ghost2 = trail_ok && ghost_on(opp_dash_cd_p, 8'd8)  && ghost_hit(nx, curr_y, opp_hist_x[7],  opp_hist_y[7],  10'd324);
wire opp_ghost3 = trail_ok && ghost_on(opp_dash_cd_p, 8'd12) && ghost_hit(nx, curr_y, opp_hist_x[11], opp_hist_y[11], 10'd225);

// one-clock delay to line up with the ROM-based bg_rgb
reg my_ghost1_q  = 1'b0, my_ghost2_q  = 1'b0, my_ghost3_q  = 1'b0;
reg opp_ghost1_q = 1'b0, opp_ghost2_q = 1'b0, opp_ghost3_q = 1'b0;
always @(posedge pixclk) begin
    my_ghost1_q  <= my_ghost1;   my_ghost2_q  <= my_ghost2;   my_ghost3_q  <= my_ghost3;
    opp_ghost1_q <= opp_ghost1;  opp_ghost2_q <= opp_ghost2;  opp_ghost3_q <= opp_ghost3;
end

// 4. Shift-only colour mixing: a moved 1/2, 1/4 or 1/8 of the way to b, per channel
function [11:0] mix2;
    input [11:0] a, b;
    mix2 = ((a >> 1) & 12'h777) + ((b >> 1) & 12'h777);
endfunction
function [11:0] mix4;
    input [11:0] a, b;
    mix4 = a - ((a >> 2) & 12'h333) + ((b >> 2) & 12'h333);
endfunction
function [11:0] mix8;
    input [11:0] a, b;
    mix8 = a - ((a >> 3) & 12'h111) + ((b >> 3) & 12'h111);
endfunction

// newest ghost wins where they overlap; your ghosts above the opponent's
wire [11:0] trail_rgb = my_ghost1_q  ? mix2(bg_rgb, MY_GHOST)  :
                        my_ghost2_q  ? mix4(bg_rgb, MY_GHOST)  :
                        my_ghost3_q  ? mix8(bg_rgb, MY_GHOST)  :
                        opp_ghost1_q ? mix2(bg_rgb, OPP_GHOST) :
                        opp_ghost2_q ? mix4(bg_rgb, OPP_GHOST) :
                        opp_ghost3_q ? mix8(bg_rgb, OPP_GHOST) :
                                       bg_rgb;

assign rgb = trail_rgb;

endmodule
