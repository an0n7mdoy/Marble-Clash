`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// tb_marble_fsm - self-checking testbench for the marble FSM in game_top
//   (READY -> DASHING -> COOLDOWN -> READY, DEAD, respawn).
//   Part 1, directed: dash timing, no dash without tilt or during cooldown,
//   pause mid-dash, death in lava, death by the third hit, respawn.
//   Part 2, random: 20,000 ticks of random tilt, BTNL, collisions and pauses,
//   checking on every tick that the FSM state agrees with dash_cd and lives,
//   that a dead marble never moves, and that a pause changes nothing.
//   Prints PASS / FAIL for each check and a total at the end.
//
//   The accelerometer is replaced by forcing acl_x / acl_y. Outside Vivado, run this on one line
//   from the mem folder (warp.mem and shadow.mem are opened by name only):
//     iverilog -I ../phys -o tb_marble -s tb_marble_fsm ../sim/tb_marble_fsm.v ../sim/sim_rom_stubs.v ../phys/game_top.v
//       ../phys/adxl362_ctrl.v ../eth/eth_warning.v ../video/*.v && vvp tb_marble
//////////////////////////////////////////////////////////////////////////////////
module tb_marble_fsm;
    `include "game_states.vh"

    localparam [1:0] READY = 2'd0, DASHING = 2'd1, COOLDOWN = 2'd2, DEAD = 2'd3;   // = game_top M_*
    // tilt directions (INVERT_X = 1, SWAP_XY = 1): tilt_x = -acl_y
    localparam signed [7:0] RIGHT = -8'sd20, LEFT = 8'sd40;

    reg clk = 1'b0;
    always #10 clk = ~clk;                       // 50 MHz

    reg               rst_n = 1'b0, respawn_t = 1'b0;
    reg        [2:0]  state = S_PLAY;
    reg        [4:0]  btn = 5'd0;                // btn[2] = BTNL = dash
    reg        [10:0] opp_pos_x = 11'd1000, opp_pos_y = 11'd200;   // the other marble, far away by default
    reg signed [23:0] opp_vel_x = 24'sd0, opp_vel_y = 24'sd0;
    reg        [7:0]  opp_dash_cd = 8'd0;        // the other marble's dash_cd (> 140 = dashing)
    reg signed [7:0]  acl_x_in = 8'sd0, acl_y_in = 8'sd0;   // forced accelerometer reading

    wire [10:0] my_pos_x, my_pos_y;
    wire [1:0]  my_lives;
    wire [7:0]  my_dash_cd;
    wire        tick;

    // TICK_DIV 400: short ticks, but long enough for the dash vector (dash_vx/dash_vy) to build up
    game_top #(.TICK_DIV(400)) dut (
        .clk(clk), .pixclk(1'b0), .rst_n(rst_n), .player(1'b0), .btn(btn),
        .state(state), .timer(9'd0), .match_over(1'b0), .respawn_t(respawn_t), .speed(2'd1), .tick(tick),
        .my_score(3'd0), .my_pos_x(my_pos_x), .my_pos_y(my_pos_y), .my_vel_x(), .my_vel_y(),
        .my_hit(), .my_lives(my_lives), .my_dash_cd(my_dash_cd), .my_flash(),
        .opp_score(3'd0), .opp_pos_x(opp_pos_x), .opp_pos_y(opp_pos_y), .opp_vel_x(opp_vel_x), .opp_vel_y(opp_vel_y),
        .opp_hit(1'b0), .opp_lives(2'd3), .opp_dash_cd(opp_dash_cd), .opp_flash(1'b0),
        .map_key(1'b0), .map_row(4'd0), .map_col(5'd0), .map_reset_t(2'b00), .pcb_ok(1'b0),
        .map_wr(1'b0), .rx_map(360'd0), .map_out(),
        .ACL_MISO(1'b0), .ACL_MOSI(), .ACL_SCLK(), .ACL_CSN(),
        .pix_r(), .pix_g(), .pix_b(), .hsync(), .vsync());

    initial begin
        force dut.acl_x = acl_x_in;
        force dut.acl_y = acl_y_in;
    end

    // ---------------- helpers ----------------
    integer checks = 0, errors = 0, n, t;
    integer seed = 7;
    reg [1:0]  marble_state_was;
    reg [7:0]  dash_cd_was;
    reg [10:0] x_was, y_was;

    task check;
        input            ok;
        input [8*64-1:0] what;
        begin
            checks = checks + 1;
            if (ok) $display("PASS  %0s", what);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s   (marble_state=%0d dash_cd=%0d lives=%0d inv_cd=%0d pos=%0d,%0d)",
                         what, dut.marble_state, dut.dash_cd, dut.lives, dut.inv_cd, my_pos_x, my_pos_y);
            end
        end
    endtask

    task ticks;                                  // wait n ticks; inputs change just after the move step
        input integer k;
        begin
            repeat (k) begin
                @(posedge tick);
                repeat (10) @(posedge clk);
                #1;
            end
        end
    endtask

    task respawn;                                // what game_fsm does for a new round
        begin
            respawn_t = ~respawn_t;
            ticks(1);
        end
    endtask

    task dash_now;                               // tilt right and press BTNL for one tick
        begin
            acl_y_in = RIGHT;
            btn[2] = 1'b1; ticks(1);
            btn[2] = 1'b0;
        end
    endtask

    // ---------------- part 1: directed ----------------
    initial begin
        repeat (20) @(posedge clk);
        rst_n = 1'b1;
        respawn;
        check(dut.marble_state == READY && dut.lives == 3 && dut.dash_cd == 0, "respawn: READY, 3 lives");

        btn[2] = 1'b1; ticks(1); btn[2] = 1'b0; ticks(1);
        check(dut.marble_state == READY, "BTNL with no tilt: no dash");

        dash_now;
        check(dut.marble_state == DASHING && dut.dash_cd == 180, "BTNL while tilting: READY -> DASHING, dash_cd 180");
        acl_y_in = 8'sd0;

        ticks(20);
        state = S_MENU;
        marble_state_was = dut.marble_state; dash_cd_was = dut.dash_cd; x_was = my_pos_x; y_was = my_pos_y;
        ticks(10);
        check(dut.marble_state == marble_state_was && dut.dash_cd == dash_cd_was && my_pos_x == x_was && my_pos_y == y_was,
              "pause mid-dash: state, timer and position frozen");
        state = S_PLAY;

        n = 20;                                  // 20 dash ticks used before the pause
        while (dut.marble_state == DASHING && n < 100) begin ticks(1); n = n + 1; end
        check(n == 40 && dut.marble_state == COOLDOWN && dut.dash_cd == 140, "DASHING lasts 40 ticks -> COOLDOWN");

        dash_now;
        check(dut.marble_state == COOLDOWN, "BTNL during COOLDOWN: ignored");
        acl_y_in = 8'sd0;

        n = 1;                                   // the tick used by dash_now
        while (dut.marble_state == COOLDOWN && n < 300) begin ticks(1); n = n + 1; end
        check(n == 140 && dut.marble_state == READY && dut.dash_cd == 0, "COOLDOWN lasts 140 ticks -> READY");

        // ---- death in lava: roll left into column 0 ----
        // the default map has walls at column 0 of rows 4 and 5 (y = 500 is their border): make them lava
        dut.map[145:144] = 2'b10;
        dut.map[181:180] = 2'b10;
        acl_y_in = LEFT;
        n = 0;
        while (dut.marble_state != DEAD && n < 2000) begin ticks(1); n = n + 1; end
        check(dut.marble_state == DEAD && dut.lives == 0 && dut.in_lava, "roll into lava: DEAD, 0 lives");
        x_was = my_pos_x; y_was = my_pos_y;
        btn[2] = 1'b1; ticks(5); btn[2] = 1'b0;
        check(dut.marble_state == DEAD && my_pos_x == x_was && my_pos_y == y_was, "DEAD: marble stops, BTNL ignored");
        acl_y_in = 8'sd0;
        dut.map = dut.MAP_DEFAULT;
        respawn;
        check(dut.marble_state == READY && dut.lives == 3 && my_pos_x == 11'd200, "respawn after DEAD: READY at the start");

        // ---- pushing into a marble pinned on a wall: it reports moving away but never moves ----
        opp_pos_x = my_pos_x + 11'd50; opp_pos_y = my_pos_y; opp_vel_x = 24'sd600;
        acl_y_in = RIGHT; ticks(120);
        check(my_pos_x <= 11'd200, "pushing a pinned marble: no overlap");
        opp_pos_x = my_pos_x + 11'd2; opp_pos_y = my_pos_y - 11'd50; opp_vel_x = 24'sd0;   // touching from above: can still roll past
        x_was = my_pos_x; ticks(30);
        check(my_pos_x > x_was, "touching from above: still rolls sideways");
        acl_y_in = 8'sd0; opp_pos_x = 11'd1000; opp_pos_y = 11'd200;
        respawn;

        // ---- death by hits: the other marble sits on mine, dashing ----
        opp_dash_cd = 8'd160;
        opp_pos_x = my_pos_x; opp_pos_y = my_pos_y; ticks(1);
        check(dut.lives == 2 && dut.inv_cd == 60 && dut.marble_state == READY, "first hit: 2 lives, invulnerable");
        opp_pos_x = my_pos_x; opp_pos_y = my_pos_y; ticks(30);
        check(dut.lives == 2, "invulnerable: no life lost for 1 s");
        n = 0;
        while (dut.marble_state != DEAD && n < 200) begin opp_pos_x = my_pos_x; opp_pos_y = my_pos_y; ticks(1); n = n + 1; end
        check(dut.marble_state == DEAD && dut.lives == 0 && !dut.in_lava, "third hit: DEAD");
        opp_dash_cd = 8'd0; opp_pos_x = 11'd1000; opp_pos_y = 11'd200;
        respawn;

        // ---------------- part 2: random ----------------
        // On every tick: DASHING <-> dash_cd > 140, READY <-> dash_cd == 0,
        // DEAD <-> lives == 0, dead = not moving, paused = nothing changes.
        for (t = 0; t < 20000 && errors < 20; t = t + 1) begin
            if ($random(seed) % 25 == 0) begin acl_x_in = $random(seed) % 45; acl_y_in = $random(seed) % 45; end
            btn[2] = ($random(seed) % 4 == 0);
            if ($random(seed) % 3 == 0) begin opp_pos_x = my_pos_x + $random(seed) % 40; opp_pos_y = my_pos_y + $random(seed) % 40; end
            else begin opp_pos_x = 11'd1000; opp_pos_y = 11'd200; end
            opp_dash_cd  = ($random(seed) % 4 == 0) ? 8'd160 : 8'd0;
            opp_vel_x   = $random(seed) % 2000;
            opp_vel_y   = $random(seed) % 2000;
            state = ($random(seed) % 50 == 0) ? S_MENU : S_PLAY;

            marble_state_was = dut.marble_state; dash_cd_was = dut.dash_cd; x_was = my_pos_x; y_was = my_pos_y;
            ticks(1);

            if (state != S_PLAY && !(dut.marble_state == marble_state_was && dut.dash_cd == dash_cd_was && my_pos_x == x_was && my_pos_y == y_was))
                check(0, "random: pause changed the marble");
            if ((dut.marble_state == DASHING) != (dut.dash_cd > 140) && dut.marble_state != DEAD)
                check(0, "random: DASHING disagrees with dash_cd");
            if ((dut.marble_state == READY) != (dut.dash_cd == 0) && dut.marble_state != DEAD)
                check(0, "random: READY disagrees with dash_cd");
            if ((dut.marble_state == DEAD) != (dut.lives == 0))
                check(0, "random: DEAD disagrees with lives");
            if (marble_state_was == DEAD && (my_pos_x != x_was || my_pos_y != y_was))
                check(0, "random: dead marble moved");
            if (marble_state_was == DEAD && $random(seed) % 3 == 0)
                respawn;
        end
        check(errors == 0, "random: 20000 ticks, every rule held");

        $display("---- %0d checks, %0d failed ----", checks, errors);
        $finish;
    end
endmodule
