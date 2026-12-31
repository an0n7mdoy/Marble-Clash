`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: drawcon
// Description: Works out the colour of every pixel: arena, shadows, dash trails, marbles,
//   effects, information bar, menu and full-screen messages, layered at the end.
//
//   Timing: the ROMs take one clock, so every layer looks up the NEXT pixel
//   (nx = curr_x + 1) and its result is lined up with curr_x on the following clock.
//
//   Suffixes: *_s1 / *_s2 = two-flip-flop synchroniser stages into pixclk,
//             *_p = already synced to pixclk, *_q = one clock late.
//////////////////////////////////////////////////////////////////////////////////

module drawcon #(
    parameter [11:0] KEY = 12'h000          // transparent colour in the sprite
)(
    input         pixclk,                   // same clock as vga and the ROMs
    input  [10:0] curr_x,                   // pixel being drawn, from vga
    input  [10:0] curr_y,
    input         player,                   // 0 = this board is player 0, 1 = player 1
    // my marble
    input  [10:0] my_pos_x,
    input  [10:0] my_pos_y,
    input  [1:0]  my_lives,
    input  [2:0]  my_score,
    input  [7:0]  my_dash_cd,
    input         my_flashing,
    // the opponent's marble
    input  [10:0] opp_pos_x,
    input  [10:0] opp_pos_y,
    input  [1:0]  opp_lives,
    input  [2:0]  opp_score,
    input  [7:0]  opp_dash_cd,
    input         opp_flashing,
    // map and screens
    input  [359:0] map,
    input         map_edit,                 // 1 = map config
    input         pcb_ok,                   // 1 = a map PCB is plugged into either board
    input         dim,                      // 1 = paused: show the menu, dim the rest
    input  [1:0]  speed,                    // 0..2, shown as bars in the menu
    input  [6:0]  round_cd,                 // round-end countdown, 0 = no round end
    input         game_over,                // 1 = show the victory / defeat screen
    input  [8:0]  vic_cd,                   // victory screen countdown
    input         eth_ok,                   // 1 = Ethernet link up (game_fsm not in S_LOST)
    output [3:0]  draw_r,
    output [3:0]  draw_g,
    output [3:0]  draw_b
);

// ================= Pixel position and frame start =================
wire [10:0] nx     = curr_x + 11'd1;        // next pixel's x
wire        in_bar = (curr_y < 11'd100);    // information bar (curr_y is the same for the next pixel)

// vga.v returns curr_y to 0 one line after the last visible line and holds it there
// for the rest of the vertical blanking, so this happens once per frame.
reg  [10:0] prev_y;
always @(posedge pixclk) prev_y <= curr_y;
wire        frame_start = (prev_y != 11'd0) && (curr_y == 11'd0);

// ================= Clock-domain crossing into pixclk =================
// These values are made in game_top's clk domain, but drawn in pixclk.
// Pass them through two flip-flops in pixclk first, so a value changing
// right on a pixclk edge can't upset the drawing logic.

// lives, scores and dash cooldowns
reg [25:0] stat_s1, stat_s2;
always @(posedge pixclk) begin
    stat_s1 <= {my_lives, my_score, opp_lives, opp_score, my_dash_cd, opp_dash_cd};
    stat_s2 <= stat_s1;
end
wire [1:0] my_lives_p    = stat_s2[25:24];
wire [2:0] my_score_p    = stat_s2[23:21];
wire [1:0] opp_lives_p   = stat_s2[20:19];
wire [2:0] opp_score_p   = stat_s2[18:16];
wire [7:0] my_dash_cd_p  = stat_s2[15:8];
wire [7:0] opp_dash_cd_p = stat_s2[7:0];

// speed: 0..2 -> 1..3 lit bars in the menu
reg [1:0] speed_s1 = 2'd1, speed_s2 = 2'd1;
always @(posedge pixclk) begin
    speed_s1 <= speed;
    speed_s2 <= speed_s1;
end
wire [1:0] speed_bars = speed_s2 + 2'd1;

// flash: blink 4 frames on / 4 off (7.5 Hz)
reg [1:0] flash_s1, flash_s2;
reg [2:0] blink_cnt = 3'd0;
always @(posedge pixclk) begin
    flash_s1 <= {my_flashing, opp_flashing};
    flash_s2 <= flash_s1;
    if (frame_start) blink_cnt <= blink_cnt + 3'd1;
end
wire my_lit  = flash_s2[1] && blink_cnt[2];
wire opp_lit = flash_s2[0] && blink_cnt[2];

// ================= Arena tiles (arena_draw.v) =================
wire [11:0] bg_rgb;
arena_draw arena_inst (
    .pixclk     (pixclk),
    .curr_x     (curr_x),
    .curr_y     (curr_y),
    .map        (map),
    .frame_start(frame_start),
    .rgb        (bg_rgb)
);

// ================= Marble sprites =================
// The sprite is 48x48, centred on the marble position.

// position inside each sprite, for the next pixel
wire signed [11:0] my_sx  = $signed({1'b0, nx})     - $signed({1'b0, my_pos_x})  + 12'sd24;
wire signed [11:0] my_sy  = $signed({1'b0, curr_y}) - $signed({1'b0, my_pos_y})  + 12'sd24;
wire signed [11:0] opp_sx = $signed({1'b0, nx})     - $signed({1'b0, opp_pos_x}) + 12'sd24;
wire signed [11:0] opp_sy = $signed({1'b0, curr_y}) - $signed({1'b0, opp_pos_y}) + 12'sd24;

// is the pixel inside the 48x48 sprite box? (the round outline comes from the KEY colour)
wire my_in  = (my_sx  >= 0) && (my_sx  < 48) && (my_sy  >= 0) && (my_sy  < 48);
wire opp_in = (opp_sx >= 0) && (opp_sx < 48) && (opp_sy >= 0) && (opp_sy < 48);

// ROM address = row*48 + col inside the box, 0 outside it
wire [11:0] my_addr  = my_in  ? (my_sy[5:0]  * 12'd48 + my_sx[5:0])  : 12'd0;
wire [11:0] opp_addr = opp_in ? (opp_sy[5:0] * 12'd48 + opp_sx[5:0]) : 12'd0;

wire [11:0] my_pix, opp_pix;
marble marble_inst (
    .clka (pixclk), .addra(my_addr),  .douta(my_pix),
    .clkb (pixclk), .addrb(opp_addr), .doutb(opp_pix)
);

// delay the inside-the-box flags by one clock, to match the ROM's one-clock delay
reg my_in_q, opp_in_q;
always @(posedge pixclk) begin
    my_in_q  <= my_in;
    opp_in_q <= opp_in;
end

// ---- rolling pattern: a checker painted on the ball, which turns as the marble moves ----
// sphere warp: arc-length position of each sprite pixel on the ball, signed 7-bit {wu, wv}
reg [13:0] warp [0:2303];
initial $readmemh("warp.mem", warp);

reg [13:0] my_warp, opp_warp;
always @(posedge pixclk) begin
    my_warp  <= warp[my_addr];               // same address and 1-clock latency as the marble ROM
    opp_warp <= warp[opp_addr];
end

// rolling: surface coordinate minus distance travelled (sign-extend 7 to 11 bits)
wire [10:0] my_tu  = {{4{my_warp[13]}},  my_warp[13:7]}  - my_pos_x;
wire [10:0] my_tv  = {{4{my_warp[6]}},   my_warp[6:0]}   - my_pos_y;
wire [10:0] opp_tu = {{4{opp_warp[13]}}, opp_warp[13:7]} - opp_pos_x;
wire [10:0] opp_tv = {{4{opp_warp[6]}},  opp_warp[6:0]}  - opp_pos_y;

// wobble: triangle wave 0..7..0 every 64 surface px, bends the square edges
function [10:0] wobble;
    input [10:0] t;
    wobble = t[5] ? {8'd0, ~t[4:2]} : {8'd0, t[4:2]};
endfunction

wire [10:0] my_bu  = my_tu  + wobble(my_tv);
wire [10:0] my_bv  = my_tv  + wobble(my_tu);
wire [10:0] opp_bu = opp_tu + wobble(opp_tv);
wire [10:0] opp_bv = opp_tv + wobble(opp_tu);
wire my_checker  = my_bu[4]  ^ my_bv[4];     // 16 px squares
wire opp_checker = opp_bu[4] ^ opp_bv[4];

// ---- tint: the same sprite, with its channels swapped for each marble ----
wire [11:0] my_blue = {my_pix[3:0],   my_pix[3:0],   my_pix[11:8]};    // {B, B, R}: mine is blue
wire [11:0] opp_red = {opp_pix[11:8], opp_pix[3:0],  opp_pix[3:0]};    // {R, B, B}: the opponent's is red

wire [11:0] my_roll  = my_checker  ? my_blue : ((my_blue >> 1) & 12'h777);   // darken alternate squares
wire [11:0] opp_roll = opp_checker ? opp_red : ((opp_red >> 1) & 12'h777);

// flash colour: each channel halfway to white (c/2 + 8), so it stays the same colour, just lighter
function [11:0] bright;
    input [11:0] p;
    bright = ((p >> 1) & 12'h777) | 12'h888;
endfunction

// ================= Round end: marble cracks and breaks (round_end_fx.v) =================
wire        round_end, my_lost, opp_lost, broken;
wire        my_crack_q, opp_crack_q, part_on;
wire [11:0] part_rgb;
round_end_fx round_fx_inst (
    .pixclk     (pixclk),
    .nx         (nx),
    .curr_y     (curr_y),
    .round_cd   (round_cd),
    .my_lives_p (my_lives_p),
    .opp_lives_p(opp_lives_p),
    .my_pos_x   (my_pos_x),
    .my_pos_y   (my_pos_y),
    .opp_pos_x  (opp_pos_x),
    .opp_pos_y  (opp_pos_y),
    .my_sx      (my_sx[5:0]),
    .my_sy      (my_sy[5:0]),
    .opp_sx     (opp_sx[5:0]),
    .opp_sy     (opp_sy[5:0]),
    .round_end_o(round_end),
    .my_lost_o  (my_lost),
    .opp_lost_o (opp_lost),
    .broken_o   (broken),
    .my_crack   (my_crack_q),
    .opp_crack  (opp_crack_q),
    .part_on_o  (part_on),
    .part_rgb_o (part_rgb)
);

// marble pixel counts only if we're inside its box, the pixel isn't the transparent colour,
// and the marble hasn't already broken into pieces
wire my_opaque  = my_in_q  && (my_pix  != KEY) && !(my_lost  && broken);
wire opp_opaque = opp_in_q && (opp_pix != KEY) && !(opp_lost && broken);

// ================= Marble shadows: soft shadow from a ROM =================
localparam signed [11:0] SH_DX = 12'sd8, SH_DY = 12'sd12;   // shadow offset from the marble

// position inside the 64x40 shadow box, for the next pixel (like my_sx / my_sy)
wire signed [11:0] my_sh_x  = $signed({1'b0,nx})     - $signed({1'b0,my_pos_x})  - SH_DX + 12'sd32;
wire signed [11:0] my_sh_y  = $signed({1'b0,curr_y}) - $signed({1'b0,my_pos_y})  - SH_DY + 12'sd20;
wire signed [11:0] opp_sh_x = $signed({1'b0,nx})     - $signed({1'b0,opp_pos_x}) - SH_DX + 12'sd32;
wire signed [11:0] opp_sh_y = $signed({1'b0,curr_y}) - $signed({1'b0,opp_pos_y}) - SH_DY + 12'sd20;
wire my_sh_in  = (my_sh_x  >= 0) && (my_sh_x  < 64) && (my_sh_y  >= 0) && (my_sh_y  < 40);
wire opp_sh_in = (opp_sh_x >= 0) && (opp_sh_x < 64) && (opp_sh_y >= 0) && (opp_sh_y < 40);

// row*64 + col is just {row, col}: no multiplier. Entry 0 is a clear corner, so 0 = no shadow.
wire [11:0] my_sh_addr  = my_sh_in  ? {my_sh_y[5:0],  my_sh_x[5:0]}  : 12'd0;
wire [11:0] opp_sh_addr = opp_sh_in ? {opp_sh_y[5:0], opp_sh_x[5:0]} : 12'd0;

reg [1:0] shadow_rom [0:2559];
initial $readmemh("shadow.mem", shadow_rom);

reg [1:0] my_sh_raw = 2'd0, opp_sh_raw = 2'd0;
always @(posedge pixclk) begin                  // 1-clock read, same as warp / marble
    my_sh_raw  <= shadow_rom[my_sh_addr];
    opp_sh_raw <= shadow_rom[opp_sh_addr];
end

wire [1:0] my_sh_level  = (my_lost  && broken) ? 2'd0 : my_sh_raw;    // a broken marble has no shadow
wire [1:0] opp_sh_level = (opp_lost && broken) ? 2'd0 : opp_sh_raw;
wire [1:0] sh_level     = (my_sh_level > opp_sh_level) ? my_sh_level : opp_sh_level;   // overlap: darker wins

// brightness left at each shadow level
function [11:0] shade4;
    input [11:0] c;
    input [1:0]  a;
    case (a)
        2'd3: shade4 = (c >> 2) & 12'h333;                          // inner core 25 %
        2'd2: shade4 = ((c >> 1) & 12'h777) + ((c >> 3) & 12'h111); // middle 62.5 %
        2'd1: shade4 = c - ((c >> 2) & 12'h333);                    // outer edge 75 %
        default: shade4 = c;
    endcase
endfunction

wire [11:0] bg_shaded = shade4(bg_rgb, sh_level);

// ================= Dash afterimage trail (dash_trail.v) =================
wire [11:0] trail_rgb;
dash_trail trail_inst (
    .pixclk       (pixclk),
    .nx           (nx),
    .curr_y       (curr_y),
    .frame_start  (frame_start),
    .dim          (dim),
    .map_edit     (map_edit),
    .round_end    (round_end),
    .my_pos_x     (my_pos_x),
    .my_pos_y     (my_pos_y),
    .opp_pos_x    (opp_pos_x),
    .opp_pos_y    (opp_pos_y),
    .my_dash_cd_p (my_dash_cd_p),
    .opp_dash_cd_p(opp_dash_cd_p),
    .bg_rgb       (bg_shaded),
    .rgb          (trail_rgb)
);

// ================= Information bar (top 100 px, info_bar.v) =================
// Player 0 ("P1" on screen) is always on the left and player 1 ("P2") on the right,
// so both boards show the same bar.
wire [1:0] p0_lives   = player ? opp_lives_p   : my_lives_p;
wire [1:0] p1_lives   = player ? my_lives_p    : opp_lives_p;
wire [2:0] p0_score   = player ? opp_score_p   : my_score_p;
wire [2:0] p1_score   = player ? my_score_p    : opp_score_p;
wire [7:0] p0_dash_cd = player ? opp_dash_cd_p : my_dash_cd_p;
wire [7:0] p1_dash_cd = player ? my_dash_cd_p  : opp_dash_cd_p;

wire [11:0] bar_rgb;
info_bar info_bar_inst (
    .clk       (pixclk),
    .x         (nx),
    .y         (curr_y),
    .player    (player),
    .map_edit  (map_edit),
    .p0_lives  (p0_lives),
    .p1_lives  (p1_lives),
    .p0_score  (p0_score),
    .p1_score  (p1_score),
    .p0_dash_cd(p0_dash_cd),
    .p1_dash_cd(p1_dash_cd),
    .rgb       (bar_rgb)
);

// ================= Pause menu (shown while dim = 1, pause_menu.v) =================
wire [11:0] menu_rgb;
wire        menu_on;
pause_menu pause_menu_inst (
    .clk  (pixclk),
    .x    (nx),
    .y    (curr_y),
    .speed(speed_bars),
    .on   (menu_on),
    .rgb  (menu_rgb)
);

// ================= Layering, first part: the game picture =================
// Priority chain. The info bar is always on top (marbles never cover it), then the
// flying pieces, my marble, the opponent's, and last the arena with its trails.
reg [11:0] out_rgb;
always @* begin
    if      (in_bar)       out_rgb = bar_rgb;
    else if (part_on)      out_rgb = part_rgb;                         // flying pieces on top
    else if (my_opaque)    out_rgb = my_crack_q  ? 12'h111 : (my_lit  ? bright(my_roll)  : my_roll);  // black cracks
    else if (opp_opaque)   out_rgb = opp_crack_q ? 12'h111 : (opp_lit ? bright(opp_roll) : opp_roll);
    else                   out_rgb = trail_rgb;
end

// ================= Game end: VICTORY / DEFEAT (end_screen.v) =================
wire        vic_on;
wire [11:0] vic_rgb;
end_screen end_screen_inst (
    .pixclk     (pixclk),
    .curr_x     (curr_x),
    .curr_y     (curr_y),
    .player     (player),
    .game_over  (game_over),
    .vic_cd     (vic_cd),
    .map_edit   (map_edit),
    .my_score_p (my_score_p),
    .opp_score_p(opp_score_p),
    .scene_rgb  (out_rgb),
    .on         (vic_on),
    .rgb        (vic_rgb)
);

// Game end screen over the arena (never over the info bar)
wire [11:0] game_rgb;
assign game_rgb = (vic_on && !in_bar) ? vic_rgb : out_rgb;

// ================= Map config warning (edit_overlay.v) =================
wire        overlay_on;
wire [11:0] overlay_rgb;
edit_overlay overlay_inst (
    .pixclk   (pixclk),
    .nx       (nx),
    .curr_y   (curr_y),
    .map_edit (map_edit),
    .pcb_ok   (pcb_ok),
    .scene_rgb(game_rgb),
    .on       (overlay_on),
    .rgb      (overlay_rgb)
);

// ================= "Ethernet cable not connected" warning (eth_warning.v) =================
// Not in map config, not paused, not on the end screen.
wire        eth_on;
wire [11:0] eth_rgb;
eth_warning eth_warn_inst (
    .pixclk   (pixclk),
    .nx       (nx),
    .curr_y   (curr_y),
    .eth_ok   (eth_ok),
    .show     (!map_edit && !dim && !vic_on),
    .scene_rgb(game_rgb),
    .on       (eth_on),
    .rgb      (eth_rgb)
);

// ================= Layering, last part: warnings and menu over the game picture =================
// Paused: the menu at full brightness on top, everything else at half brightness
wire [11:0] dimmed = (game_rgb >> 1) & 12'h777;

assign {draw_r, draw_g, draw_b} = overlay_on ? overlay_rgb :
                                  eth_on     ? eth_rgb :
                                  dim        ? (menu_on ? menu_rgb : dimmed) : game_rgb;

endmodule
