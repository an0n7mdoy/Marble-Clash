`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: game_top
// Description: My marble's physics, driven by the on-board ADXL362 accelerometer,
//   plus the shared tile map and the video output.
//   - 24-bit signed fixed point, 8 fractional bits (1.0 px = 256)
//   - v += a ; pos += v   every 60 Hz tick
//   - friction when there is no tilt on an axis, none at all on ice
//   - speed level (slow / normal / fast, shared by both boards) sets the
//     acceleration, friction and dash speed
//   - game flow (menu, rounds, victory) comes from game_fsm: physics runs only in S_PLAY
//
//   Each board simulates only its own marble (my_*). The other one (opp_*) arrives over
//   the link, so a collision is worked out twice, once by each board for its own marble.
//
//   TICK_DIV = clk_hz / 60. The default is for 100 MHz; top.v runs this module at
//   50 MHz and passes 833333.
//////////////////////////////////////////////////////////////////////////////////

module game_top #(
    parameter integer TICK_DIV = 1666667,   // 100 MHz / 60 Hz
    parameter         INVERT_X = 1,         // flip tilt direction if it feels backwards
    parameter         INVERT_Y = 0,
    parameter         SWAP_XY  = 1          // swap sensor axes if board orientation differs
)(
    input                    clk,
    input                    pixclk,        // 106.25 MHz pixel clock, for the video modules
    input                    rst_n,         // active low
    input                    player,        // 0 = player 0 (starts left), 1 = player 1 (starts right)
    input             [4:0]  btn,           // [2] BTNL = dash, [3] BTNR = recalibrate
    // game flow, from game_fsm (states in game_states.vh)
    input             [2:0]  state,
    input             [8:0]  timer,         // COUNT / ROUND / VICT countdown, in ticks
    input                    match_over,    // someone reached 5
    input                    respawn_t,     // flips on every new round / new match: respawn
    input             [1:0]  speed,         // 0 = slow, 1 = normal, 2 = fast (same on both boards)
    output reg               tick,          // 60 Hz enable, also times game_fsm
    // my marble, sent to the other board
    input             [2:0]  my_score,      // my score, kept by player 0's game_fsm
    output            [10:0] my_pos_x, my_pos_y,
    output reg signed [23:0] my_vel_x, my_vel_y,   // before any collision response
    output reg               my_hit,
    output reg        [1:0]  my_lives,
    output reg        [7:0]  my_dash_cd,
    output                   my_flash,
    // the other board's marble, from the link
    input             [2:0]  opp_score,
    input             [10:0] opp_pos_x, opp_pos_y,
    input      signed [23:0] opp_vel_x, opp_vel_y,
    input                    opp_hit,
    input             [1:0]  opp_lives,
    input             [7:0]  opp_dash_cd,
    input                    opp_flash,
    // map editing and map sync
    input                    map_key,       // a map key is held
    input             [3:0]  map_row,
    input             [4:0]  map_col,
    input             [1:0]  map_reset_t,   // {other board, mine} toggle bits: a flip of either = reset
    input                    pcb_ok,        // a map PCB is plugged into either board
    input                    map_wr,        // the PCB board's map arrived: copy it
    input             [359:0] rx_map,
    output            [359:0] map_out,      // my map, streamed to the other board when I have the PCB
    // accelerometer SPI
    input                    ACL_MISO,
    output                   ACL_MOSI,
    output                   ACL_SCLK,
    output                   ACL_CSN,
    // VGA
    output            [3:0]  pix_r,
    output            [3:0]  pix_g,
    output            [3:0]  pix_b,
    output                   hsync,
    output                   vsync
);

`include "game_states.vh"

//------------------------------------------------------------------
// Constants
//------------------------------------------------------------------
// tile types, must match tile_map.v (0 = floor)
localparam [1:0] T_WALL = 2'd1, T_LAVA = 2'd2, T_ICE = 2'd3;

// marble states, see the marble FSM below
localparam [1:0] M_READY = 2'd0, M_DASHING = 2'd1, M_COOLDOWN = 2'd2, M_DEAD = 2'd3;

// limits for the marble's centre (1.0 px = 256): a radius of 24 px inside the arena
localparam signed [23:0] X_MIN  = 24'sd6144;    // 24 px
localparam signed [23:0] X_MAX  = 24'sd362496;  // 1440-24 px
localparam signed [23:0] Y_MIN  = 24'sd31744;   // 100+24 px
localparam signed [23:0] Y_MAX  = 24'sd224256;  // 900-24 px

localparam signed [23:0] HIT_DIST_SQ = 24'sd2500; // 50^2: marbles touch within 50 px

// tilt shaping, in sensor counts
localparam signed [8:0] DEADZONE = 9'sd3;
localparam signed [8:0] TILT_MAX = 9'sd48;

// acceleration multiplier for each speed level; keep each at 22 or less
// full tilt = 45 counts * MUL / 256 px/frame^2: 1 -> 0.18, 2 -> 0.35, 5 -> 0.88
localparam signed [5:0] MUL_SLOW = 6'sd1,
                        MUL_NORM = 6'sd2,
                        MUL_FAST = 6'sd5;

// dash speed for each speed level, 256 = 1 px/frame.
// Keep each at 8000 or less (dash_vx / dash_vy are 14-bit signed).
localparam [12:0] DASH_SLOW = 13'D2600,     // ~10 px/frame
                  DASH_NORM = 13'd3600,     // ~14 px/frame
                  DASH_FAST = 13'd7800;     // ~30 px/frame

// friction when there is no tilt: each frame v loses v / 2^FRIC_*, so a bigger
// number = less friction (slides further).
//   4 -> keeps 15/16   5 -> 31/32   6 -> 63/64   7 -> 127/128   8 -> 255/256
localparam [3:0] FRIC_SLOW = 4'd7,
                 FRIC_NORM = 4'd5,
                 FRIC_FAST = 4'd4;

// default map: loaded at power-up and by BTNR in map config (localparam: a reg initialiser must be constant)
// 2 bits per tile, index = row * 18 + col, so column 0 is on the RIGHT of each constant.
// The rows are symmetric, so the pictures read the same both ways.
// Picture: . floor   # wall   L lava   I ice
localparam [359:0] MAP_DEFAULT = {
        36'hA401A401A,   //[359:324] 9  LL#....#LL#....#LL
        36'h8003FC002,   //[323:288] 8  L......IIII......L
        36'h404000101,   //[287:252] 7  #...#........#...#
        36'h8143FC142,   //[251:216] 6  L..##..IIII..##..L
        36'h4001A4001,   //[215:180] 5  #......#LL#......#
        36'h4001A4001,   //[179:144] 4  #......#LL#......#
        36'h8143FC142,   //[143:108] 3  L..##..IIII..##..L
        36'h404000101,   //[107:72 ] 2  #...#........#...#
        36'h8003FC002,   //[71 :36 ] 1  L......IIII......L
        36'hA401A401A    //[35 :0  ] 0  LL#....#LL#....#LL
    };

//------------------------------------------------------------------
// Signals
//------------------------------------------------------------------
// game flow
wire playing  = (state == S_PLAY);
wire map_edit = (state == S_EDIT);
wire paused   = (state == S_MENU) || map_edit;

// one-clock pulse when respawn_t flips: every new round and new match
// (player 0 decides, player 1 copies it)
reg  respawn_t_q = 1'b0;
wire respawn     = respawn_t ^ respawn_t_q;

// 60 Hz tick
reg [20:0] tick_cnt;
reg [2:0]  tick_sr;
wire       move_en = tick_sr[2];    // position step, 3 clocks after tick

// tile map
reg  [359:0] map = MAP_DEFAULT;
wire [7:0]   tile_idx = map_row * 5'd18 + map_col;
reg          map_key_q;             // map_key at the last tick in map config
reg  [1:0]   map_reset_t_q = 2'b00;
// each bit checked on its own, so both players pressing at once still resets
wire         map_reset = |(map_reset_t ^ map_reset_t_q);

// accelerometer and its zero point
wire signed [7:0] acl_x, acl_y;
reg  signed [7:0] zero_x = 8'sd0, zero_y = 8'sd0;
reg               btnr_prev = 1'b0;

// tilt with the zero point removed (cal), axes swapped (swp), then direction fixed (tilt)
wire signed [8:0] cal_x  = acl_x - zero_x;
wire signed [8:0] cal_y  = acl_y - zero_y;
wire signed [8:0] swp_x  = SWAP_XY ? cal_y : cal_x;
wire signed [8:0] swp_y  = SWAP_XY ? cal_x : cal_y;
wire signed [8:0] tilt_x = INVERT_X ? -swp_x : swp_x;
wire signed [8:0] tilt_y = INVERT_Y ? -swp_y : swp_y;

// marble state. The physics works on lives / dash_cd / vel_*; the my_* outputs are
// copies updated on the tick, which is what the other board and game_fsm see.
reg        [1:0]  marble_state = M_READY;
reg        [1:0]  lives = 2'd3;
reg        [7:0]  dash_cd;          // 180 .. 0: dash (above 140), then cooldown
reg        [5:0]  inv_cd;           // ticks of invulnerability left after a hit
reg               dash_prev;        // BTNL at the last tick
reg signed [23:0] pos_x, pos_y;
reg signed [23:0] vel_x, vel_y;

// working values inside the physics block (blocking assignments, not registers to read elsewhere)
reg               dash_start;       // a dash starts on this tick
reg signed [23:0] new_vx,  new_vy;  // this tick's velocity
reg signed [23:0] free_vx, free_vy; // the same, before the collision response

wire my_dashing  = (marble_state == M_DASHING);
wire opp_dashing = (opp_dash_cd > 8'd140);

assign map_out  = map;
assign my_flash = (inv_cd != 0) || (state == S_COUNT);   // invulnerable or getting ready
// integer part of the position goes to the renderer
assign my_pos_x = pos_x[18:8];
assign my_pos_y = pos_y[18:8];

//------------------------------------------------------------------
// 60 Hz physics tick (enable pulse in the clk domain)
//------------------------------------------------------------------
always @(posedge clk) begin
    if (!rst_n) begin
        tick_cnt <= 0;
        tick     <= 0;
    end else if (tick_cnt == TICK_DIV-1) begin
        tick_cnt <= 0;
        tick     <= 1;
    end else begin
        tick_cnt <= tick_cnt + 1;
        tick     <= 0;
    end
end

// move_en comes 3 clocks after tick: vel_x/vel_y hold this tick's velocity and tile_map (1 clock late) has caught up
always @(posedge clk) tick_sr <= {tick_sr[1:0], tick};

always @(posedge clk) respawn_t_q <= respawn_t;

//------------------------------------------------------------------
// Tile map: reset, copy from the other board, or edit from the keypad
//------------------------------------------------------------------
always @(posedge clk) map_reset_t_q <= map_reset_t;

always @(posedge clk) begin
    if (map_reset)   // BTNR in map config on either board: back to the default map
        map <= MAP_DEFAULT;
    else if (map_wr)   // the board with the PCB owns the map: its copy wins
        map <= rx_map;
    else if (tick && map_edit ) begin
        map_key_q <= map_key;
        if (map_key && !map_key_q && map_row < 4'd10 && map_col < 5'd18)   // one step per press, ignore out-of-range
            map[{tile_idx, 1'b0} +: 2] <= map[{tile_idx, 1'b0} +: 2] + 2'd1;   // floor -> wall -> lava -> ice -> floor
    end
end

//------------------------------------------------------------------
// Accelerometer and calibration
//------------------------------------------------------------------
adxl362_ctrl #(.CLK_DIV(25)) acl_inst (
    .clk(clk),
    .rst_n(rst_n),
    .miso(ACL_MISO),
    .mosi(ACL_MOSI),
    .sclk(ACL_SCLK),
    .csn(ACL_CSN),
    .ax(acl_x),
    .ay(acl_y)
);

// Calibration: hold the board flat and still, press BTNR to store the zero point
always @(posedge clk) begin
    btnr_prev <= btn[3];
    if (!rst_n) begin
        zero_x <= 8'sd0;
        zero_y <= 8'sd0;
    end else if (btn[3] && !btnr_prev && !paused) begin   // btn[3] = BTNR
        zero_x <= acl_x;
        zero_y <= acl_y;
    end
end

//------------------------------------------------------------------
// Tilt -> acceleration
//   deadzone 3 counts (~3 deg), saturates at 48 counts (~48 deg).
//   accel_mul = fixed-point units per count (set by the speed level)
//------------------------------------------------------------------
function signed [8:0] shape;
    input signed [8:0] t;
    begin
        if      (t >  TILT_MAX) shape =   TILT_MAX - DEADZONE;
        else if (t >  DEADZONE) shape =   t - DEADZONE;
        else if (t < -TILT_MAX) shape = -(TILT_MAX - DEADZONE);
        else if (t < -DEADZONE) shape =   t + DEADZONE;
        else                    shape = 9'sd0;
    end
endfunction

wire signed [8:0] shaped_x = shape(tilt_x);
wire signed [8:0] shaped_y = shape(tilt_y);
wire tilting_x = (shaped_x != 0);
wire tilting_y = (shaped_y != 0);
wire diagonal  = tilting_x & tilting_y;

// Tilting on both axes: each gets 181/256 (= 1/sqrt 2), so a diagonal is not faster
wire signed [5:0]  accel_mul  = (speed == 2'd0) ? MUL_SLOW :
                                (speed == 2'd2) ? MUL_FAST : MUL_NORM;
wire signed [10:0] acc_x_lin  = shaped_x * accel_mul;
wire signed [10:0] acc_y_lin  = shaped_y * accel_mul;
wire signed [22:0] acc_x_diag = acc_x_lin * 12'sd181;
wire signed [22:0] acc_y_diag = acc_y_lin * 12'sd181;

// Registered: the tilt is only used once per 60 Hz tick, so one clock of delay changes
// nothing, and the calibration -> shape -> x181 multiply chain leaves the physics path.
reg signed [10:0] acc_x = 11'sd0, acc_y = 11'sd0;
reg               tilting_x_q = 1'b0, tilting_y_q = 1'b0;     // lined up with acc_x / acc_y
always @(posedge clk) begin
    acc_x       <= diagonal ? (acc_x_diag >>> 8) : acc_x_lin;
    acc_y       <= diagonal ? (acc_y_diag >>> 8) : acc_y_lin;
    tilting_x_q <= tilting_x;
    tilting_y_q <= tilting_y;
end

//------------------------------------------------------------------
// Friction
//------------------------------------------------------------------
wire [3:0] fric_shift = (speed == 2'd0) ? FRIC_SLOW :
                        (speed == 2'd2) ? FRIC_FAST : FRIC_NORM;

// snap to zero at very low speed. v / 2^sh is rounded away from zero, the same
// for both directions: a plain v >>> sh rounds down, which is 0 for a small
// positive v (the marble would creep right / down forever).
function signed [23:0] friction;
    input signed [23:0] v;
    input [3:0]         sh;
    reg   signed [23:0] d;
    begin
        d = v[23] ? (v >>> sh) : -((-v) >>> sh);
        if (v < 24'sd16 && v > -24'sd16) friction = 24'sd0;
        else                             friction = v - d;
    end
endfunction

//------------------------------------------------------------------
// Dash vector: the tilt direction, scaled to the dash speed.
// No divider or square root: after each tick it starts at 0 and adds the tilt vector
// once per clock until it is as long as the dash speed. That is done long before the next tick.
//------------------------------------------------------------------
wire        [12:0] dash_speed    = (speed == 2'd0) ? DASH_SLOW :
                                   (speed == 2'd2) ? DASH_FAST : DASH_NORM;
wire signed [27:0] dash_speed_sq = $signed({15'd0, dash_speed}) * $signed({15'd0, dash_speed});

reg  signed [13:0] dash_vx, dash_vy;
wire signed [27:0] dash_vec_sq = dash_vx*dash_vx + dash_vy*dash_vy;
always @(posedge clk) begin
    if (tick) begin                                  // start again each tick with the latest tilt
        dash_vx <= 0;
        dash_vy <= 0;
    end else if (dash_vec_sq < dash_speed_sq) begin
        dash_vx <= dash_vx + tilt_x;                 // one step along the tilt
        dash_vy <= dash_vy + tilt_y;
    end
end

//------------------------------------------------------------------
// Marble to marble contact
//------------------------------------------------------------------
wire signed [11:0] dist_x  = $signed({1'b0, opp_pos_x}) - $signed({1'b0, my_pos_x});
wire signed [11:0] dist_y  = $signed({1'b0, opp_pos_y}) - $signed({1'b0, my_pos_y});
wire signed [23:0] dist_sq = dist_x*dist_x + dist_y*dist_y;
wire hit     = (dist_sq <= HIT_DIST_SQ);
wire hit_any = hit || opp_hit;      // either board saw it: the two see slightly different positions

// Touching: no step towards the other marble on an axis it sits along (within ~63 deg of it).
// Its velocity can't be trusted for this: a marble pinned on a wall reports one it never moves at.
wire [11:0] abs_dist_x = dist_x[11] ? -dist_x : dist_x;
wire [11:0] abs_dist_y = dist_y[11] ? -dist_y : dist_y;
wire push_x = hit && ((dist_x > 0 && vel_x > 0) || (dist_x < 0 && vel_x < 0)) && ({abs_dist_x, 1'b0} >= abs_dist_y);
wire push_y = hit && ((dist_y > 0 && vel_y > 0) || (dist_y < 0 && vel_y < 0)) && ({abs_dist_y, 1'b0} >= abs_dist_x);

//------------------------------------------------------------------
// Tile probes: the tile under the centre, and the tiles the marble is about to enter
//------------------------------------------------------------------
// leading edge after this tick's step; 2 points per axis at +-16 px off centre
wire [10:0] next_x = my_pos_x + vel_x[18:8];
wire [10:0] next_y = my_pos_y + vel_y[18:8];
wire [10:0] edge_x = vel_x[23] ? next_x - 11'd25 : next_x + 11'd25;
wire [10:0] edge_y = vel_y[23] ? next_y - 11'd25 : next_y + 11'd25;

wire [1:0] tile_mid, tile_x0, tile_x1, tile_y0, tile_y1;
tile_map map_mid (.clk(clk), .px(my_pos_x),          .py(my_pos_y),          .tile_type(tile_mid), .in_map(), .u(), .v(), .map(map));
tile_map map_x0  (.clk(clk), .px(edge_x),            .py(my_pos_y - 11'd16), .tile_type(tile_x0),  .in_map(), .u(), .v(), .map(map));
tile_map map_x1  (.clk(clk), .px(edge_x),            .py(my_pos_y + 11'd16), .tile_type(tile_x1),  .in_map(), .u(), .v(), .map(map));
tile_map map_y0  (.clk(clk), .px(my_pos_x - 11'd16), .py(edge_y),            .tile_type(tile_y0),  .in_map(), .u(), .v(), .map(map));
tile_map map_y1  (.clk(clk), .px(my_pos_x + 11'd16), .py(edge_y),            .tile_type(tile_y1),  .in_map(), .u(), .v(), .map(map));

wire in_lava = (tile_mid == T_LAVA);
wire on_ice  = (tile_mid == T_ICE);
// shortcut: box-like corners, so it can bounce up to ~6 px before a wall corner; add a centre probe if that shows
wire wall_x  = (tile_x0 == T_WALL) || (tile_x1 == T_WALL);
wire wall_y  = (tile_y0 == T_WALL) || (tile_y1 == T_WALL);

//------------------------------------------------------------------
// Marble FSM and physics. Steps only on a 60 Hz tick in S_PLAY: in every other game state
// the marble is frozen where it is, and on CONTINUE it carries on in the same state.
//   READY   --BTNL while tilting-->              DASHING  (dash_cd = 180)
//   DASHING --40 ticks (dash_cd down to 140)-->  COOLDOWN
//   COOLDOWN --140 ticks (dash_cd down to 0)-->  READY
//   any     --lava, or hit on the last life-->   DEAD     (stops moving)
//   any     --respawn (new round / match)-->     READY
// Invulnerability (inv_cd) is a separate timer: it can run in READY, DASHING or COOLDOWN.
// dash_cd also draws the dash bar and goes to the other board.
//
// Each tick has two steps: tick works out the new velocity, then move_en (3 clocks later)
// moves the marble, once the tile probes have looked up the tiles for that velocity.
//------------------------------------------------------------------
always @(posedge clk) begin
    if (tick) my_lives <= lives;                      // what game_fsm and the other board see

    // new round / new match (respawn_t flipped): back to the start, nothing carried over
    if (!rst_n || respawn) begin
        lives    <= 2'd3;
        my_lives <= 2'd3;                             // so the first frames don't say "0 lives"
        pos_x <= player ? 24'sd314880 : 24'sd51200;   // 1230 / 200 px
        pos_y <= 24'sd128000;                         // 500 px
        vel_x <= 24'sd0;
        vel_y <= 24'sd0;
        marble_state <= M_READY;
        dash_prev    <= 1;
        dash_cd      <= 0;
        inv_cd       <= 0;
        my_hit       <= 0;
        my_dash_cd   <= 0;
    end else if (tick && playing && marble_state != M_DEAD) begin

        // ---- dash and cooldown ----
        dash_start = (marble_state == M_READY) && btn[2] && !dash_prev && (tilting_x_q || tilting_y_q);    // BTNL, new press only
        dash_prev <= btn[2];
        case (marble_state)
            M_READY:    if (dash_start) begin
                            marble_state <= M_DASHING;
                            dash_cd      <= 8'd180;
                        end
            M_DASHING:  begin
                            dash_cd <= dash_cd - 1;
                            if (dash_cd == 8'd141) marble_state <= M_COOLDOWN;
                        end
            M_COOLDOWN: begin
                            dash_cd <= dash_cd - 1;
                            if (dash_cd == 8'd1) marble_state <= M_READY;
                        end
            default:    ;
        endcase

        // ---- hit by a dashing opponent: lose a life ----
        if (!my_dashing && opp_dashing && hit_any && inv_cd == 0) begin
            lives  <= lives - 1;
            inv_cd <= 6'd60;                             // 1 s
            if (lives == 2'd1) marble_state <= M_DEAD;
        end else if (inv_cd != 0) inv_cd <= inv_cd - 1;

        // Collision response, on each axis where I move into the other marble:
        //   I am dashing and it is not: I stop dead on that axis.
        //   Otherwise bounciness e = 0.75, equal masses:
        //   v1' = [(1 - e) v1 + (1 + e) v2] / 2 = (v_me + 7 v_them) / 8

        // ---- X axis ----
        new_vx = on_ice ? vel_x : (tilting_x_q ? (vel_x + acc_x) : friction(vel_x, fric_shift));

        if (dash_start) new_vx = dash_vx;

        free_vx = new_vx;
        if (hit_any && ((dist_x > 0 && new_vx > opp_vel_x) || (dist_x < 0 && new_vx < opp_vel_x))) begin
            if (my_dashing & ~opp_dashing) begin
                new_vx = 0;
            end else begin
                new_vx = (new_vx + (opp_vel_x <<< 3) - opp_vel_x) >>> 3;
            end
        end

        // ---- Y axis ----
        new_vy = on_ice ? vel_y : (tilting_y_q ? (vel_y + acc_y) : friction(vel_y, fric_shift));

        if (dash_start) new_vy = dash_vy;

        free_vy = new_vy;
        if (hit_any && ((dist_y > 0 && new_vy > opp_vel_y) || (dist_y < 0 && new_vy < opp_vel_y))) begin
            if (my_dashing & ~opp_dashing) begin
                new_vy = 0;
            end else begin
                new_vy = (new_vy + (opp_vel_y <<< 3) - opp_vel_y) >>> 3;
            end
        end

        // The other board gets the velocity before the collision response: it needs my
        // incoming speed to work out its own bounce.
        my_vel_x   <= free_vx; my_vel_y <= free_vy;
        vel_x      <= new_vx;  vel_y    <= new_vy;
        my_hit     <= hit;
        my_dash_cd <= dash_cd;
        if (in_lava) begin                           // after the hit above, so lava always wins
            lives        <= 0;
            marble_state <= M_DEAD;
        end
    end else if (move_en && playing && marble_state != M_DEAD) begin
        // each axis on its own: if its step would put the edge in a wall (or off the arena), bounce instead of moving
        if (wall_x || pos_x + vel_x < X_MIN || pos_x + vel_x > X_MAX) vel_x <= -(vel_x >>> 1);
        else if (!push_x)                                             pos_x <= pos_x + vel_x;
        if (wall_y || pos_y + vel_y < Y_MIN || pos_y + vel_y > Y_MAX) vel_y <= -(vel_y >>> 1);
        else if (!push_y)                                             pos_y <= pos_y + vel_y;
    end
end

//------------------------------------------------------------------
// Video
//------------------------------------------------------------------
wire [3:0]  draw_r;
wire [3:0]  draw_g;
wire [3:0]  draw_b;
wire [10:0] curr_x;
wire [10:0] curr_y;

// While the map is being configured, draw both marbles at their start positions
// (player 0 at 200, 500 and player 1 at 1230, 500) so you can see where they will spawn.
// Only the picture changes: the real positions are untouched.
wire [10:0] my_start_x  = player ? 11'd1230 : 11'd200;
wire [10:0] opp_start_x = player ? 11'd200  : 11'd1230;

drawcon drawcon_inst(
    .pixclk(pixclk),
    .curr_x(curr_x),
    .curr_y(curr_y),
    .player(player),
    // marbles
    .my_pos_x(map_edit ? my_start_x   : my_pos_x),
    .my_pos_y(map_edit ? 11'd500      : my_pos_y),
    .my_lives(my_lives),
    .my_score(my_score),
    .my_dash_cd(dash_cd),
    .my_flashing(my_flash),
    .opp_pos_x(map_edit ? opp_start_x : opp_pos_x),
    .opp_pos_y(map_edit ? 11'd500     : opp_pos_y),
    .opp_lives(opp_lives),
    .opp_score(opp_score),
    .opp_dash_cd(opp_dash_cd),
    .opp_flashing(opp_flash && !map_edit),
    // map and screens
    .map(map),
    .map_edit(map_edit),
    .pcb_ok(pcb_ok),
    .dim(state == S_MENU),
    .speed(speed),
    .round_cd(state == S_ROUND ? timer[6:0] : 7'd0),
    .game_over((state == S_VICT) || (state == S_MENU && match_over)),   // victory screen stays behind the menu
    .vic_cd(state == S_VICT ? timer : 9'd0),
    .eth_ok(state != S_LOST),
    .draw_r(draw_r),
    .draw_g(draw_g),
    .draw_b(draw_b)
);

vga vga_inst(
    .clk(pixclk),
    .rst_n(rst_n),
    .draw_r(draw_r),
    .draw_g(draw_g),
    .draw_b(draw_b),
    .curr_x(curr_x),
    .curr_y(curr_y),
    .pix_r(pix_r),
    .pix_g(pix_g),
    .pix_b(pix_b),
    .hsync(hsync),
    .vsync(vsync)
);

endmodule
