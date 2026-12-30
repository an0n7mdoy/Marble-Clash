`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// tb_game_fsm - self-checking testbench for game_fsm.
//   fsm_p0 = player 0 (decides), fsm_p1 = player 1, fed fsm_p0's outputs as if over the link.
//   Plays a whole match and the edge cases: pause during the countdown,
//   simultaneous presses, presses that mean nothing in a state, a draw,
//   victory, link loss with and without a press in flight, map edit.
//   Prints PASS / FAIL for each check and a total at the end.
//////////////////////////////////////////////////////////////////////////////////
module tb_game_fsm;
    `include "game_states.vh"

    localparam PAUSE = 0, NEW = 1, EDIT = 2;     // bit numbers in p0_req_t / p1_req_t

    reg clk = 1'b0;
    always #10 clk = ~clk;                       // 50 MHz

    reg        rst_n = 1'b0, tick = 1'b0;
    reg        p0_link_lost = 1'b1, p1_link_lost = 1'b1;   // each board's link watchdog
    reg  [2:0] p0_req_t = 3'd0, p1_req_t = 3'd0; // toggle bits {edit, new game, pause}
    reg  [1:0] p0_lives = 2'd3, p1_lives = 2'd3;

    // p0_* / p1_* = outputs of that player's FSM. The scores come from player 0's FSM;
    // *_score_copy are the same two scores as player 1's FSM shows them.
    wire [2:0] p0_state, p1_state;
    wire [8:0] p0_timer, p1_timer;
    wire [2:0] p0_score, p1_score, p0_score_copy, p1_score_copy;
    wire       p0_match_over, p1_match_over;
    wire       p0_respawn_t, p1_respawn_t;

    game_fsm fsm_p0 (
        .clk(clk), .rst_n(rst_n), .player(1'b0), .tick(tick), .link_lost(p0_link_lost),
        .my_req_t(p0_req_t), .opp_req_t(p1_req_t), .my_lives(p0_lives), .opp_lives(p1_lives),
        .rx_state(3'd0), .rx_timer(9'd0), .rx_scores(6'd0), .rx_match_over(1'b0), .rx_respawn_t(1'b0),
        .state(p0_state), .timer(p0_timer), .p0_score(p0_score), .p1_score(p1_score),
        .match_over(p0_match_over), .respawn_t(p0_respawn_t));

    game_fsm fsm_p1 (
        .clk(clk), .rst_n(rst_n), .player(1'b1), .tick(tick), .link_lost(p1_link_lost),
        .my_req_t(3'd0), .opp_req_t(3'd0), .my_lives(2'd3), .opp_lives(2'd3),
        .rx_state(p0_state), .rx_timer(p0_timer), .rx_scores({p1_score, p0_score}),
        .rx_match_over(p0_match_over), .rx_respawn_t(p0_respawn_t),
        .state(p1_state), .timer(p1_timer), .p0_score(p0_score_copy), .p1_score(p1_score_copy),
        .match_over(p1_match_over), .respawn_t(p1_respawn_t));

    // ---------------- helpers ----------------
    integer checks = 0, errors = 0, i;
    reg     respawn_t_was;

    task check;
        input            ok;
        input [8*64-1:0] what;
        begin
            checks = checks + 1;
            if (ok) $display("PASS  %0s", what);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s   (state=%0d timer=%0d scores=%0d:%0d match_over=%0d p1 state=%0d)",
                         what, p0_state, p0_timer, p0_score, p1_score, p0_match_over, p1_state);
            end
        end
    endtask

    task step;                                   // n clocks, inputs change 1 ns after the edge
        input integer n;
        begin
            repeat (n) @(posedge clk);
            #1;
        end
    endtask

    task ticks;                                  // n 60 Hz ticks, one clock wide each
        input integer n;
        begin
            repeat (n) begin
                tick = 1'b1; step(1);
                tick = 1'b0; step(1);
            end
        end
    endtask

    task press_p0; input integer b; begin p0_req_t[b] = ~p0_req_t[b]; step(2); end endtask   // flip one toggle bit
    task press_p1; input integer b; begin p1_req_t[b] = ~p1_req_t[b]; step(2); end endtask

    // ---------------- test sequence ----------------
    initial begin
        step(3); rst_n = 1'b1; step(5);
        check(p0_state == S_LOST && p1_state == S_LOST, "power-up, no link: both boards wait in LOST");

        p0_link_lost = 1'b0; p1_link_lost = 1'b0; step(3);
        check(p0_state == S_MENU,  "link up: LOST -> MENU");
        check(p1_state == S_MENU, "player 1 copies MENU");

        respawn_t_was = p0_respawn_t;
        press_p1(PAUSE);
        check(p0_state == S_COUNT && p0_timer == 9'd60, "BTNU on player 1: MENU -> COUNT, timer 60");
        check(p0_respawn_t == respawn_t_was, "resuming does not respawn");

        ticks(10);
        check(p0_timer == 9'd50, "COUNT counts down on ticks");
        press_p0(PAUSE);
        check(p0_state == S_MENU, "BTNU: COUNT -> MENU");
        ticks(20);
        check(p0_timer == 9'd50, "timer frozen behind the menu");
        press_p0(PAUSE);
        check(p0_state == S_COUNT && p0_timer == 9'd60, "CONTINUE restarts the 1 s countdown");

        ticks(60); step(2);
        check(p0_state == S_PLAY,  "COUNT -> PLAY after 60 ticks");
        check(p1_state == S_PLAY, "player 1 follows into PLAY");

        p0_req_t[PAUSE] = ~p0_req_t[PAUSE]; p1_req_t[PAUSE] = ~p1_req_t[PAUSE]; step(2);
        check(p0_state == S_MENU, "both boards press BTNU together: one pause, not cancelled");
        press_p0(PAUSE); ticks(120); step(2);
        check(p0_state == S_PLAY, "resumed to PLAY");

        press_p1(NEW);
        press_p0(EDIT);
        check(p0_state == S_PLAY, "BTNC and BTND ignored during PLAY");

        p1_lives = 2'd0; step(2);
        check(p0_state == S_ROUND && p0_score == 3'd1 && p1_score == 3'd0, "player 1 out: PLAY -> ROUND, player 0 scores");
        press_p0(PAUSE);
        check(p0_state == S_ROUND, "BTNU ignored during ROUND");
        respawn_t_was = p0_respawn_t;
        ticks(120); step(2);
        check(p0_state == S_COUNT && p0_respawn_t != respawn_t_was, "ROUND -> COUNT, respawn_t flips");
        check(p1_respawn_t == p0_respawn_t && p0_score_copy == 3'd1, "player 1 copies respawn_t and the score");
        p1_lives = 2'd3;

        ticks(120); step(2);
        p0_lives = 2'd0; p1_lives = 2'd0; step(2);
        check(p0_state == S_ROUND && p0_score == 3'd1 && p1_score == 3'd0, "both out at once: draw, no points");
        ticks(120); step(2);
        p0_lives = 2'd3; p1_lives = 2'd3;

        for (i = 1; i <= 5; i = i + 1) begin     // player 1 wins the next five rounds
            ticks(120); step(2);
            p0_lives = 2'd0; step(2);
            ticks(120); step(2);
            p0_lives = 2'd3;
        end
        check(p0_state == S_VICT && p0_match_over && p0_timer == 9'd300 && p1_score == 3'd5, "fifth point: ROUND -> VICT, match over");
        check(p1_state == S_VICT && p1_score_copy == 3'd5, "player 1 shows the victory too");
        press_p0(PAUSE);
        check(p0_state == S_VICT, "BTNU ignored during VICT");
        ticks(300); step(2);
        check(p0_state == S_MENU && p0_match_over, "VICT -> MENU after 5 s, scores kept for the screen");

        press_p1(PAUSE);
        check(p0_state == S_COUNT && p0_score == 3'd0 && p1_score == 3'd0 && !p0_match_over, "CONTINUE after a win starts a new match");

        ticks(120); step(2);
        p0_link_lost = 1'b1; p1_link_lost = 1'b1; step(2);
        check(p0_state == S_LOST && p1_state == S_LOST, "link lost in PLAY: both boards LOST");
        press_p1(PAUSE);                        // a press made while the link is down
        p0_link_lost = 1'b0; p1_link_lost = 1'b0; step(3);
        check(p0_state == S_MENU, "link back: LOST -> MENU, the press made while lost is dropped");

        p0_link_lost = 1'b1; step(2);
        p1_req_t[EDIT] = ~p1_req_t[EDIT]; p0_link_lost = 1'b0; step(3);   // toggle arrives with the first frame back
        check(p0_state == S_MENU, "link back with a changed toggle bit: no phantom press");

        press_p0(PAUSE); ticks(120); step(2);
        p1_lives = 2'd0; step(2);
        check(p0_state == S_ROUND && p0_score == 3'd1, "round lost again: player 0 scores");
        p0_link_lost = 1'b1; step(2); p0_link_lost = 1'b0; step(3);
        check(p0_state == S_MENU, "link dropped during ROUND: back in MENU");
        respawn_t_was = p0_respawn_t;
        press_p0(PAUSE);
        check(p0_state == S_COUNT && p0_respawn_t != respawn_t_was && p0_score == 3'd1, "resume after a dropped round respawns, no extra point");
        p1_lives = 2'd3;

        press_p0(PAUSE);
        press_p0(EDIT);
        check(p0_state == S_EDIT, "BTND in MENU: MENU -> EDIT");
        press_p1(PAUSE); press_p0(NEW);
        check(p0_state == S_EDIT, "BTNU and BTNC ignored in EDIT");
        press_p1(EDIT);
        check(p0_state == S_COUNT && p0_score == 3'd0 && p1_score == 3'd0, "BTND again: EDIT -> COUNT, new match");

        p1_link_lost = 1'b1; step(2);
        check(p1_state == S_LOST && p0_state == S_COUNT, "player 1 alone loses the link: only player 1 shows LOST");

        $display("---- %0d checks, %0d failed ----", checks, errors);
        $finish;
    end
endmodule
