`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Module Name: end_screen
// Description: Game end screen, 5 s long, then it stays behind the pause menu.
//   The winning board shows VICTORY (blue rays, gold trophy grows in).
//   The losing board shows DEFEAT (red rays, the trophy cracks and shatters).
//   Both words sit above the pause menu panel (y 250 - 679) and the score line
//   below it, so they stay visible when the menu opens after the 5 s.
//
//   on = the end screen covers the arena; rgb is lined up with curr_x.
//////////////////////////////////////////////////////////////////////////////////
module end_screen (
    input         pixclk,
    input  [10:0] curr_x,
    input  [10:0] curr_y,
    input         player,
    input         game_over,                // game_top clock domain, synced here
    input  [8:0]  vic_cd,                   // game_top clock domain, synced here
    input         map_edit,
    input  [2:0]  my_score_p,               // already synced to pixclk
    input  [2:0]  opp_score_p,
    input  [11:0] scene_rgb,                // the game picture, faded out at the start
    output        on,
    output [11:0] rgb
);

wire [10:0] nx = curr_x + 11'd1;            // next pixel, like in drawcon

// ================= Timing and result =================
// game_over / vic_cd come from game_top's clock: sync them like the scores.
reg       game_over_s1 = 1'b0, game_over_s2 = 1'b0;
reg [8:0] vic_cd_s1 = 9'd0, vic_cd_s2 = 9'd0;
always @(posedge pixclk) begin
    game_over_s1 <= game_over;  game_over_s2 <= game_over_s1;
    vic_cd_s1    <= vic_cd;     vic_cd_s2    <= vic_cd_s1;
end
wire       vic_on    = game_over_s2 && !map_edit;
wire [8:0] vic_frame = 9'd300 - vic_cd_s2;           // frames since it started: 0 .. 300 (stays at 300)

// ---- the result, frozen the moment the screen starts ----
// Scores keep updating while the match is on; once game_over_s2 is high they stop,
// so a score that changes (or is cleared) afterwards can't reach the screen.
reg       lost         = 1'b0;                       // 1 = this board's player lost the match
reg [2:0] my_score_fin = 3'd0, opp_score_fin = 3'd0;
always @(posedge pixclk)
    if (!game_over_s2) begin
        lost          <= (my_score_p != 3'd5);
        my_score_fin  <= my_score_p;
        opp_score_fin <= opp_score_p;
    end
wire [2:0] my_final  = lost ? my_score_fin : 3'd5;   // the winner always has 5
wire [2:0] opp_final = lost ? 3'd5 : opp_score_fin;
wire [2:0] p0_final  = player ? opp_final : my_final;
wire [2:0] p1_final  = player ? my_final  : opp_final;
wire       p1_won    = lost ^ player;                // player 0's board lost, or player 1's board won

// ================= Background and text =================
// ---- light rays: 16 sectors of 22.5 deg round (720, 480), alternating light / dark ----
wire signed [11:0] ray_dx = $signed({1'b0, nx})     - 12'sd720;
wire signed [11:0] ray_dy = $signed({1'b0, curr_y}) - 12'sd480;
wire [11:0] ray_abs_x = ray_dx[11] ? -ray_dx : ray_dx;                      // |dx|
wire [11:0] ray_abs_y = ray_dy[11] ? -ray_dy : ray_dy;                      // |dy|
wire steep_22 = ((ray_abs_y << 2) + ray_abs_y) > (ray_abs_x << 1);          // steeper than ~22.5 deg (tan = 0.4)
wire steep_45 = ray_abs_y > ray_abs_x;                                      // steeper than 45 deg
wire steep_67 = (ray_abs_y << 1) > ((ray_abs_x << 2) + ray_abs_x);          // steeper than ~67.5 deg (tan = 2.5)
wire ray      = steep_22 ^ steep_45 ^ steep_67 ^ ray_dx[11] ^ ray_dy[11];   // flips at every sector edge

// ---- "VICTORY" zoom: 4 sizes centred on (720, 176), one shown at a time ----
wire v1, v2, v3, v4, v4s;
bar_text #(.X0(664), .Y0(168), .SH(1), .LEN(7)) t_v1  (.str("VICTORY"), .x(nx), .y(curr_y), .on(v1));
bar_text #(.X0(608), .Y0(160), .SH(2), .LEN(7)) t_v2  (.str("VICTORY"), .x(nx), .y(curr_y), .on(v2));
bar_text #(.X0(496), .Y0(144), .SH(3), .LEN(7)) t_v3  (.str("VICTORY"), .x(nx), .y(curr_y), .on(v3));
bar_text #(.X0(272), .Y0(112), .SH(4), .LEN(7)) t_v4  (.str("VICTORY"), .x(nx), .y(curr_y), .on(v4));
bar_text #(.X0(288), .Y0(128), .SH(4), .LEN(7)) t_v4s (.str("VICTORY"), .x(nx), .y(curr_y), .on(v4s));

// ---- "DEFEAT": same place and size as the big VICTORY (6 letters, 768 px wide) ----
wire d1, d1s;
bar_text #(.X0(336), .Y0(112), .SH(4), .LEN(6)) t_d   (.str("DEFEAT"), .x(nx), .y(curr_y), .on(d1));
bar_text #(.X0(352), .Y0(128), .SH(4), .LEN(6)) t_ds  (.str("DEFEAT"), .x(nx), .y(curr_y), .on(d1s));

// ---- "P1 WINS 5:3" (score shown P1:P2, like the info bar), below the menu panel ----
wire [7:0]  p0_digit  = 8'h30 + {5'd0, p0_final};      // ASCII digits
wire [7:0]  p1_digit  = 8'h30 + {5'd0, p1_final};
wire [87:0] win_str = {"P", (p1_won ? "2" : "1"), " WINS ", p0_digit, ":", p1_digit};
wire w1, w1s;
bar_text #(.X0(368), .Y0(760), .SH(3), .LEN(11)) t_win  (.str(win_str), .x(nx), .y(curr_y), .on(w1));
bar_text #(.X0(376), .Y0(768), .SH(3), .LEN(11)) t_wins (.str(win_str), .x(nx), .y(curr_y), .on(w1s));

// ================= Trophy =================
// ---- trophy: 16 x 16 cells, 0 = none, 1 = gold, 2 = highlight, 3 = dark gold ----
function [31:0] trophy_row;
    input [3:0] r;
    case (r)
        4'd0 : trophy_row = 32'h05555550;   // ..GGGGGGGGGGGG..
        4'd1 : trophy_row = 32'h56955575;   // GGGHHGGGGGGGGDGG
        4'd2 : trophy_row = 32'h46955571;   // G.GHHGGGGGGGGD.G
        4'd3 : trophy_row = 32'h46955571;   // G.GHHGGGGGGGGD.G
        4'd4 : trophy_row = 32'h16955574;   // .GGHHGGGGGGGGDG.
        4'd5 : trophy_row = 32'h019555C0;   // ...GHGGGGGGGD...
        4'd6 : trophy_row = 32'h00655700;   // ....GHGGGGGD....
        4'd7 : trophy_row = 32'h00155C00;   // .....GGGGGD.....
        4'd8 : trophy_row = 32'h00057000;   // ......GGGD......
        4'd9 : trophy_row = 32'h0001C000;   // .......GD.......
        4'd10: trophy_row = 32'h0001C000;   // .......GD.......
        4'd11: trophy_row = 32'h00057000;   // ......GGGD......
        4'd12: trophy_row = 32'h00555700;   // ....GGGGGGGD....
        4'd13: trophy_row = 32'h03FFFFC0;   // ...DDDDDDDDDD...
        4'd14: trophy_row = 32'h03D557C0;   // ...DDGGGGGGDD...
        default: trophy_row = 32'h03FFFFC0; // ...DDDDDDDDDD...
    endcase
endfunction

// ---- trophy cracks: 3 bits per cell, the stage (1 .. 5) it turns black at, 0 = never ----
//      (picture: G = gold that never cracks, digit = crack stage, . = no trophy)
function [47:0] trophy_crack;
    input [3:0] r;
    case (r)
        4'd0 : trophy_crack = 48'h000001000000;   // ..GGGGG1GGGGGG..
        4'd1 : trophy_crack = 48'h000011018140;   // GGGGGG21GG3GG5GG
        4'd2 : trophy_crack = 48'h0280C0403000;   // G.5GG3GG2GG3GG.G
        4'd3 : trophy_crack = 48'h000600400800;   // G.GG3GGG2GGG4G.G
        4'd4 : trophy_crack = 48'h004003000800;   // .GG4GGG3GGGG4GG.
        4'd5 : trophy_crack = 48'h000023028000;   // ...GGG43GG5GG...
        4'd6 : trophy_crack = 48'h000140800000;   // ....G5GG4GGG....
        4'd7 : trophy_crack = 48'h000000800000;   // .....GGG4GG.....
        4'd8 : trophy_crack = 48'h000004000000;   // ......G4GG......
        4'd9 : trophy_crack = 48'h000005000000;   // .......5G.......
        4'd10: trophy_crack = 48'h000000A00000;   // .......G5.......
        4'd11: trophy_crack = 48'h000005000000;   // ......G5GG......
        4'd12: trophy_crack = 48'h000000A00000;   // ....GGGG5GGG....
        4'd13: trophy_crack = 48'h000028000000;   // ...GGG5GGGGGG...
        4'd14: trophy_crack = 48'h000000140000;   // ...GGGGGG5GGG...
        default: trophy_crack = 48'h000000000000; // ...GGGGGGGGGG...
    endcase
endfunction

// ---- whole trophy: grows 4 px cells (64 px), then 8 (128 px), then 16 (256 px), centred on (720, 480)
//      VICTORY: appears at vic_frame 45 and stays.  DEFEAT: appears at 20, cracks from 60,
//      shakes from 100 and bursts at 120.
wire [8:0]  trophy_age   = lost ? (vic_frame - 9'd20) : (vic_frame - 9'd45);   // frames since it appeared
wire        trophy_show  = lost ? (vic_frame >= 9'd20 && vic_frame < 9'd120) : (vic_frame >= 9'd45);
wire [2:0]  trophy_shift = (trophy_age < 9'd6) ? 3'd2 : (trophy_age < 9'd12) ? 3'd3 : 3'd4;   // cell size = 2^shift px
wire [2:0]  crack_stage  = (vic_frame >= 9'd108) ? 3'd5 : (vic_frame >= 9'd96) ? 3'd4 : (vic_frame >= 9'd84) ? 3'd3 :
                           (vic_frame >= 9'd72)  ? 3'd2 : (vic_frame >= 9'd60) ? 3'd1 : 3'd0;
wire [11:0] shake        = (lost && vic_frame >= 9'd100) ? (vic_frame[1] ? 12'd4 : 12'hFFC) : 12'd0;   // +4 / -4 px

// pixel -> position in the trophy -> cell (left / top of the box = 0, negative wraps)
wire [11:0] trophy_x     = {1'b0, nx}     - (12'd720 - (12'd8 << trophy_shift)) - shake;
wire [11:0] trophy_y     = {1'b0, curr_y} - (12'd480 - (12'd8 << trophy_shift));
wire [11:0] cell_col     = trophy_x >> trophy_shift;
wire [11:0] cell_row     = trophy_y >> trophy_shift;
wire        in_trophy    = (cell_col < 12'd16) && (cell_row < 12'd16);
wire [31:0] row_pix      = trophy_row(cell_row[3:0]);
wire [47:0] row_crack    = trophy_crack(cell_row[3:0]);
wire [1:0]  cell_pix     = in_trophy ? row_pix[(5'd15 - cell_col[3:0]) * 2 +: 2] : 2'd0;
wire [2:0]  cell_crack   = row_crack[(5'd15 - cell_col[3:0]) * 3 +: 3];
wire        cell_cracked = lost && (cell_crack != 3'd0) && (cell_crack <= crack_stage);

// ---- DEFEAT burst: the trophy breaks into 16 pieces of 4 x 4 cells (64 x 64 px).
//      Piece k = row k[3:2], column k[1:0] of the trophy. Each flies at its own speed
//      (in 1/4 px per frame) and falls: x = x0 + vx t / 4,  y = y0 + vy t / 4 + t^2 / 8.
//      Runs 2 pixels ahead (nx2) through 2 registers so the lookup has a clock to itself.
function signed [7:0] piece_vx;                      // 1/4 px per frame
    input [3:0] k;
    case (k)
        4'd0 : piece_vx = -23;  4'd1 : piece_vx =  -4;  4'd2 : piece_vx =   4;  4'd3 : piece_vx =  23;
        4'd4 : piece_vx = -18;  4'd5 : piece_vx = -11;  4'd6 : piece_vx =   8;  4'd7 : piece_vx =  16;
        4'd8 : piece_vx = -13;  4'd9 : piece_vx =  -6;  4'd10: piece_vx =   1;  4'd11: piece_vx =  20;
        4'd12: piece_vx = -20;  4'd13: piece_vx =  -1;  4'd14: piece_vx =   6;  default: piece_vx = 13;
    endcase
endfunction
function signed [7:0] piece_vy;                      // 1/4 px per frame, negative = up
    input [3:0] k;
    case (k)
        4'd0 : piece_vy = -24;  4'd1 : piece_vy = -21;  4'd2 : piece_vy = -18;  4'd3 : piece_vy = -24;
        4'd4 : piece_vy = -14;  4'd5 : piece_vy = -11;  4'd6 : piece_vy = -18;  4'd7 : piece_vy = -14;
        4'd8 : piece_vy =  -5;  4'd9 : piece_vy = -11;  4'd10: piece_vy =  -8;  4'd11: piece_vy =  -5;
        4'd12: piece_vy =  -5;  4'd13: piece_vy =  -2;  4'd14: piece_vy =   2;  default: piece_vy = -5;
    endcase
endfunction

wire        bursting    = vic_on && lost && (vic_frame >= 9'd120);
wire [8:0]  since_burst = vic_frame - 9'd120;        // frames since the burst: 0 .. 180
reg  [7:0]  burst_frame = 8'd0;                      // t, and t^2 / 8 (gravity), shared by all pieces
reg  [12:0] burst_fall  = 13'd0;
wire [15:0] burst_sq    = since_burst[7:0] * since_burst[7:0];
always @(posedge pixclk) begin
    burst_frame <= since_burst[7:0];
    burst_fall  <= burst_sq[15:3];
end

wire [10:0] nx2 = curr_x + 11'd2;                    // 2 pixels ahead: 2 register stages below
wire [15:0] piece_on;
wire [95:0] piece_lx, piece_ly;                      // position inside each piece, 6 bits each
genvar q;
generate
    for (q = 0; q < 16; q = q + 1) begin : g_dpiece
        reg signed [13:0] piece_x = 14'sd0, piece_y = 14'sd0;  // top-left of piece q (changes once a frame)
        always @(posedge pixclk) begin
            piece_x <= 14'sd592 + (q % 4) * 64 + ((piece_vx(q) * $signed({1'b0, burst_frame})) >>> 2);
            piece_y <= 14'sd352 + (q / 4) * 64 + ((piece_vy(q) * $signed({1'b0, burst_frame})) >>> 2) + $signed({1'b0, burst_fall});
        end
        wire [13:0] off_x = {3'd0, nx2}    - piece_x;    // negative wraps to a big number,
        wire [13:0] off_y = {3'd0, curr_y} - piece_y;    // so one "< 64" test covers both sides
        assign piece_on[q] = (off_x < 14'd64) && (off_y < 14'd64);
        assign piece_lx[q*6 +: 6] = off_x[5:0];
        assign piece_ly[q*6 +: 6] = off_y[5:0];
    end
endgenerate

// first piece under this pixel (lowest number wins), then its trophy cell
reg       any_piece;
reg [3:0] hit_k;
reg [5:0] hit_x, hit_y;
integer   j;
always @* begin
    any_piece = 1'b0; hit_k = 4'd0; hit_x = 6'd0; hit_y = 6'd0;
    for (j = 15; j >= 0; j = j - 1)
        if (piece_on[j]) begin
            any_piece = 1'b1; hit_k = j[3:0]; hit_x = piece_lx[j*6 +: 6]; hit_y = piece_ly[j*6 +: 6];
        end
end

reg       pc_hit = 1'b0;                             // stage 1: which trophy cell
reg [3:0] pc_col = 4'd0, pc_row = 4'd0;
always @(posedge pixclk) begin
    pc_hit <= bursting && any_piece;
    pc_col <= {hit_k[1:0], hit_x[5:4]};
    pc_row <= {hit_k[3:2], hit_y[5:4]};
end
wire [31:0] pc_row_pix   = trophy_row(pc_row);
wire [47:0] pc_row_crack = trophy_crack(pc_row);
wire [1:0]  pc_pix       = pc_hit ? pc_row_pix[(5'd15 - pc_col) * 2 +: 2] : 2'd0;
wire [2:0]  pc_crack     = pc_row_crack[(5'd15 - pc_col) * 3 +: 3];

// ================= Output: register everything so it lines up with curr_x =================
// *_txt = text, *_sh = its shadow; vic = "VICTORY", def = "DEFEAT", win = the "WINS" line
reg       ray_q = 1'b0, vic_txt_q = 1'b0, vic_sh_q = 1'b0, win_txt_q = 1'b0, win_sh_q = 1'b0;
reg       def_txt_q = 1'b0, def_sh_q = 1'b0, trophy_crack_q = 1'b0, piece_crack_q = 1'b0;
reg [1:0] trophy_q = 2'd0, piece_q = 2'd0;
always @(posedge pixclk) begin
    ray_q     <= ray;
    vic_txt_q <= !lost && ((vic_frame >= 9'd20 && vic_frame < 9'd26 && v1) ||
                           (vic_frame >= 9'd26 && vic_frame < 9'd32 && v2) ||
                           (vic_frame >= 9'd32 && vic_frame < 9'd38 && v3) ||
                           (vic_frame >= 9'd38 && v4));
    vic_sh_q  <= !lost && (vic_frame >= 9'd38) && v4s;
    def_txt_q <=  lost && (vic_frame >= 9'd190) && d1;
    def_sh_q  <=  lost && (vic_frame >= 9'd190) && d1s;
    win_txt_q <= (lost ? (vic_frame >= 9'd230) : (vic_frame >= 9'd70)) && w1;
    win_sh_q  <= (lost ? (vic_frame >= 9'd230) : (vic_frame >= 9'd70)) && w1s;
    trophy_q       <= trophy_show ? cell_pix : 2'd0;
    trophy_crack_q <= trophy_show && cell_cracked;
    piece_q        <= pc_pix;                        // stage 2 of the pieces
    piece_crack_q  <= pc_crack != 3'd0;              // all cracks show once it has burst
end

// DEFEAT fades in through 4 reds, 6 frames each
wire [11:0] def_col = (vic_frame < 9'd196) ? 12'h411 : (vic_frame < 9'd202) ? 12'h833 :
                      (vic_frame < 9'd208) ? 12'hB44 : 12'hE55;
wire [1:0]  gold_q  = (trophy_q != 2'd0) ? trophy_q       : piece_q;         // whole trophy or a piece
wire        crack_q = (trophy_q != 2'd0) ? trophy_crack_q : piece_crack_q;

// fade: half-dark scene, quarter-dark scene, then the rays (blue to win, red to lose)
wire [11:0] vic_bg  = (vic_frame < 9'd10) ? ((scene_rgb >> 1) & 12'h777) :
                      (vic_frame < 9'd20) ? ((scene_rgb >> 2) & 12'h333) :
                      lost ? (ray_q ? 12'h311 : 12'h200)
                           : (ray_q ? 12'h137 : 12'h014);
wire [11:0] vic_rgb = vic_txt_q      ? 12'hFD3 :     // gold "VICTORY"
                      vic_sh_q       ? 12'h000 :
                      def_txt_q      ? def_col :     // red "DEFEAT"
                      def_sh_q       ? 12'h000 :
                      win_txt_q      ? (lost ? 12'hDDD : 12'hFFF) :   // "P1 WINS 5:3"
                      win_sh_q       ? 12'h000 :
                      (gold_q != 2'd0 && crack_q) ? 12'h111 :         // cracks
                      gold_q == 2'd1 ? 12'hFB0 :     // gold
                      gold_q == 2'd2 ? 12'hFF8 :     // highlight
                      gold_q == 2'd3 ? 12'hA60 :     // dark gold
                                       vic_bg;

assign on  = vic_on;
assign rgb = vic_rgb;

endmodule
