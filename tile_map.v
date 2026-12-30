`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Module Name: tile_map
// Description: Looks up the map tile under a pixel: its type, the position inside it,
//   and which of its neighbours need edge shading.
//
//   PIPE = 0: tile_type / in_map / raised / wall_nb 1 clock late, u / v same clock
//             (game_top's collision probes rely on this)
//   PIPE = 1: one extra register stage for the 106 MHz pixel path in arena_draw:
//             tile_type / in_map / raised / wall_nb 2 clocks late, u / v 1 clock late
//////////////////////////////////////////////////////////////////////////////////
module tile_map #(
    parameter PIPE = 0
)(
    input              clk,
    input       [10:0] px,        // pixel x (0..1439)
    input       [10:0] py,        // pixel y (0..899)
    input      [359:0] map,       // 180 tiles, 2 bits each: tile (row, col) at bits [2*(row*18+col) +: 2]
    output reg  [1:0]  tile_type, // see localparams below
    output reg         in_map,    // 1 if pixel lies inside the tile area
    output reg  [7:0]  raised,    // neighbour isn't lava: {N, S, W, E, NW, NE, SW, SE}
    output reg  [2:0]  wall_nb,   // neighbour is a wall: {N, W, NW}
    output      [6:0]  u,         // x inside the tile (0..79)
    output      [6:0]  v          // y inside the tile (0..79)
);

    // Tile encodings
    localparam [1:0] FLOOR = 2'd0,
                     WALL  = 2'd1,
                     LAVA  = 2'd2,
                     ICE   = 2'd3;

    localparam COLS     = 18;
    localparam ROWS     = 10;
    localparam TILE     = 80;     // the divide below assumes 80 (= 16 * 5)
    localparam Y_OFFSET = 100;

    // ================= stage 1: pixel -> tile index and neighbour indexes =================
    // x / 80 == (x / 16) / 5: a free shift, then a small 7-bit divide by 5.
    wire [10:0] y_rel    = py - Y_OFFSET;
    wire [4:0]  tile_col = px[10:4]    / 7'd5;
    wire [4:0]  tile_row = y_rel[10:4] / 7'd5;
    wire        valid    = (py >= Y_OFFSET) && (py < Y_OFFSET + ROWS*TILE)
                           && (px < COLS*TILE);

    wire [7:0]  index    = tile_row * COLS + tile_col;

    // Position inside the tile: remainder = x - col*80, with *80 = (n<<6) + (n<<4)
    wire [10:0] col_px   = ({6'd0, tile_col} << 6) + ({6'd0, tile_col} << 4);   // the tile's left edge
    wire [10:0] row_px   = ({6'd0, tile_row} << 6) + ({6'd0, tile_row} << 4);   // the tile's top edge
    wire [10:0] u_full   = px    - col_px;
    wire [10:0] v_full   = y_rel - row_px;

    // Neighbours (for the edge shading in arena_draw). A neighbour off the edge of
    // the map counts as lava, so the outside of the arena gets no shading. The
    // index wraps on the edge rows/columns, but those lookups are masked by has_*.
    wire has_n = (tile_row != 5'd0);
    wire has_s = (tile_row != ROWS - 1);
    wire has_w = (tile_col != 5'd0);
    wire has_e = (tile_col != COLS - 1);

    // stage-1 results: registered when PIPE = 1, straight through when PIPE = 0
    reg        s_valid, s_has_n, s_has_s, s_has_w, s_has_e;
    reg [7:0]  s_idx;                                       // this tile
    reg [7:0]  s_idx_n,  s_idx_s,  s_idx_w,  s_idx_e;       // its neighbours: one row = 18 tiles
    reg [7:0]  s_idx_nw, s_idx_ne, s_idx_sw, s_idx_se;
    reg [6:0]  s_u, s_v;

    generate if (PIPE) begin : g_pipe
        always @(posedge clk) begin
            s_valid  <= valid;
            s_has_n  <= has_n;          s_has_s  <= has_s;
            s_has_w  <= has_w;          s_has_e  <= has_e;
            s_idx    <= index;
            s_idx_n  <= index - 8'd18;  s_idx_s  <= index + 8'd18;
            s_idx_w  <= index - 8'd1;   s_idx_e  <= index + 8'd1;
            s_idx_nw <= index - 8'd19;  s_idx_ne <= index - 8'd17;
            s_idx_sw <= index + 8'd17;  s_idx_se <= index + 8'd19;
            s_u      <= u_full[6:0];
            s_v      <= v_full[6:0];
        end
    end else begin : g_comb
        always @* begin
            s_valid  = valid;
            s_has_n  = has_n;          s_has_s  = has_s;
            s_has_w  = has_w;          s_has_e  = has_e;
            s_idx    = index;
            s_idx_n  = index - 8'd18;  s_idx_s  = index + 8'd18;
            s_idx_w  = index - 8'd1;   s_idx_e  = index + 8'd1;
            s_idx_nw = index - 8'd19;  s_idx_ne = index - 8'd17;
            s_idx_sw = index + 8'd17;  s_idx_se = index + 8'd19;
            s_u      = u_full[6:0];
            s_v      = v_full[6:0];
        end
    end endgenerate

    assign u = s_u;
    assign v = s_v;

    // ================= stage 2: read the map, register the results =================
    wire [1:0] t_n  = map[{s_idx_n,  1'b0} +: 2];
    wire [1:0] t_s  = map[{s_idx_s,  1'b0} +: 2];
    wire [1:0] t_w  = map[{s_idx_w,  1'b0} +: 2];
    wire [1:0] t_e  = map[{s_idx_e,  1'b0} +: 2];
    wire [1:0] t_nw = map[{s_idx_nw, 1'b0} +: 2];
    wire [1:0] t_ne = map[{s_idx_ne, 1'b0} +: 2];
    wire [1:0] t_sw = map[{s_idx_sw, 1'b0} +: 2];
    wire [1:0] t_se = map[{s_idx_se, 1'b0} +: 2];

    always @(posedge clk) begin
        in_map    <= s_valid;
        tile_type <= s_valid ? map[{s_idx, 1'b0} +: 2] : FLOOR;   // {index,0} = index*2
        raised    <= !s_valid ? 8'd0 : {
                     s_has_n            && (t_n  != LAVA),
                     s_has_s            && (t_s  != LAVA),
                     s_has_w            && (t_w  != LAVA),
                     s_has_e            && (t_e  != LAVA),
                     s_has_n && s_has_w && (t_nw != LAVA),
                     s_has_n && s_has_e && (t_ne != LAVA),
                     s_has_s && s_has_w && (t_sw != LAVA),
                     s_has_s && s_has_e && (t_se != LAVA) };
        wall_nb   <= !s_valid ? 3'd0 : {
                     s_has_n            && (t_n  == WALL),
                     s_has_w            && (t_w  == WALL),
                     s_has_n && s_has_w && (t_nw == WALL) };
    end

endmodule
