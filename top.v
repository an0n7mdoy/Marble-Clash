`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: top
// Description: Top level of Marble Clash, a two-board game (same bitstream on both
//   boards). Switch sw picks the player: 0 = player 0 ("P1"), 1 = player 1 ("P2").
//   The boards swap their game data over Ethernet, one frame every 1 ms.
//
//   Names: my_*  = this board's player, opp_* = the other board's player,
//          p0_* / p1_* = fixed to player 0 / player 1 on both boards,
//          *_t   = toggle bit (flips once per event, so a lost frame can't lose it).
//
//   7-seg left 4   = good frames received (hex)
//   7-seg right 4  = bad frames received (hex)
//////////////////////////////////////////////////////////////////////////////////
module top (
    // clock, reset and user inputs
    input  wire        CLK100MHZ,
    input              rst,             // active low (CPU_RESETN button)
    input  [4:0]       btn,             // [0] BTNC, [1] BTNU, [2] BTNL, [3] BTNR, [4] BTND
    input              sw,              // player select: 0 = player 0, 1 = player 1
    // VGA
    output [3:0]       pix_r,
    output [3:0]       pix_g,
    output [3:0]       pix_b,
    output             hsync,
    output             vsync,
    // 7-segment display and LEDs
    output wire [6:0]  SEG,
    output wire        DP,
    output wire [7:0]  AN,
    output wire [1:0]  spd_led,         // LD14 LD15: current speed level, 00 slow / 01 normal / 10 fast
    output reg         LED16_B, LED16_G, LED16_R, LED17_B, LED17_G, LED17_R,
    // Ethernet PHY (RMII)
    output wire        ETH_REFCLK,
    output reg         ETH_RSTN = 0,
    output wire        ETH_TXEN,
    output wire [1:0]  ETH_TXD,
    input  wire        ETH_CRSDV,
    input  wire [1:0]  ETH_RXD,
    // accelerometer (SPI)
    input              ACL_MISO,
    output             ACL_MOSI,
    output             ACL_SCLK,
    output             ACL_CSN,
    // map keypad PCB (Pmod JD)
    output wire        JD_SCK, JD_SER, JD_RCLK, JD_LOAD,
    input  wire        JD_MISO
);

    `include "game_states.vh"

    localparam [21:0] LINK_TIMEOUT = 22'd2_500_000;   // 50 ms at 50 MHz

    // ================= Signals =================
    // clocks and reset
    wire        clk, locked, pixclk;
    reg  [15:0] rst_count = 0;

    // synchronised inputs
    reg  [4:0]  btn_s1 = 0, btn_s2 = 0;
    reg         player_s1, player;

    // 1 ms frame timer and 16 ms button sampling
    reg  [15:0] clk_cnt  = 0;          // 0 .. 49,999: clocks within the current 1 ms
    reg  [3:0]  ms_cnt   = 0;          // 0 .. 15: ms within the current button sample
    reg  [4:0]  btn_prev = 0;          // buttons at the last sample
    wire [4:0]  btn_press = btn_s2 & ~btn_prev;

    // toggle bits: each flips once per press and is sent to the other board
    reg         my_pause_t     = 1'b0; // my BTNU
    reg         my_new_game_t  = 1'b0; // my BTNC
    reg         my_edit_t      = 1'b0; // my BTND
    reg         my_map_reset_t = 1'b0; // my BTNR, in map config only (otherwise it recalibrates)
    reg         my_speed_t     = 1'b0; // my BTNR, in the pause menu only
    reg         opp_pause_t     = 1'b0;
    reg         opp_new_game_t  = 1'b0;
    reg         opp_edit_t      = 1'b0;
    reg         opp_map_reset_t = 1'b0;
    reg         opp_speed_t     = 1'b0; // as last seen, to spot a flip

    // marble speed: 0 = slow, 1 = normal, 2 = fast. Shared by both boards
    reg  [1:0]  speed      = 2'd1;
    wire [1:0]  next_speed = (speed == 2'd2) ? 2'd0 : speed + 2'd1;

    // game flow, from game_fsm
    wire [2:0]  state;
    wire [8:0]  state_timer;           // COUNT / ROUND / VICT countdown
    wire [2:0]  p0_score, p1_score;
    wire        match_over, respawn_t, tick;
    wire [2:0]  my_score  = player ? p1_score : p0_score;
    wire [2:0]  opp_score = player ? p0_score : p1_score;

    // my marble, from game_top. Positions are packed {x, y}
    wire [21:0]        my_pos;
    wire signed [23:0] my_vel_x, my_vel_y;
    wire               my_hit;
    wire [7:0]         my_dash_cd;
    wire [1:0]         my_lives;
    wire               my_flash;

    // the other board's marble, from its last good frame
    reg  [21:0]        opp_pos;
    reg  signed [23:0] opp_vel_x, opp_vel_y;
    reg                opp_hit;
    reg  [7:0]         opp_dash_cd;
    reg  [1:0]         opp_lives = 2'd3;
    reg                opp_flash = 1'b0;

    // map keypad and map sync
    wire         key_any;
    wire [3:0]   key_row;
    wire [4:0]   key_col;
    wire         pcb_present;
    reg          map_key;              // a map key is held on my PCB
    reg  [3:0]   map_row;
    reg  [4:0]   map_col;
    wire [359:0] map_out;

    // Ethernet receive
    wire         rx_ok, rx_bad;
    wire [471:0] rx_payload;
    reg  [15:0]  good_count = 0, bad_count = 0;
    reg  [21:0]  quiet_cnt = LINK_TIMEOUT;   // clocks since the last good frame

    // Only the map owner edits; the other board copies the map out of the frames
    wire map_wr    = rx_ok && rx_payload[109] && !pcb_present;
    wire link_lost = (quiet_cnt == LINK_TIMEOUT);

    // ================= Clocks and reset =================
    // Clocking Wizard IP: clk_out1 = 50 MHz, clk_out2 = 50 MHz at 135 deg (to the PHY),
    // clk_out3 = 106.25 MHz pixel clock
    clk_wiz_0 clocks (
        .clk_in1  (CLK100MHZ),
        .clk_out1 (clk),
        .clk_out2 (ETH_REFCLK),
        .clk_out3 (pixclk),
        .locked   (locked)                  // high once the clocks are stable
    );

    // Hold the PHY in reset until the clocks are stable, then 1 ms more.
    // ETH_RSTN also acts as the reset for this whole design: TX/RX flush any
    // junk state from before 'locked' within ~1000 clocks, well inside that 1 ms.
    always @(posedge clk)
        if (!locked) begin
            rst_count <= 0;
            ETH_RSTN  <= 0;
        end else if (rst_count != 50_000)
            rst_count <= rst_count + 1;
        else
            ETH_RSTN  <= 1;

    // ================= Buttons and player switch =================
    // Synchronise the buttons and the player switch to clk
    always @(posedge clk) begin
        btn_s1    <= btn;
        btn_s2    <= btn_s1;
        player_s1 <= sw;
        player    <= player_s1;
    end

    // 1 ms timer: paces the Ethernet frames and the button sampling
    always @(posedge clk)
        clk_cnt <= (clk_cnt == 49_999) ? 0 : clk_cnt + 1;

    // Buttons, sampled every 16 ms (slower than any bounce).
    // btn_press = down now, up at the last sample.
    //   BTNU = pause / CONTINUE      BTNC = START NEW GAME (menu)
    //   BTND = map config (menu)     BTNL = dash (in game_top)
    //   BTNR = recalibrate (in game_top) / reset map (map config) / next speed (pause menu)
    // game_fsm turns a flip of either board's toggle bit into one request and ignores it
    // in states where it means nothing.
    always @(posedge clk) if (clk_cnt == 0) begin   // once per 1 ms
        ms_cnt <= ms_cnt + 1;
        if (ms_cnt == 0) begin                      // every 16 ms
            btn_prev <= btn_s2;
            if (btn_press[1]) my_pause_t    <= ~my_pause_t;
            if (btn_press[0]) my_new_game_t <= ~my_new_game_t;
            if (btn_press[4]) my_edit_t     <= ~my_edit_t;
            if (btn_press[3] && state == S_EDIT) my_map_reset_t <= ~my_map_reset_t;
        end
    end

    // ================= Marble speed: picking it and sharing it =================
    // In the pause menu (S_MENU), each BTNR press moves to the next level:
    // slow -> normal -> fast -> slow. Either player can press it, and the last press
    // wins: a press sets speed here and flips my_speed_t, and when the other board's
    // toggle bit flips we take its speed. BTNR still resets the map in S_EDIT, and
    // recalibrates in play (game_top ignores it in the menu), so the three jobs never clash.
    always @(posedge clk) begin
        if (rx_ok && rx_payload[108] != opp_speed_t) begin
            opp_speed_t <= rx_payload[108];    // the other player picked a speed
            speed       <= rx_payload[87:86];
        end
        if (clk_cnt == 0 && ms_cnt == 0 && state == S_MENU && btn_press[3]) begin   // BTNR, once per press
            speed      <= next_speed;          // I picked a speed (wins over a frame in the same clock)
            my_speed_t <= ~my_speed_t;
        end
    end

    // ================= Map keypad =================
    // Map sync: the board with the map PCB owns the map. Only it edits; it sends its
    // whole map in every frame and the other board copies it. There is only one PCB,
    // and JD_MISO has a pull-down, so a board without it never reports one.
    map_scanner keys (
        .clk    (clk),
        .sck    (JD_SCK),
        .ser    (JD_SER),
        .rclk   (JD_RCLK),
        .load   (JD_LOAD),
        .miso   (JD_MISO),
        .any    (key_any),
        .row    (key_row),
        .col    (key_col),
        .present(pcb_present)
    );

    always @(posedge clk) begin
        map_key <= pcb_present && key_any;
        map_row <= key_row;
        map_col <= key_col;
    end

    // ================= Ethernet transmit: one frame every 1 ms (50,000 clocks) =================
    // Payload bits:
    //   [471:470] zero padding up to a whole byte
    //   Map sync: [469:110] the map, [109] 1 = I own the map
    //   [108] speed toggle
    //   Game flow (player 0's copy is the one used): [107] respawn_t, [106] match_over,
    //     [105:100] scores {p1, p0}, [99:91] state countdown, [90:88] state
    //   [87:86] speed, [85] map reset toggle, [84] flash,
    //   [83] map config toggle, [82] new game toggle, [81] pause toggle,
    //   [80:79] lives, [78:71] dash, [70] hit, [69:46] vel_x, [45:22] vel_y, [21:0] pos {x, y}
    rmii_tx #(.N(59)) tx (
        .clk     (clk),
        .start   (ETH_RSTN && clk_cnt == 0),
        .payload ({2'd0, map_out, pcb_present, my_speed_t,
                   respawn_t, match_over, p1_score, p0_score, state_timer, state,
                   speed, my_map_reset_t, my_flash, my_edit_t, my_new_game_t, my_pause_t,
                   my_lives, my_dash_cd, my_hit, my_vel_x, my_vel_y, my_pos}),
        .tx_en   (ETH_TXEN),
        .txd     (ETH_TXD)
    );

    // ================= Ethernet receive =================
    rmii_rx #(.N(59)) rx (
        .clk     (clk),
        .crs_dv  (ETH_CRSDV),
        .rxd     (ETH_RXD),
        .ok      (rx_ok),
        .bad     (rx_bad),
        .payload (rx_payload)
    );

    // Unpack the other board's data and count good and bad frames
    always @(posedge clk) begin
        if (!ETH_RSTN) begin
            good_count <= 0;
            bad_count  <= 0;
        end else begin
            if (rx_ok) begin
                opp_map_reset_t <= rx_payload[85];
                opp_flash       <= rx_payload[84];
                opp_edit_t      <= rx_payload[83];
                opp_new_game_t  <= rx_payload[82];
                opp_pause_t     <= rx_payload[81];
                opp_lives       <= rx_payload[80:79];
                opp_dash_cd     <= rx_payload[78:71];
                opp_hit         <= rx_payload[70];
                opp_vel_x       <= rx_payload[69:46];
                opp_vel_y       <= rx_payload[45:22];
                opp_pos         <= rx_payload[21:0];
                good_count      <= good_count + 1;
            end
            if (rx_bad)
                bad_count <= bad_count + 1;
        end
    end

    // Link watchdog: frames arrive every 1 ms, so 50 ms without a good one = link lost.
    // Starts out lost, so a board on its own waits in S_LOST until it hears the other one.
    always @(posedge clk)
        if (rx_ok)                          quiet_cnt <= 22'd0;
        else if (quiet_cnt != LINK_TIMEOUT) quiet_cnt <= quiet_cnt + 22'd1;

    // ================= Game =================
    game_fsm fsm (
        .clk          (clk),
        .rst_n        (rst && ETH_RSTN),
        .player       (player),
        .tick         (tick),
        .link_lost    (link_lost),
        .my_req_t     ({my_edit_t,  my_new_game_t,  my_pause_t}),
        .opp_req_t    ({opp_edit_t, opp_new_game_t, opp_pause_t}),
        .my_lives     (my_lives),
        .opp_lives    (opp_lives),
        .rx_state     (rx_payload[90:88]),
        .rx_timer     (rx_payload[99:91]),
        .rx_scores    (rx_payload[105:100]),
        .rx_match_over(rx_payload[106]),
        .rx_respawn_t (rx_payload[107]),
        .state        (state),
        .timer        (state_timer),
        .p0_score     (p0_score),
        .p1_score     (p1_score),
        .match_over   (match_over),
        .respawn_t    (respawn_t)
    );

    game_top #(.TICK_DIV(833333)) game (      // 50 MHz / 60 Hz
        .clk        (clk),
        .pixclk     (pixclk),
        .rst_n      (rst && ETH_RSTN),
        .player     (player),
        .btn        (btn_s2),
        // game flow
        .state      (state),
        .timer      (state_timer),
        .match_over (match_over),
        .respawn_t  (respawn_t),
        .speed      (speed),
        .tick       (tick),
        // my marble
        .my_score   (my_score),
        .my_pos_x   (my_pos[21:11]),
        .my_pos_y   (my_pos[10:0]),
        .my_vel_x   (my_vel_x),
        .my_vel_y   (my_vel_y),
        .my_hit     (my_hit),
        .my_lives   (my_lives),
        .my_dash_cd (my_dash_cd),
        .my_flash   (my_flash),
        // the other board's marble
        .opp_score  (opp_score),
        .opp_pos_x  (opp_pos[21:11]),
        .opp_pos_y  (opp_pos[10:0]),
        .opp_vel_x  (opp_vel_x),
        .opp_vel_y  (opp_vel_y),
        .opp_hit    (opp_hit),
        .opp_lives  (opp_lives),
        .opp_dash_cd(opp_dash_cd),
        .opp_flash  (opp_flash),
        // map editing and map sync
        .map_key    (map_key),
        .map_row    (map_row),
        .map_col    (map_col),
        .map_reset_t({opp_map_reset_t, my_map_reset_t}),
        .pcb_ok     (pcb_present | rx_payload[109]),
        .map_wr     (map_wr),
        .rx_map     (rx_payload[469:110]),
        .map_out    (map_out),
        // accelerometer SPI
        .ACL_MISO   (ACL_MISO),
        .ACL_MOSI   (ACL_MOSI),
        .ACL_SCLK   (ACL_SCLK),
        .ACL_CSN    (ACL_CSN),
        // VGA
        .pix_r      (pix_r),
        .pix_g      (pix_g),
        .pix_b      (pix_b),
        .hsync      (hsync),
        .vsync      (vsync)
    );

    // ================= LEDs and 7-segment display =================
    // Player indicator: LD16 red + LD17 blue = player 0, LD16 blue + LD17 red = player 1
    always @(posedge clk) begin
        LED16_B <= player ? 1 : 0;
        LED16_G <= 0;
        LED16_R <= player ? 0 : 1;
        LED17_B <= player ? 0 : 1;
        LED17_G <= 0;
        LED17_R <= player ? 1 : 0;
    end

    seg7_hex display (
        .clk   (clk),
        .value ({good_count, bad_count}),
        .seg   (SEG),
        .an    (AN)
    );

    assign DP      = 1;                     // decimal points off
    assign spd_led = speed;                 // shows the shared speed level on LD14, LD15

endmodule
