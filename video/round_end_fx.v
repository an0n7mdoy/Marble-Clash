`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Module Name: round_end_fx
// Description: Round end: the loser's marble cracks, then breaks into 16 flying pieces.
//   All outputs are lined up with curr_x.
//////////////////////////////////////////////////////////////////////////////////
module round_end_fx (
    input         pixclk,
    input  [10:0] nx,                       // next pixel (curr_x + 1)
    input  [10:0] curr_y,
    input  [6:0]  round_cd,                 // game_top clock domain, synced here
    input  [1:0]  my_lives_p,               // already synced to pixclk
    input  [1:0]  opp_lives_p,
    input  [10:0] my_pos_x,
    input  [10:0] my_pos_y,
    input  [10:0] opp_pos_x,
    input  [10:0] opp_pos_y,
    input  [5:0]  my_sx,                    // position inside each 48 x 48 sprite, for nx
    input  [5:0]  my_sy,
    input  [5:0]  opp_sx,
    input  [5:0]  opp_sy,
    output        round_end_o,              // a round-end animation is running
    output        my_lost_o,                // my marble is the one breaking
    output        opp_lost_o,
    output        broken_o,                 // past the crack stage: hide the loser's marble
    output        my_crack,                 // draw a black crack on my marble here
    output        opp_crack,
    output        part_on_o,                // a flying piece covers this pixel
    output [11:0] part_rgb_o
);

// ================= Timing =================
// round_cd comes from game_top's clock: sync it into pixclk like the lives and score.
reg [6:0] round_cd_s1 = 7'd0, round_cd_s2 = 7'd0;
always @(posedge pixclk) begin
    round_cd_s1 <= round_cd;
    round_cd_s2 <= round_cd_s1;
end

wire       round_end   = (round_cd_s2 != 7'd0);
wire [6:0] end_frame   = 7'd120 - round_cd_s2;       // frames since the round ended: 0 .. 119
wire       my_lost     = round_end && (my_lives_p  == 2'd0);
wire       opp_lost    = round_end && (opp_lives_p == 2'd0);
wire       cracking    = (end_frame < 7'd40);        // 0 .. 39: cracks grow
wire       broken      = !cracking;                  // 40 .. : marble gone
wire [2:0] crack_stage = end_frame[5:3] + 3'd1;      // 1 .. 5 while cracking (8 frames each)

// ================= Cracks =================
// 12 x 12 grid over the 48 x 48 sprite (4 px cells). Each cell is one octal digit:
// the stage it cracks at (0 = never)
function [35:0] crack_row;
    input [3:0] r;
    case (r)
        4'd0 : crack_row = 36'b000000000000000101000000000000000000;
        4'd1 : crack_row = 36'b000000000000100000000000000000100000;
        4'd2 : crack_row = 36'b000000000000100000000000000011000000;
        4'd3 : crack_row = 36'b000000000010000000000000011000000000;
        4'd4 : crack_row = 36'b000000011000010000000010010000000000;
        4'd5 : crack_row = 36'b000000011000000001001000000000000000;
        4'd6 : crack_row = 36'b100100000000000001001000000011100000;
        4'd7 : crack_row = 36'b101000000000011000000010011000000100;
        4'd8 : crack_row = 36'b000101000011000000000000010000000101;
        4'd9 : crack_row = 36'b000000100000000000000000101000000101;
        4'd10: crack_row = 36'b000000100000000000000101000000000000;
        4'd11: crack_row = 36'b000000000101000000000000000000000000;
        default: crack_row = 36'd0;
    endcase
endfunction

function [2:0] crack_at;                             // stage of the cell under sprite pixel (sx, sy)
    input [5:0] sx, sy;
    reg   [35:0] row;
    begin
        row      = crack_row(sy[5:2]);
        crack_at = row[(4'd11 - sx[5:2]) * 3 +: 3];
    end
endfunction

// my_sx / my_sy are for the next pixel (nx), like the sprite ROM address,
// so register the result to line it up with the ROM data
wire [2:0] my_cell_stage  = crack_at(my_sx[5:0],  my_sy[5:0]);
wire [2:0] opp_cell_stage = crack_at(opp_sx[5:0], opp_sy[5:0]);
reg my_crack_q = 1'b0, opp_crack_q = 1'b0;
always @(posedge pixclk) begin
    my_crack_q  <= my_lost  && cracking && (my_cell_stage  != 3'd0) && (my_cell_stage  <= crack_stage);
    opp_crack_q <= opp_lost && cracking && (opp_cell_stage != 3'd0) && (opp_cell_stage <= crack_stage);
end

// ================= Flying pieces =================
// 16 pieces: start at the loser's centre, fly out at a fixed speed each,
// fall with gravity: x = cx + vx t,  y = cy + vy t + t^2 / 8
function signed [11:0] piece_vx;                     // px per frame
    input [3:0] k;
    case (k)
        4'd0 : piece_vx =  3;  4'd1 : piece_vx =  3;  4'd2 : piece_vx =  3;  4'd3 : piece_vx =  2;
        4'd4 : piece_vx =  0;  4'd5 : piece_vx = -1;  4'd6 : piece_vx = -2;  4'd7 : piece_vx = -2;
        4'd8 : piece_vx = -4;  4'd9 : piece_vx = -3;  4'd10: piece_vx = -2;  4'd11: piece_vx = -1;
        4'd12: piece_vx =  0;  4'd13: piece_vx =  1;  4'd14: piece_vx =  3;  default: piece_vx = 3;
    endcase
endfunction
function signed [11:0] piece_vy;                     // px per frame, negative = up
    input [3:0] k;
    case (k)
        4'd0 : piece_vy = -2;  4'd1 : piece_vy =  0;  4'd2 : piece_vy =  1;  4'd3 : piece_vy =  1;
        4'd4 : piece_vy =  2;  4'd5 : piece_vy =  1;  4'd6 : piece_vy =  1;  4'd7 : piece_vy = -1;
        4'd8 : piece_vy = -3;  4'd9 : piece_vy = -4;  4'd10: piece_vy = -3;  4'd11: piece_vy = -4;
        4'd12: piece_vy = -5;  4'd13: piece_vy = -5;  4'd14: piece_vy = -5;  default: piece_vy = -3;
    endcase
endfunction

wire [10:0] lost_x    = my_lost ? my_pos_x : opp_pos_x;   // where the loser was
wire [10:0] lost_y    = my_lost ? my_pos_y : opp_pos_y;
wire        flying    = (my_lost || opp_lost) && broken && (end_frame < 7'd100);
wire [6:0]  fly_frame = end_frame - 7'd40;                // frames since it broke: 0 .. 59
wire [11:0] fall_px   = ({5'd0, fly_frame} * {5'd0, fly_frame}) >> 3;   // gravity

wire [15:0] piece_hit;
genvar k;
generate
    for (k = 0; k < 16; k = k + 1) begin : g_part
        reg signed [11:0] piece_x = 12'sd0, piece_y = 12'sd0;  // top-left of piece k (changes once a frame)
        always @(posedge pixclk) begin
            piece_x <= $signed({1'b0, lost_x}) + piece_vx(k) * $signed({5'd0, fly_frame}) - 12'sd4;
            piece_y <= $signed({1'b0, lost_y}) + piece_vy(k) * $signed({5'd0, fly_frame}) + $signed(fall_px) - 12'sd4;
        end
        wire [11:0] off_x = {1'b0, nx}     - piece_x;  // negative wraps to a big number,
        wire [11:0] off_y = {1'b0, curr_y} - piece_y;  // so one "< 8" test covers both sides
        assign piece_hit[k] = flying && (off_x < 12'd8) && (off_y < 12'd8);   // 8 x 8 px piece
    end
endgenerate

// three shades of the loser's colour, registered to line up with curr_x
reg [1:0] piece_shade = 2'd0;
always @(posedge pixclk)
    piece_shade <= |(piece_hit & 16'b1001_0010_0100_1001) ? 2'd1 :
                   |(piece_hit & 16'b0010_0100_1001_0010) ? 2'd2 :
                   |piece_hit                             ? 2'd3 : 2'd0;

wire [11:0] part_rgb = my_lost ? ((piece_shade == 2'd1) ? 12'h4AF : (piece_shade == 2'd2) ? 12'h27C : 12'h9DF)
                               : ((piece_shade == 2'd1) ? 12'hF55 : (piece_shade == 2'd2) ? 12'hA22 : 12'hFAA);

// ================= Outputs =================
assign round_end_o = round_end;
assign my_lost_o   = my_lost;
assign opp_lost_o  = opp_lost;
assign broken_o    = broken;
assign my_crack    = my_crack_q;
assign opp_crack   = opp_crack_q;
assign part_on_o   = (piece_shade != 2'd0);
assign part_rgb_o  = part_rgb;

endmodule
