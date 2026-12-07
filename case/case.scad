// SSR controller case. All dimensions in mm.
// Top plate only so far (display mount). Orientation: outside face on z=0 (print face-down);
// the display cradle faces +z.
$fn = 48;

// ---- case ----
case_w = 70;      // X
case_vh    = 42;  // overall vertical height of the case (Z); set by the stack-vs-encoder clearance below
case_h_min = 36;  // front-to-back depth of the top plate (plate Y) minimum; grows if the encoder boards need it (see below)
wall   = 2;

// ---- display (SSD1306 module) ----
disp_w      = 27.6;
disp_h      = 28;
glass_t     = 1.8;    // glass sits flush against the plate's inner face
board_t     = 1.4;    // glass top to board bottom = 3.2 total
stack_t     = glass_t + board_t;
hole_sq     = 23.5;   // mounting hole square (only used to place the window; holes unused)
win_w       = 26;
win_h       = 15;
win_below   = 2;      // window TOP edge is this far below the upper hole centers (assumption)
disp_x      = 0;      // display centre offset from plate centre
disp_y      = 0;

// ---- window bevel: widest on the outside face, exactly win_w x win_h on the inside face ----
bevel_deg   = 45;     // taper angle from vertical
bevel       = wall * tan(bevel_deg);

// ---- snap-in cradle (no bolts) ----
clr         = 0.2;    // clearance around the board
tw          = 1.2;    // cradle wall thickness
corner_w    = 6;      // width of lips / latches at the corners (corners are component-free)
lip_ov      = 1.0;    // how far lips overlap the board back (components start 1.5 from the edge)
lip_gap     = 0.5;    // gap between board back and lip underside (lets the board tilt in)
lip_t       = 0.8;    // lip thickness
arm_t       = 0.8;    // latch arm thickness (thin = flexible; test print, PETG tolerates it better)
hook_ov     = 0.8;    // latch hook overlap onto the board back
hook_gap    = 0.2;    // gap between board back and the hook underside
hook_t      = 0.8;    // hook height at the arm

// ---- encoders (KY-040), one either side of the display; #1 (duty) left, #2 (duration) right ----
// Board seen from the front, connectors along the top edge pointing away from the face.
enc_bw        = 19;     // board width
enc_bh        = 26;     // board height
enc_body_w    = 11.75;  // encoder body face (meets the plate)
enc_body_h    = 12;
enc_body_x    = 2;      // body face lower-left corner from the board's left edge
enc_body_y    = 5;      //   ... and from the board's bottom edge
shaft_d       = 7;      // threaded bushing
shaft_clr     = 0.3;    // extra clearance on the plate hole
enc_body_depth = 6.7;   // body height: plate inner face to board front (measured)
enc_board_t   = 1.6;    // PCB thickness (assumed)
enc_back_t    = 2.5;    // board plus solder tails, measured: how far below the board front the lowest part reaches
enc_clr       = 0.2;    // clearance around the body in its ridge
ridge_w       = 1.2;
ridge_h       = 1.2;    // "slight" ridge on the inner face; stops the body turning
case_margin   = 0.5;    // min gap between a board edge and the case's inner wall

// shaft position relative to the board's lower-left corner
enc_sx = enc_body_x + enc_body_w/2;
enc_sy = enc_body_y + enc_body_h/2;
// Shaft offset from the display centre: body sits right next to the display cradle's side
// wall (which doubles as that side of its ridge).
enc_dx = disp_w/2 + 0.2 + 1.2 + enc_clr + enc_body_w/2;   // = px + tw + enc_clr + half body
enc_top    = enc_bh - enc_sy;   // board extent above / below the shaft
enc_bottom = enc_sy;
enc_y  = disp_y + disp_h/2 - enc_top;   // encoder board tops level with the display board top
// vertical extent needed inside the case: encoder boards and the display cradle (top wall, latch arms)
half_h_need = max(enc_y + enc_top, enc_bottom - enc_y,
                  disp_h/2 + clr + tw, disp_h/2 + clr + arm_t);
case_h = max(case_h_min, 2*(half_h_need + case_margin + wall));
echo(enc_y = enc_y, enc_board_bottom = enc_y - enc_bottom, case_h = case_h, enc_dx = enc_dx, right_board_edge = enc_dx + enc_bw - enc_sx, inner_half_w = case_w/2 - wall);

win_cy = hole_sq/2 - win_below - win_h/2;   // window centre relative to board centre
px = disp_w/2 + clr;      // pocket half extents
py = disp_h/2 + clr;

module window() {
    e = 0.01;
    hull() {
        translate([-win_w/2, -win_h/2, wall - e]) cube([win_w, win_h, e + 0.5]);
        translate([-win_w/2 - bevel, -win_h/2 - bevel, -0.5])
            cube([win_w + 2*bevel, win_h + 2*bevel, 0.5 + e]);
    }
}

// Extrude a polygon given in (y, z) -- z measured from the plate's inner face -- along +x.
module yz_prism(x0, len, pts) {
    translate([x0, 0, wall - 0.01])
        rotate([90, 0, 90]) linear_extrude(height = len) polygon(pts);
}

module cradle() {
    // side walls and top wall: locate the board
    for (sx = [-1, 1])
        translate([sx*(px + tw/2), 0, wall + stack_t/2 - 0.005])
            cube([tw, 2*py + 2*tw, stack_t + 0.01], center = true);
    translate([0, py + tw/2, wall + stack_t/2 - 0.005])
        cube([2*px + 2*tw, tw, stack_t + 0.01], center = true);

    // rigid lips at the two top corners: ledge over the board back
    lz = stack_t + lip_gap;
    for (sx = [-1, 1])
        yz_prism(sx > 0 ? px + tw - corner_w : -px - tw, corner_w, [
            [py, 0], [py + tw, 0], [py + tw, lz + lip_t], [py - lip_ov, lz + lip_t],
            [py - lip_ov, lz], [py, lz]
        ]);

    // flexible latch arms at the two bottom corners: ramped hook catches the board back
    hz = stack_t + hook_gap;
    for (sx = [-1, 1])
        yz_prism(sx > 0 ? px + tw - corner_w : -px - tw, corner_w, [
            [-py - arm_t, 0], [-py, 0], [-py, hz], [-py + hook_ov, hz],
            [-py, hz + hook_t], [-py - arm_t, hz + hook_t]
        ]);
}

// Ridge around one encoder body on the inner face. `open_side` (+1 = +x, -1 = -x) is the side
// facing the display, where the display cradle's wall already does the job.
module enc_ridge(open_side) {
    bw = enc_body_w + 2*enc_clr;
    bh = enc_body_h + 2*enc_clr;
    // top and bottom walls
    for (sy = [-1, 1])
        translate([0, sy*(bh/2 + ridge_w/2), wall + ridge_h/2 - 0.005])
            cube([bw + 2*ridge_w, ridge_w, ridge_h + 0.01], center = true);
    // outer side wall (away from the display)
    translate([-open_side*(bw/2 + ridge_w/2), 0, wall + ridge_h/2 - 0.005])
        cube([ridge_w, bh, ridge_h + 0.01], center = true);
}

module top_plate() {
    difference() {
        translate([-case_w/2, -case_h/2, 0]) cube([case_w, case_h, wall]);
        translate([disp_x, disp_y + win_cy, 0]) window();
        for (sx = [-1, 1])
            translate([disp_x + sx*enc_dx, enc_y, -0.01])
                cylinder(d = shaft_d + shaft_clr, h = wall + 0.02);
    }
    translate([disp_x, disp_y, 0]) cradle();
    for (sx = [-1, 1])
        translate([disp_x + sx*enc_dx, enc_y, 0]) enc_ridge(-sx);
}

// ---------------------------------------------------------------------------
// Feather M0 + Proto stack, behind the FRONT face (the 70 x case_vh face, not the display face).
// Front-face coordinates (u, v): u = right as seen from outside, v = up from the case bottom.
// Proto-board coordinates (px_, py_) in mm: lower-left corner of the proto, as seen from the front.
// ---------------------------------------------------------------------------
in = 25.4;
proto_w   = 2.0*in;   proto_h = 0.9*in;   proto_t = 1.6;
m0_w      = 2.1*in;                       // M0 sits BEHIND the proto, flush with its left end (USB end, exits the left face)
m0_ext    = 0.1*in;                       //   and overhangs the proto's RIGHT edge by 0.1" (long header along the bottom)
stack_th  = 0.56*in;                      // proto + headers + M0, overall
standoff  = 10;
fp_hole_d = 2.7;                          // clearance for 2.5 mm bolts through the front wall
fp_right_clr  = 2;                        // M0 right edge to inner right wall (final width TBD: USB micro-to-C adapter)
fp_bottom_clr = 5;                        // proto bottom edge to inner floor
proto_hole = [[0.1*in, 0.1*in], [1.9*in, 0.1*in], [0.1*in, 0.8*in], [1.9*in, 0.8*in]];

// proto lower-left corner in front-face coordinates
proto_u = case_w/2 - wall - fp_right_clr - m0_ext - proto_w;   // u measured from the case centre line
proto_v = wall + fp_bottom_clr;                       // v measured from the case bottom
proto_y = wall + standoff;                            // depth of the proto's component face behind the outer front face

// connector openings in proto coordinates (inches -> mm), on the proto's 0.05" grid
out_w = 0.3*in;   out_h = 0.55*in;         // pair on the right
out_x0 = proto_w - 0.25*in - out_w;        // 0.25" from the proto right edge (was 0.35, moved right per test print)
out_y0 = 0.2*in;                           // 0.2" from the bottom edge
exp_w = 0.3*in;   exp_h = 0.25*in;         // single connector on the left
exp_x0 = 0.2*in;                           // 0.2" from the proto left edge
exp_y0 = 0.2*in;
open_clr = 0.3;                            // clearance added on every side of each opening (iterate from prints)
// vertical clearance check (world Z, up from the case bottom): stack top vs what hangs from the top plate
stack_top_z   = proto_v + proto_h;
plate_inner_z = case_vh - wall;
enc_under_z   = plate_inner_z - enc_body_depth - enc_back_t;            // lowest point of the encoder boards incl. solder tails
disp_hook_z   = plate_inner_z - (stack_t + 2.5);                         // display board back + ~2.5 mm tails (hooks are higher)
echo(stack_top_z = stack_top_z, enc_under_z = enc_under_z, enc_gap = enc_under_z - stack_top_z,
     disp_hook_z = disp_hook_z, disp_gap = disp_hook_z - stack_top_z,
     case_vh_needed_zero_clearance = case_vh - (enc_under_z - stack_top_z));
connector_len = 0.5*in;                    // connectors protrude this far from the proto face

module front_panel() {
    // local frame: x = u, y = v - case_vh/2, z inward from the outside face
    difference() {
        translate([-case_w/2, -case_vh/2, 0]) cube([case_w, case_vh, wall]);
        for (h = proto_hole)
            translate([proto_u + h[0], proto_v + h[1] - case_vh/2, -0.01])
                cylinder(d = fp_hole_d, h = wall + 0.02);
        translate([proto_u + out_x0 - open_clr, proto_v + out_y0 - case_vh/2 - open_clr, -0.01])
            cube([out_w + 2*open_clr, out_h + 2*open_clr, wall + 0.02]);
        translate([proto_u + exp_x0 - open_clr, proto_v + exp_y0 - case_vh/2 - open_clr, -0.01])
            cube([exp_w + 2*open_clr, exp_h + 2*open_clr, wall + 0.02]);
    }
}

// ---------------------------------------------------------------------------
// Parts. Each printable part is exported mirrored in X: the local models are drawn as seen from
// OUTSIDE (x right), but the local frame is right-handed with z pointing INTO the case, so the
// physical part is the mirror image.   openscad -D 'part="plate"' -o plate.stl case.scad
// ---------------------------------------------------------------------------
part = "assembly";   // "plate" | "front" | "assembly"

module ghost_front() {   // world: X right, Y = depth from the front face, Z up from the bottom
    // proto + M0 stack
    color("seagreen", 0.5) translate([proto_u, proto_y, proto_v]) cube([proto_w, stack_th, proto_h]);
    color("seagreen", 0.5) translate([proto_u, proto_y + stack_th - 1.6, proto_v]) cube([m0_w, 1.6, proto_h]);
    // connectors
    color("orange", 0.7) translate([proto_u + out_x0, proto_y - connector_len, proto_v + out_y0]) cube([out_w, connector_len, out_h]);
    color("orange", 0.7) translate([proto_u + exp_x0, proto_y - connector_len, proto_v + exp_y0]) cube([exp_w, connector_len, exp_h]);
    // standoffs
    for (h = proto_hole)
        color("white") translate([proto_u + h[0], wall, proto_v + h[1]]) rotate([-90, 0, 0]) cylinder(d = 5, h = standoff);
}

if (part == "plate")      mirror([1, 0, 0]) top_plate();
else if (part == "front") mirror([1, 0, 0]) front_panel();
else {
    // top plate: local (x,y,z) -> world (X = x, Y = y + case_h/2, Z = case_vh - z)
    multmatrix([[1,0,0,0],[0,1,0,case_h/2],[0,0,-1,case_vh],[0,0,0,1]]) {
        top_plate();
        // ghost of the display (glass + board); % = not exported
        %translate([disp_x - disp_w/2, disp_y - disp_h/2, wall]) cube([disp_w, disp_h, stack_t]);
        // ghost encoder boards (body height from the plate to the board is a placeholder: MEASURE)
        for (sx = [-1, 1])
            %translate([disp_x + sx*enc_dx - enc_sx, enc_y - enc_sy, wall])
                union() {
                    translate([enc_body_x, enc_body_y, 0]) cube([enc_body_w, enc_body_h, enc_body_depth]);
                    translate([0, 0, enc_body_depth]) cube([enc_bw, enc_bh, enc_board_t]);
                }
    }
    // front panel: local (x,y,z) -> world (X = x, Y = z, Z = y + case_vh/2)
    multmatrix([[1,0,0,0],[0,0,1,0],[0,1,0,case_vh/2],[0,0,0,1]]) front_panel();
    ghost_front();
}
