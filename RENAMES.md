# Renamed identifiers

458 entries, sorted by file and line. "Line" is the first use in the new file. Renamed ports are listed in every file that uses the name. Player 0 is "P1" on the screen and player 1 is "P2".

### phys/adxl362_ctrl.v

| Before | After | Line |
|---|---|---|
| `tx_sh` | `tx_shift` | [39](phys/adxl362_ctrl.v#L39) |
| `rx_sh` | `rx_shift` | [40](phys/adxl362_ctrl.v#L40) |
| `nbits` | `xfer_bits` | [42](phys/adxl362_ctrl.v#L42) |

### video/arena_draw.v

| Before | After | Line |
|---|---|---|
| `SPIKE` | `WALL` | [28](video/arena_draw.v#L28) |
| `PUDDLE` | `ICE` | [30](video/arena_draw.v#L30) |
| `LAVA_N` | `LAVA_REFRESHES` | [33](video/arena_draw.v#L33) |
| `lava_f` | `lava_frame` | [57](video/arena_draw.v#L57) |
| `pud_pix` | `ice_pix` | [90](video/arena_draw.v#L90) |
| `spike_pix` | `wall_pix` | [90](video/arena_draw.v#L90) |
| `dk` | `darken` | [141](video/arena_draw.v#L141) |
| `eu` | `u_right` | [152](video/arena_draw.v#L152) |
| `ev` | `v_bottom` | [153](video/arena_draw.v#L153) |
| `chk` | `checker` | [154](video/arena_draw.v#L154) |

### video/dash_trail.v

| Before | After | Line |
|---|---|---|
| `blkpos_x` | `my_pos_x` | [16](video/dash_trail.v#L16) |
| `blkpos_y` | `my_pos_y` | [17](video/dash_trail.v#L17) |
| `twopos_x` | `opp_pos_x` | [18](video/dash_trail.v#L18) |
| `twopos_y` | `opp_pos_y` | [19](video/dash_trail.v#L19) |
| `my_cd_p` | `my_dash_cd_p` | [20](video/dash_trail.v#L20) |
| `two_cd_p` | `opp_dash_cd_p` | [21](video/dash_trail.v#L21) |
| `TWO_GHOST` | `OPP_GHOST` | [27](video/dash_trail.v#L27) |
| `my_hx` | `my_hist_x` | [32](video/dash_trail.v#L32) |
| `my_hy` | `my_hist_y` | [32](video/dash_trail.v#L32) |
| `two_hx` | `opp_hist_x` | [32](video/dash_trail.v#L32) |
| `two_hy` | `opp_hist_y` | [32](video/dash_trail.v#L32) |
| `hi` | `i` | [33](video/dash_trail.v#L33) |
| `gpx` | `pix_x` | [48](video/dash_trail.v#L48) |
| `gpy` | `pix_y` | [48](video/dash_trail.v#L48) |
| `gx` | `ghost_x` | [48](video/dash_trail.v#L48) |
| `gy` | `ghost_y` | [48](video/dash_trail.v#L48) |
| `r2` | `radius_sq` | [49](video/dash_trail.v#L49) |
| `gdx` | `dist_x` | [50](video/dash_trail.v#L50) |
| `gdy` | `dist_y` | [50](video/dash_trail.v#L50) |
| `ax` | `abs_x` | [51](video/dash_trail.v#L51) |
| `ay` | `abs_y` | [51](video/dash_trail.v#L51) |
| `d2` | `dist_sq` | [52](video/dash_trail.v#L52) |
| `gk` | `ghost_delay` | [68](video/dash_trail.v#L68) |
| `my_g1` | `my_ghost1` | [79](video/dash_trail.v#L79) |
| `my_g2` | `my_ghost2` | [80](video/dash_trail.v#L80) |
| `my_g3` | `my_ghost3` | [81](video/dash_trail.v#L81) |
| `two_g1` | `opp_ghost1` | [82](video/dash_trail.v#L82) |
| `two_g2` | `opp_ghost2` | [83](video/dash_trail.v#L83) |
| `two_g3` | `opp_ghost3` | [84](video/dash_trail.v#L84) |
| `my_g1_q` | `my_ghost1_q` | [87](video/dash_trail.v#L87) |
| `my_g2_q` | `my_ghost2_q` | [87](video/dash_trail.v#L87) |
| `my_g3_q` | `my_ghost3_q` | [87](video/dash_trail.v#L87) |
| `two_g1_q` | `opp_ghost1_q` | [88](video/dash_trail.v#L88) |
| `two_g2_q` | `opp_ghost2_q` | [88](video/dash_trail.v#L88) |
| `two_g3_q` | `opp_ghost3_q` | [88](video/dash_trail.v#L88) |

### video/drawcon.v

| Before | After | Line |
|---|---|---|
| `blkpos_x` | `my_pos_x` | [22](video/drawcon.v#L22) |
| `blkpos_y` | `my_pos_y` | [23](video/drawcon.v#L23) |
| `flashing` | `my_flashing` | [27](video/drawcon.v#L27) |
| `twopos_x` | `opp_pos_x` | [29](video/drawcon.v#L29) |
| `twopos_y` | `opp_pos_y` | [30](video/drawcon.v#L30) |
| `two_lives` | `opp_lives` | [31](video/drawcon.v#L31) |
| `two_score` | `opp_score` | [32](video/drawcon.v#L32) |
| `two_dash_cd` | `opp_dash_cd` | [33](video/drawcon.v#L33) |
| `two_flashing` | `opp_flashing` | [34](video/drawcon.v#L34) |
| `two_lives_p` | `opp_lives_p` | [73](video/drawcon.v#L73) |
| `two_score_p` | `opp_score_p` | [74](video/drawcon.v#L74) |
| `my_cd_p` | `my_dash_cd_p` | [75](video/drawcon.v#L75) |
| `two_cd_p` | `opp_dash_cd_p` | [76](video/drawcon.v#L76) |
| `spd_s1` | `speed_s1` | [79](video/drawcon.v#L79) |
| `spd_s2` | `speed_s2` | [79](video/drawcon.v#L79) |
| `spd_bars` | `speed_bars` | [84](video/drawcon.v#L84) |
| `fl_s1` | `flash_s1` | [87](video/drawcon.v#L87) |
| `fl_s2` | `flash_s2` | [87](video/drawcon.v#L87) |
| `two_lit` | `opp_lit` | [95](video/drawcon.v#L95) |
| `two_sx` | `opp_sx` | [114](video/drawcon.v#L114) |
| `two_sy` | `opp_sy` | [115](video/drawcon.v#L115) |
| `two_in` | `opp_in` | [119](video/drawcon.v#L119) |
| `two_addr` | `opp_addr` | [123](video/drawcon.v#L123) |
| `two_pix` | `opp_pix` | [125](video/drawcon.v#L125) |
| `two_in_q` | `opp_in_q` | [132](video/drawcon.v#L132) |
| `my_w` | `my_warp` | [143](video/drawcon.v#L143) |
| `two_w` | `opp_warp` | [143](video/drawcon.v#L143) |
| `two_tu` | `opp_tu` | [152](video/drawcon.v#L152) |
| `two_tv` | `opp_tv` | [153](video/drawcon.v#L153) |
| `wob` | `wobble` | [156](video/drawcon.v#L156) |
| `two_bu` | `opp_bu` | [163](video/drawcon.v#L163) |
| `two_bv` | `opp_bv` | [164](video/drawcon.v#L164) |
| `my_chk` | `my_checker` | [165](video/drawcon.v#L165) |
| `two_chk` | `opp_checker` | [166](video/drawcon.v#L166) |
| `two_red` | `opp_red` | [170](video/drawcon.v#L170) |
| `two_roll` | `opp_roll` | [173](video/drawcon.v#L173) |
| `lose_me` | `my_lost` | [182](video/drawcon.v#L182) |
| `lose_two` | `opp_lost` | [182](video/drawcon.v#L182) |
| `two_crack_q` | `opp_crack_q` | [183](video/drawcon.v#L183) |
| `two_opaque` | `opp_opaque` | [213](video/drawcon.v#L213) |
| `my_hx` | `my_sh_x` | [219](video/drawcon.v#L219) |
| `my_hy` | `my_sh_y` | [220](video/drawcon.v#L220) |
| `two_hx` | `opp_sh_x` | [221](video/drawcon.v#L221) |
| `two_hy` | `opp_sh_y` | [222](video/drawcon.v#L222) |
| `my_hin` | `my_sh_in` | [223](video/drawcon.v#L223) |
| `two_hin` | `opp_sh_in` | [224](video/drawcon.v#L224) |
| `my_haddr` | `my_sh_addr` | [227](video/drawcon.v#L227) |
| `two_haddr` | `opp_sh_addr` | [228](video/drawcon.v#L228) |
| `my_a` | `my_sh_raw` | [233](video/drawcon.v#L233) |
| `two_a` | `opp_sh_raw` | [233](video/drawcon.v#L233) |
| `my_am` | `my_sh_level` | [239](video/drawcon.v#L239) |
| `two_am` | `opp_sh_level` | [240](video/drawcon.v#L240) |
| `sh_a` | `sh_level` | [241](video/drawcon.v#L241) |
| `p1_lives` | `p0_lives` | [280](video/drawcon.v#L280) |
| `p2_lives` | `p1_lives` | [281](video/drawcon.v#L281) |
| `p1_score` | `p0_score` | [282](video/drawcon.v#L282) |
| `p2_score` | `p1_score` | [283](video/drawcon.v#L283) |
| `p1_cd` | `p0_dash_cd` | [284](video/drawcon.v#L284) |
| `p2_cd` | `p1_dash_cd` | [285](video/drawcon.v#L285) |
| `ovl_on` | `overlay_on` | [350](video/drawcon.v#L350) |
| `ovl_rgb` | `overlay_rgb` | [351](video/drawcon.v#L351) |

### video/end_screen.v

| Before | After | Line |
|---|---|---|
| `two_score_p` | `opp_score_p` | [22](video/end_screen.v#L22) |
| `go_s1` | `game_over_s1` | [32](video/end_screen.v#L32) |
| `go_s2` | `game_over_s2` | [32](video/end_screen.v#L32) |
| `vcd_s1` | `vic_cd_s1` | [33](video/end_screen.v#L33) |
| `vcd_s2` | `vic_cd_s2` | [33](video/end_screen.v#L33) |
| `vt` | `vic_frame` | [39](video/end_screen.v#L39) |
| `fin_me` | `my_score_fin` | [45](video/end_screen.v#L45) |
| `fin_two` | `opp_score_fin` | [45](video/end_screen.v#L45) |
| `me_final` | `my_final` | [52](video/end_screen.v#L52) |
| `two_final` | `opp_final` | [53](video/end_screen.v#L53) |
| `p1_final` | `p0_final` | [54](video/end_screen.v#L54) |
| `p2_final` | `p1_final` | [55](video/end_screen.v#L55) |
| `p2_won` | `p1_won` | [56](video/end_screen.v#L56) |
| `rdx` | `ray_dx` | [60](video/end_screen.v#L60) |
| `rdy` | `ray_dy` | [61](video/end_screen.v#L61) |
| `ra` | `ray_abs_x` | [62](video/end_screen.v#L62) |
| `rb` | `ray_abs_y` | [63](video/end_screen.v#L63) |
| `r1` | `steep_22` | [64](video/end_screen.v#L64) |
| `r2` | `steep_45` | [65](video/end_screen.v#L65) |
| `r3` | `steep_67` | [66](video/end_screen.v#L66) |
| `fin_d1` | `p0_digit` | [83](video/end_screen.v#L83) |
| `fin_d2` | `p1_digit` | [84](video/end_screen.v#L84) |
| `tg` | `trophy_age` | [141](video/end_screen.v#L141) |
| `tro_show` | `trophy_show` | [142](video/end_screen.v#L142) |
| `tsh` | `trophy_shift` | [143](video/end_screen.v#L143) |
| `dstage` | `crack_stage` | [144](video/end_screen.v#L144) |
| `tx` | `trophy_x` | [149](video/end_screen.v#L149) |
| `ty` | `trophy_y` | [150](video/end_screen.v#L150) |
| `tcol` | `cell_col` | [151](video/end_screen.v#L151) |
| `trow` | `cell_row` | [152](video/end_screen.v#L152) |
| `tin` | `in_trophy` | [153](video/end_screen.v#L153) |
| `trw` | `row_pix` | [154](video/end_screen.v#L154) |
| `tcw` | `row_crack` | [155](video/end_screen.v#L155) |
| `tpx` | `cell_pix` | [156](video/end_screen.v#L156) |
| `tck` | `cell_crack` | [157](video/end_screen.v#L157) |
| `tcr` | `cell_cracked` | [158](video/end_screen.v#L158) |
| `dvx` | `piece_vx` | [164](video/end_screen.v#L164) |
| `dvy` | `piece_vy` | [173](video/end_screen.v#L173) |
| `pt9` | `since_burst` | [184](video/end_screen.v#L184) |
| `bt_t` | `burst_frame` | [185](video/end_screen.v#L185) |
| `bt_t2` | `burst_fall` | [186](video/end_screen.v#L186) |
| `bt_sq` | `burst_sq` | [187](video/end_screen.v#L187) |
| `dp_on` | `piece_on` | [194](video/end_screen.v#L194) |
| `dp_lx` | `piece_lx` | [195](video/end_screen.v#L195) |
| `dp_ly` | `piece_ly` | [195](video/end_screen.v#L195) |
| `qx` | `piece_x` | [199](video/end_screen.v#L199) |
| `qy` | `piece_y` | [199](video/end_screen.v#L199) |
| `ddx` | `off_x` | [204](video/end_screen.v#L204) |
| `ddy` | `off_y` | [205](video/end_screen.v#L205) |
| `dp_hit` | `any_piece` | [213](video/end_screen.v#L213) |
| `dp_k` | `hit_k` | [214](video/end_screen.v#L214) |
| `dp_x` | `hit_x` | [215](video/end_screen.v#L215) |
| `dp_y` | `hit_y` | [215](video/end_screen.v#L215) |
| `pc_trw` | `pc_row_pix` | [232](video/end_screen.v#L232) |
| `pc_tcw` | `pc_row_crack` | [233](video/end_screen.v#L233) |
| `pc_px` | `pc_pix` | [234](video/end_screen.v#L234) |
| `pc_ck` | `pc_crack` | [235](video/end_screen.v#L235) |
| `vsh_q` | `vic_sh_q` | [239](video/end_screen.v#L239) |
| `vtxt_q` | `vic_txt_q` | [239](video/end_screen.v#L239) |
| `wsh_q` | `win_sh_q` | [239](video/end_screen.v#L239) |
| `wtxt_q` | `win_txt_q` | [239](video/end_screen.v#L239) |
| `dsh_q` | `def_sh_q` | [240](video/end_screen.v#L240) |
| `dtxt_q` | `def_txt_q` | [240](video/end_screen.v#L240) |
| `pcr_q` | `piece_crack_q` | [240](video/end_screen.v#L240) |
| `tcr_q` | `trophy_crack_q` | [240](video/end_screen.v#L240) |
| `pce_q` | `piece_q` | [241](video/end_screen.v#L241) |
| `tro_q` | `trophy_q` | [241](video/end_screen.v#L241) |
| `crk_q` | `crack_q` | [263](video/end_screen.v#L263) |

### phys/game_fsm.v

| Before | After | Line |
|---|---|---|
| `rst` | `rst_n` | [30](phys/game_fsm.v#L30) |
| `req_my` | `my_req_t` | [35](phys/game_fsm.v#L35) |
| `req_two` | `opp_req_t` | [36](phys/game_fsm.v#L36) |
| `two_lives` | `opp_lives` | [38](phys/game_fsm.v#L38) |
| `WIN` | `WIN_SCORE` | [58](phys/game_fsm.v#L58) |
| `my_q` | `my_req_t_q` | [61](phys/game_fsm.v#L61) |
| `two_q` | `opp_req_t_q` | [61](phys/game_fsm.v#L61) |
| `pause_rq` | `pause_req` | [63](phys/game_fsm.v#L63) |
| `new_rq` | `new_game_req` | [64](phys/game_fsm.v#L64) |
| `edit_rq` | `edit_req` | [65](phys/game_fsm.v#L65) |
| `out` | `out_of_lives` | [67](phys/game_fsm.v#L67) |

### phys/game_top.v

| Before | After | Line |
|---|---|---|
| `rst` | `rst_n` | [28](phys/game_top.v#L28) |
| `blkscore` | `my_score` | [39](phys/game_top.v#L39) |
| `blkpos_x` | `my_pos_x` | [40](phys/game_top.v#L40) |
| `blkpos_y` | `my_pos_y` | [40](phys/game_top.v#L40) |
| `fvel_x` | `my_vel_x` | [41](phys/game_top.v#L41) |
| `fvel_y` | `my_vel_y` | [41](phys/game_top.v#L41) |
| `blkhit` | `my_hit` | [42](phys/game_top.v#L42) |
| `blklives` | `my_lives` | [43](phys/game_top.v#L43) |
| `blkdash_cd` | `my_dash_cd` | [44](phys/game_top.v#L44) |
| `blkflash` | `my_flash` | [45](phys/game_top.v#L45) |
| `twoscore` | `opp_score` | [47](phys/game_top.v#L47) |
| `twopos_x` | `opp_pos_x` | [48](phys/game_top.v#L48) |
| `twopos_y` | `opp_pos_y` | [48](phys/game_top.v#L48) |
| `twovel_x` | `opp_vel_x` | [49](phys/game_top.v#L49) |
| `twovel_y` | `opp_vel_y` | [49](phys/game_top.v#L49) |
| `twohit` | `opp_hit` | [50](phys/game_top.v#L50) |
| `twolives` | `opp_lives` | [51](phys/game_top.v#L51) |
| `twodash_cd` | `opp_dash_cd` | [52](phys/game_top.v#L52) |
| `twoflash` | `opp_flash` | [53](phys/game_top.v#L53) |
| `mchange` | `map_key` | [55](phys/game_top.v#L55) |
| `mrow` | `map_row` | [56](phys/game_top.v#L56) |
| `mcol` | `map_col` | [57](phys/game_top.v#L57) |
| `mapreset` | `map_reset_t` | [58](phys/game_top.v#L58) |
| `map_chunk` | `rx_map` | [61](phys/game_top.v#L61) |
| `T_PUDDLE` | `T_ICE` | [82](phys/game_top.v#L82) |
| `T_SPIKE` | `T_WALL` | [82](phys/game_top.v#L82) |
| `R_SQ` | `HIT_DIST_SQ` | [93](phys/game_top.v#L93) |
| `map_def` | `MAP_DEFAULT` | [122](phys/game_top.v#L122) |
| `play` | `playing` | [139](phys/game_top.v#L139) |
| `pause` | `paused` | [141](phys/game_top.v#L141) |
| `resp_q` | `respawn_t_q` | [145](phys/game_top.v#L145) |
| `move` | `move_en` | [151](phys/game_top.v#L151) |
| `idx` | `tile_idx` | [155](phys/game_top.v#L155) |
| `changing_q` | `map_key_q` | [156](phys/game_top.v#L156) |
| `mr_q` | `map_reset_t_q` | [157](phys/game_top.v#L157) |
| `mr` | `map_reset` | [159](phys/game_top.v#L159) |
| `off_x` | `zero_x` | [163](phys/game_top.v#L163) |
| `off_y` | `zero_y` | [163](phys/game_top.v#L163) |
| `r_prev` | `btnr_prev` | [164](phys/game_top.v#L164) |
| `ext_x` | `swp_x` | [169](phys/game_top.v#L169) |
| `ext_y` | `swp_y` | [170](phys/game_top.v#L170) |
| `mstate` | `marble_state` | [176](phys/game_top.v#L176) |
| `dash` | `dash_start` | [185](phys/game_top.v#L185) |
| `nvx` | `new_vx` | [186](phys/game_top.v#L186) |
| `nvy` | `new_vy` | [186](phys/game_top.v#L186) |
| `fvx` | `free_vx` | [187](phys/game_top.v#L187) |
| `fvy` | `free_vy` | [187](phys/game_top.v#L187) |
| `dashing` | `my_dashing` | [189](phys/game_top.v#L189) |
| `twodash` | `opp_dashing` | [190](phys/game_top.v#L190) |
| `shp_x` | `shaped_x` | [278](phys/game_top.v#L278) |
| `shp_y` | `shaped_y` | [279](phys/game_top.v#L279) |
| `act_x` | `tilting_x` | [280](phys/game_top.v#L280) |
| `act_y` | `tilting_y` | [281](phys/game_top.v#L281) |
| `diag` | `diagonal` | [282](phys/game_top.v#L282) |
| `mul` | `accel_mul` | [285](phys/game_top.v#L285) |
| `acc_x_dg` | `acc_x_diag` | [289](phys/game_top.v#L289) |
| `acc_y_dg` | `acc_y_diag` | [290](phys/game_top.v#L290) |
| `act_xq` | `tilting_x_q` | [295](phys/game_top.v#L295) |
| `act_yq` | `tilting_y_q` | [295](phys/game_top.v#L295) |
| `fsh` | `fric_shift` | [306](phys/game_top.v#L306) |
| `fric` | `friction` | [312](phys/game_top.v#L312) |
| `dash_v` | `dash_speed` | [328](phys/game_top.v#L328) |
| `DASH2` | `dash_speed_sq` | [330](phys/game_top.v#L330) |
| `dvx` | `dash_vx` | [332](phys/game_top.v#L332) |
| `dvy` | `dash_vy` | [332](phys/game_top.v#L332) |
| `dmag2` | `dash_vec_sq` | [333](phys/game_top.v#L333) |
| `dx` | `dist_x` | [347](phys/game_top.v#L347) |
| `dy` | `dist_y` | [348](phys/game_top.v#L348) |
| `d2` | `dist_sq` | [349](phys/game_top.v#L349) |
| `adx` | `abs_dist_x` | [355](phys/game_top.v#L355) |
| `ady` | `abs_dist_y` | [356](phys/game_top.v#L356) |
| `ax` | `next_x` | [364](phys/game_top.v#L364) |
| `ay` | `next_y` | [365](phys/game_top.v#L365) |
| `lx` | `edge_x` | [366](phys/game_top.v#L366) |
| `ly` | `edge_y` | [367](phys/game_top.v#L367) |
| `t_mid` | `tile_mid` | [369](phys/game_top.v#L369) |
| `tx0` | `tile_x0` | [369](phys/game_top.v#L369) |
| `tx1` | `tile_x1` | [369](phys/game_top.v#L369) |
| `ty0` | `tile_y0` | [369](phys/game_top.v#L369) |
| `ty1` | `tile_y1` | [369](phys/game_top.v#L369) |
| `two_start_x` | `opp_start_x` | [506](phys/game_top.v#L506) |

### video/info_bar.v

| Before | After | Line |
|---|---|---|
| `p1_lives` | `p0_lives` | [31](video/info_bar.v#L31) |
| `p2_lives` | `p1_lives` | [32](video/info_bar.v#L32) |
| `p1_score` | `p0_score` | [33](video/info_bar.v#L33) |
| `p2_score` | `p1_score` | [34](video/info_bar.v#L34) |
| `p1_dash_cd` | `p0_dash_cd` | [35](video/info_bar.v#L35) |
| `p2_dash_cd` | `p1_dash_cd` | [36](video/info_bar.v#L36) |
| `P1_X` | `P0_X` | [66](video/info_bar.v#L66) |
| `P2_X` | `P1_X` | [66](video/info_bar.v#L66) |
| `H1_X` | `P0_HEART_X` | [67](video/info_bar.v#L67) |
| `H2_X` | `P1_HEART_X` | [67](video/info_bar.v#L67) |
| `SC_X` | `SCORE_X` | [68](video/info_bar.v#L68) |
| `I1_X` | `PAUSE_X` | [70](video/info_bar.v#L70) |
| `I2_X` | `DASH_X` | [70](video/info_bar.v#L70) |
| `I3_X` | `CAL_X` | [70](video/info_bar.v#L70) |
| `E1_X` | `RESET_X` | [72](video/info_bar.v#L72) |
| `E2_X` | `EXIT_X` | [72](video/info_bar.v#L72) |
| `p1_on` | `p0_on` | [139](video/info_bar.v#L139) |
| `p2_on` | `p1_on` | [139](video/info_bar.v#L139) |
| `p1_sh` | `p0_sh` | [140](video/info_bar.v#L140) |
| `p2_sh` | `p1_sh` | [140](video/info_bar.v#L140) |
| `k_centre_on` | `key_left_on` | [141](video/info_bar.v#L141) |
| `k_left_on` | `key_up_on` | [141](video/info_bar.v#L141) |
| `k_up_on` | `key_right_on` | [141](video/info_bar.v#L141) |
| `k_exit_on` | `key_exit_on` | [142](video/info_bar.v#L142) |
| `k_reset_on` | `key_reset_on` | [142](video/info_bar.v#L142) |
| `p1_digit` | `p0_digit` | [145](video/info_bar.v#L145) |
| `p2_digit` | `p1_digit` | [146](video/info_bar.v#L146) |
| `t_p1` | `t_p0` | [155](video/info_bar.v#L155) |
| `t_p2` | `t_p1` | [156](video/info_bar.v#L156) |
| `t_p1_s` | `t_p0_s` | [159](video/info_bar.v#L159) |
| `t_p2_s` | `t_p1_s` | [160](video/info_bar.v#L160) |
| `t_k_left` | `t_key_up` | [162](video/info_bar.v#L162) |
| `t_k_cent` | `t_key_left` | [163](video/info_bar.v#L163) |
| `t_k_up` | `t_key_right` | [164](video/info_bar.v#L164) |
| `t_k_rst` | `t_key_reset` | [166](video/info_bar.v#L166) |
| `t_k_exit` | `t_key_exit` | [167](video/info_bar.v#L167) |
| `rst_a` | `reset_a` | [199](video/info_bar.v#L199) |
| `rst_m` | `reset_m` | [199](video/info_bar.v#L199) |
| `i_rst` | `i_reset` | [204](video/info_bar.v#L204) |
| `p1_fill` | `p0_fill` | [209](video/info_bar.v#L209) |
| `p2_fill` | `p1_fill` | [209](video/info_bar.v#L209) |
| `d1_box` | `p0_dash_box` | [216](video/info_bar.v#L216) |
| `d2_box` | `p1_dash_box` | [217](video/info_bar.v#L217) |
| `d1_in` | `p0_dash_in` | [218](video/info_bar.v#L218) |
| `d2_in` | `p1_dash_in` | [219](video/info_bar.v#L219) |
| `d1_pos` | `p0_dash_pos` | [223](video/info_bar.v#L223) |
| `d2_pos` | `p1_dash_pos` | [224](video/info_bar.v#L224) |
| `d1_white` | `p0_dash_lit` | [225](video/info_bar.v#L225) |
| `d2_white` | `p1_dash_lit` | [226](video/info_bar.v#L226) |
| `p1_col` | `p0_col` | [229](video/info_bar.v#L229) |
| `p2_col` | `p1_col` | [230](video/info_bar.v#L230) |

### phys/map_scanner.v

| Before | After | Line |
|---|---|---|
| `n` | `step` | [93](phys/map_scanner.v#L93) |

### video/pause_menu.v

| Before | After | Line |
|---|---|---|
| `btn` | `in_btn` | [71](video/pause_menu.v#L71) |
| `btop` | `btn_top` | [73](video/pause_menu.v#L73) |

### eth/rmii_rx.v

| Before | After | Line |
|---|---|---|
| `dv_n` | `dv_neg` | [20](eth/rmii_rx.v#L20) |
| `d_n` | `d_neg` | [21](eth/rmii_rx.v#L21) |

### video/round_end_fx.v

| Before | After | Line |
|---|---|---|
| `two_lives_p` | `opp_lives_p` | [14](video/round_end_fx.v#L14) |
| `blkpos_x` | `my_pos_x` | [15](video/round_end_fx.v#L15) |
| `blkpos_y` | `my_pos_y` | [16](video/round_end_fx.v#L16) |
| `twopos_x` | `opp_pos_x` | [17](video/round_end_fx.v#L17) |
| `twopos_y` | `opp_pos_y` | [18](video/round_end_fx.v#L18) |
| `two_sx` | `opp_sx` | [21](video/round_end_fx.v#L21) |
| `two_sy` | `opp_sy` | [22](video/round_end_fx.v#L22) |
| `lose_me_o` | `my_lost_o` | [24](video/round_end_fx.v#L24) |
| `lose_two_o` | `opp_lost_o` | [25](video/round_end_fx.v#L25) |
| `two_crack` | `opp_crack` | [28](video/round_end_fx.v#L28) |
| `rcd_s1` | `round_cd_s1` | [35](video/round_end_fx.v#L35) |
| `rcd_s2` | `round_cd_s2` | [35](video/round_end_fx.v#L35) |
| `bt` | `end_frame` | [42](video/round_end_fx.v#L42) |
| `lose_me` | `my_lost` | [43](video/round_end_fx.v#L43) |
| `lose_two` | `opp_lost` | [44](video/round_end_fx.v#L44) |
| `stage` | `crack_stage` | [47](video/round_end_fx.v#L47) |
| `my_ck` | `my_cell_stage` | [82](video/round_end_fx.v#L82) |
| `two_ck` | `opp_cell_stage` | [83](video/round_end_fx.v#L83) |
| `two_crack_q` | `opp_crack_q` | [84](video/round_end_fx.v#L84) |
| `pvx` | `piece_vx` | [93](video/round_end_fx.v#L93) |
| `pvy` | `piece_vy` | [102](video/round_end_fx.v#L102) |
| `lcx` | `lost_x` | [112](video/round_end_fx.v#L112) |
| `lcy` | `lost_y` | [113](video/round_end_fx.v#L113) |
| `pt` | `fly_frame` | [115](video/round_end_fx.v#L115) |
| `pt2` | `fall_px` | [116](video/round_end_fx.v#L116) |
| `part_on` | `piece_hit` | [118](video/round_end_fx.v#L118) |
| `px` | `piece_x` | [122](video/round_end_fx.v#L122) |
| `py` | `piece_y` | [122](video/round_end_fx.v#L122) |
| `ddx` | `off_x` | [127](video/round_end_fx.v#L127) |
| `ddy` | `off_y` | [128](video/round_end_fx.v#L128) |
| `part_q` | `piece_shade` | [134](video/round_end_fx.v#L134) |

### sim/tb_game_fsm.v

| Before | After | Line |
|---|---|---|
| `rst` | `rst_n` | [18](sim/tb_game_fsm.v#L18) |
| `lost0` | `p0_link_lost` | [19](sim/tb_game_fsm.v#L19) |
| `lost1` | `p1_link_lost` | [19](sim/tb_game_fsm.v#L19) |
| `req_my` | `p0_req_t` | [20](sim/tb_game_fsm.v#L20) |
| `req_two` | `p1_req_t` | [20](sim/tb_game_fsm.v#L20) |
| `lives0` | `p0_lives` | [21](sim/tb_game_fsm.v#L21) |
| `lives1` | `p1_lives` | [21](sim/tb_game_fsm.v#L21) |
| `state` | `p0_state` | [25](sim/tb_game_fsm.v#L25) |
| `state1` | `p1_state` | [25](sim/tb_game_fsm.v#L25) |
| `timer` | `p0_timer` | [26](sim/tb_game_fsm.v#L26) |
| `timer1` | `p1_timer` | [26](sim/tb_game_fsm.v#L26) |
| `p0s` | `p0_score` | [27](sim/tb_game_fsm.v#L27) |
| `p0s1` | `p0_score_copy` | [27](sim/tb_game_fsm.v#L27) |
| `p1s` | `p1_score` | [27](sim/tb_game_fsm.v#L27) |
| `p1s1` | `p1_score_copy` | [27](sim/tb_game_fsm.v#L27) |
| `mo` | `p0_match_over` | [28](sim/tb_game_fsm.v#L28) |
| `mo1` | `p1_match_over` | [28](sim/tb_game_fsm.v#L28) |
| `rt` | `p0_respawn_t` | [29](sim/tb_game_fsm.v#L29) |
| `rt1` | `p1_respawn_t` | [29](sim/tb_game_fsm.v#L29) |
| `p0` | `fsm_p0` | [31](sim/tb_game_fsm.v#L31) |
| `p1` | `fsm_p1` | [38](sim/tb_game_fsm.v#L38) |
| `rt_was` | `respawn_t_was` | [48](sim/tb_game_fsm.v#L48) |
| `press_my` | `press_p0` | [82](sim/tb_game_fsm.v#L82) |
| `press_two` | `press_p1` | [83](sim/tb_game_fsm.v#L83) |

### sim/tb_marble_fsm.v

| Before | After | Line |
|---|---|---|
| `rst` | `rst_n` | [27](sim/tb_marble_fsm.v#L27) |
| `tpx` | `opp_pos_x` | [30](sim/tb_marble_fsm.v#L30) |
| `tpy` | `opp_pos_y` | [30](sim/tb_marble_fsm.v#L30) |
| `tvx` | `opp_vel_x` | [31](sim/tb_marble_fsm.v#L31) |
| `tvy` | `opp_vel_y` | [31](sim/tb_marble_fsm.v#L31) |
| `tdcd` | `opp_dash_cd` | [32](sim/tb_marble_fsm.v#L32) |
| `ax` | `acl_x_in` | [33](sim/tb_marble_fsm.v#L33) |
| `ay` | `acl_y_in` | [33](sim/tb_marble_fsm.v#L33) |
| `px` | `my_pos_x` | [35](sim/tb_marble_fsm.v#L35) |
| `py` | `my_pos_y` | [35](sim/tb_marble_fsm.v#L35) |
| `blklives` | `my_lives` | [36](sim/tb_marble_fsm.v#L36) |
| `blkdash_cd` | `my_dash_cd` | [37](sim/tb_marble_fsm.v#L37) |
| `g` | `dut` | [41](sim/tb_marble_fsm.v#L41) |
| `ms_was` | `marble_state_was` | [61](sim/tb_marble_fsm.v#L61) |
| `cd_was` | `dash_cd_was` | [62](sim/tb_marble_fsm.v#L62) |

### video/tile_map.v

| Before | After | Line |
|---|---|---|
| `SPIKE` | `WALL` | [30](video/tile_map.v#L30) |
| `PUDDLE` | `ICE` | [32](video/tile_map.v#L32) |
| `col80` | `col_px` | [50](video/tile_map.v#L50) |
| `row80` | `row_px` | [51](video/tile_map.v#L51) |
| `s_he` | `s_has_e` | [64](video/tile_map.v#L64) |
| `s_hn` | `s_has_n` | [64](video/tile_map.v#L64) |
| `s_hs` | `s_has_s` | [64](video/tile_map.v#L64) |
| `s_hw` | `s_has_w` | [64](video/tile_map.v#L64) |
| `s_i` | `s_idx` | [65](video/tile_map.v#L65) |
| `s_ie` | `s_idx_e` | [66](video/tile_map.v#L66) |
| `s_in` | `s_idx_n` | [66](video/tile_map.v#L66) |
| `s_is` | `s_idx_s` | [66](video/tile_map.v#L66) |
| `s_iw` | `s_idx_w` | [66](video/tile_map.v#L66) |
| `s_ine` | `s_idx_ne` | [67](video/tile_map.v#L67) |
| `s_inw` | `s_idx_nw` | [67](video/tile_map.v#L67) |
| `s_ise` | `s_idx_se` | [67](video/tile_map.v#L67) |
| `s_isw` | `s_idx_sw` | [67](video/tile_map.v#L67) |

### top.v

| Before | After | Line |
|---|---|---|
| `bt1` | `btn_s1` | [60](top.v#L60) |
| `bt2` | `btn_s2` | [60](top.v#L60) |
| `pl1` | `player_s1` | [61](top.v#L61) |
| `timer` | `clk_cnt` | [64](top.v#L64) |
| `ms` | `ms_cnt` | [65](top.v#L65) |
| `pb_q` | `btn_prev` | [66](top.v#L66) |
| `press` | `btn_press` | [67](top.v#L67) |
| `pause_s` | `my_pause_t` | [70](top.v#L70) |
| `ng_s` | `my_new_game_t` | [71](top.v#L71) |
| `me_s` | `my_edit_t` | [72](top.v#L72) |
| `mr_s` | `my_map_reset_t` | [73](top.v#L73) |
| `spd_t` | `my_speed_t` | [74](top.v#L74) |
| `twopause` | `opp_pause_t` | [75](top.v#L75) |
| `twong` | `opp_new_game_t` | [76](top.v#L76) |
| `twome` | `opp_edit_t` | [77](top.v#L77) |
| `twomr` | `opp_map_reset_t` | [78](top.v#L78) |
| `two_spd_t` | `opp_speed_t` | [79](top.v#L79) |
| `next_spd` | `next_speed` | [83](top.v#L83) |
| `state_cd` | `state_timer` | [87](top.v#L87) |
| `blkscore` | `my_score` | [90](top.v#L90) |
| `twoscore` | `opp_score` | [91](top.v#L91) |
| `blkpos` | `my_pos` | [94](top.v#L94) |
| `blkvel_x` | `my_vel_x` | [95](top.v#L95) |
| `blkvel_y` | `my_vel_y` | [95](top.v#L95) |
| `blkhit` | `my_hit` | [96](top.v#L96) |
| `blkdash_cd` | `my_dash_cd` | [97](top.v#L97) |
| `blklives` | `my_lives` | [98](top.v#L98) |
| `blkflash` | `my_flash` | [99](top.v#L99) |
| `twopos` | `opp_pos` | [102](top.v#L102) |
| `twovel_x` | `opp_vel_x` | [103](top.v#L103) |
| `twovel_y` | `opp_vel_y` | [103](top.v#L103) |
| `twohit` | `opp_hit` | [104](top.v#L104) |
| `twodash_cd` | `opp_dash_cd` | [105](top.v#L105) |
| `twolives` | `opp_lives` | [106](top.v#L106) |
| `twoflash` | `opp_flash` | [107](top.v#L107) |
| `mchangebtn` | `key_any` | [110](top.v#L110) |
| `mrowbtn` | `key_row` | [111](top.v#L111) |
| `mcolbtn` | `key_col` | [112](top.v#L112) |
| `pcbconn` | `pcb_present` | [113](top.v#L113) |
| `mchange` | `map_key` | [114](top.v#L114) |
| `mrow` | `map_row` | [115](top.v#L115) |
| `mcol` | `map_col` | [116](top.v#L116) |
| `bad` | `rx_bad` | [120](top.v#L120) |
| `ok` | `rx_ok` | [120](top.v#L120) |
| `quiet` | `quiet_cnt` | [123](top.v#L123) |

### video/vga.v

| Before | After | Line |
|---|---|---|
| `rst` | `rst_n` | [14](video/vga.v#L14) |

### marble_clash_tiles/docs/floor_docs.md (pseudo-code, step 4)

| Before | After |
|---|---|
| `PUDDLE` | `ICE` |
| `puddle_px` | `ice_px` |
| `SPIKE` | `WALL` |
| `spike_px` | `wall_px` |
