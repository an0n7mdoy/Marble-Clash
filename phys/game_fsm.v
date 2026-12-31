`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: game_fsm
// Description: Game flow state machine (states in game_states.vh).
//
//   Player 0 decides every transition and holds the scores; it sends state,
//   timer, scores, match_over and respawn_t in every Ethernet frame. Player 1
//   copies them, so both boards are always in the same state. Only the link
//   watchdog is local: a board that hears nothing can't copy anything.
//
//   Buttons arrive as toggle bits that flip once per press (one set from each
//   board). A request is "my bit or the other board's bit changed": a frame
//   lost on the link can't lose a press, and both players pressing at once is
//   one request, not two that cancel. A request the current state has no use
//   for is dropped.
//
//   LOST  --frames arrive-->  MENU
//   MENU  --BTNU--> COUNT (new match if the last one is over)
//         --BTNC--> COUNT (new match)      --BTND--> EDIT
//   EDIT  --BTND--> COUNT (new match: "EDIT MAP & RESTART")
//   COUNT --timer 0--> PLAY                --BTNU--> MENU
//   PLAY  --a board out of lives--> ROUND  --BTNU--> MENU
//   ROUND --timer 0--> VICT if a score is 5, else COUNT (respawn)
//   VICT  --timer 0--> MENU
//   any   --no frame for 50 ms--> LOST
//////////////////////////////////////////////////////////////////////////////////

module game_fsm (
    input            clk,
    input            rst_n,            // active low
    input            player,           // 0 = decides, 1 = copies player 0
    input            tick,             // 60 Hz enable, times COUNT / ROUND / VICT
    input            link_lost,        // no good frame for 50 ms
    // requests and lives. Only player 0's board acts on them, so there my = player 0
    input      [2:0] my_req_t,         // toggle bits {edit BTND, new game BTNC, pause BTNU}
    input      [2:0] opp_req_t,        // the other board's toggle bits
    input      [1:0] my_lives,
    input      [1:0] opp_lives,        // from the link
    // last frame from player 0 (used by player 1 only)
    input      [2:0] rx_state,
    input      [8:0] rx_timer,
    input      [5:0] rx_scores,        // {p1_score, p0_score}
    input            rx_match_over,
    input            rx_respawn_t,
    // game flow
    output reg [2:0] state      = 3'd0,
    output reg [8:0] timer      = 9'd0,   // ticks left in COUNT / ROUND / VICT
    output reg [2:0] p0_score   = 3'd0,
    output reg [2:0] p1_score   = 3'd0,
    output reg       match_over = 1'b0,   // someone reached 5: next CONTINUE is a new match
    output reg       respawn_t  = 1'b0    // flips on every respawn; both boards respawn on a flip
);
    `include "game_states.vh"

    localparam [8:0] T_COUNT = 9'd60,     // 1 s at 60 Hz
                     T_ROUND = 9'd120,    // 2 s
                     T_VICT  = 9'd300;    // 5 s
    localparam [2:0] WIN_SCORE = 3'd5;

    // One-clock request pulses: a toggle bit that differs from its value one clock ago
    reg  [2:0] my_req_t_q = 3'd0, opp_req_t_q = 3'd0;
    wire [2:0] req          = (my_req_t ^ my_req_t_q) | (opp_req_t ^ opp_req_t_q);
    wire       pause_req    = req[0];
    wire       new_game_req = req[1];
    wire       edit_req     = req[2];

    wire       out_of_lives = (my_lives == 2'd0) || (opp_lives == 2'd0);   // either player

    // Only data, no state change: every transition is written out in the case below.
    task reset_match;
        begin
            p0_score   <= 3'd0;
            p1_score   <= 3'd0;
            match_over <= 1'b0;
            respawn_t  <= ~respawn_t;
        end
    endtask

    always @(posedge clk) begin
        my_req_t_q  <= my_req_t;    // every request is seen for one clock, then consumed
        opp_req_t_q <= opp_req_t;

        if (!rst_n) begin
            state      <= S_LOST;
            timer      <= 9'd0;
            p0_score   <= 3'd0;
            p1_score   <= 3'd0;
            match_over <= 1'b0;
            respawn_t  <= 1'b0;
        end else if (player) begin                 // player 1: copy player 0
            state      <= link_lost ? S_LOST : rx_state;
            timer      <= rx_timer;
            {p1_score, p0_score} <= rx_scores;
            match_over <= rx_match_over;
            respawn_t  <= rx_respawn_t;
        end else if (link_lost) begin              // player 0 from here on
            state <= S_LOST;
        end else case (state)
            S_LOST:  state <= S_MENU;

            S_MENU:  if (edit_req)          state <= S_EDIT;
                     else if (new_game_req || (pause_req && match_over)) begin
                         reset_match;
                         state <= S_COUNT;
                         timer <= T_COUNT;
                     end
                     else if (pause_req) begin
                         if (out_of_lives) respawn_t <= ~respawn_t;        // link dropped mid round-end: finish that round
                         state <= S_COUNT;
                         timer <= T_COUNT;
                     end

            S_EDIT:  if (edit_req) begin
                         reset_match;
                         state <= S_COUNT;
                         timer <= T_COUNT;
                     end

            S_COUNT: if (pause_req)          state <= S_MENU;
                     else if (timer == 0)   state <= S_PLAY;
                     else if (tick)         timer <= timer - 9'd1;

            S_PLAY:  if (pause_req)          state <= S_MENU;
                     else if (out_of_lives) begin                          // survivor scores; both out = draw
                         if (my_lives  != 2'd0) p0_score <= p0_score + 3'd1;
                         if (opp_lives != 2'd0) p1_score <= p1_score + 3'd1;
                         state <= S_ROUND;
                         timer <= T_ROUND;
                     end

            S_ROUND: if (timer == 0) begin
                         if (p0_score == WIN_SCORE || p1_score == WIN_SCORE) begin
                             state      <= S_VICT;
                             timer      <= T_VICT;
                             match_over <= 1'b1;
                         end else begin
                             respawn_t <= ~respawn_t;
                             state     <= S_COUNT;
                             timer     <= T_COUNT;
                         end
                     end else if (tick) timer <= timer - 9'd1;

            S_VICT:  if (timer == 0)        state <= S_MENU;
                     else if (tick)         timer <= timer - 9'd1;

            default: state <= S_LOST;
        endcase
    end
endmodule
