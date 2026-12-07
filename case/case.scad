// SSR controller case. All dimensions in mm.
// Case body, open at the BOTTOM (removable lid). Local frame: top (display) face on z=0, printed face-down; z points INTO the case.
// Printable parts are exported mirrored in X (see 'Parts' below).
$fn = 48;

// ---- case ----
wall   = 1.6;
case_vh    = 44;  // overall vertical height of the case (Z); the extra height sits below the stack for wiring
case_h_min = 38;  // front-to-back depth of the top plate (plate Y) minimum; grows if the encoder boards need it (see below)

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
hook_t      = 0.8;    // (unused: latch arms removed)
post_w      = 4.5;    // square screw posts at the bottom mounting holes
post_hole_d = 1.6;    // for the user's screws; blind
post_blind  = 0.4;    // hole continues this far into the plate (plate keeps wall - post_blind)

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
// Width is set by the top-face layout: the encoder boards are the widest thing inside.
// layout_center = "display": display centred on the plate (symmetric knobs), width set by the wider board side.
// layout_center = "group":   display shifted so the two boards are centred; narrower, display slightly off-centre.
layout_center = "display";
case_w = layout_center == "display"
    ? 2*(max(enc_dx + enc_sx, enc_dx + enc_bw - enc_sx) + case_margin + wall)
    : (2*enc_dx + enc_bw) + 2*(case_margin + wall);
disp_x      = layout_center == "display" ? 0 : -((enc_dx + enc_bw - enc_sx) - (enc_dx + enc_sx))/2;   // display centre offset from plate centre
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

    // screw posts at the two bottom mounting holes: square, run out to the side wall and the board's bottom edge.
    // The board sits on them (glass_t high); screws enter from behind into a blind hole (nothing through the plate).
    for (sx = [-1, 1])
        difference() {
            translate([sx > 0 ? sx*hole_sq/2 - post_w/2 : -px, -py, wall - 0.01])
                cube([px - (hole_sq/2 - post_w/2), -hole_sq/2 + post_w/2 + py, glass_t + 0.01]);
            translate([sx*hole_sq/2, -hole_sq/2, wall - post_blind])
                cylinder(d = post_hole_d, h = glass_t + post_blind + 0.1, $fn = 24);
        }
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
m0_left_gap   = 0.5;                      // M0 left (USB) edge to the inner left wall; no adapter inside the case
stack_gap     = 0.94;                     // stack top to the lowest encoder-board part (solder tails)
proto_hole = [[0.1*in, 0.1*in], [1.9*in, 0.1*in], [0.1*in, 0.8*in], [1.9*in, 0.8*in]];

// proto lower-left corner in front-face coordinates
proto_u = -case_w/2 + wall + m0_left_gap;    // u measured from the case centre line; stack is pushed against the left wall
plate_inner_z = case_vh - wall;
enc_under_z   = plate_inner_z - enc_body_depth - enc_back_t;            // lowest point of the encoder boards incl. solder tails
proto_v = enc_under_z - stack_gap - proto_h;           // v measured from the case bottom (open side); extra height sits below for wires
fp_bottom_clr = proto_v - wall;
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
disp_hook_z   = plate_inner_z - (stack_t + 2.5);                         // display board back + ~2.5 mm tails (hooks are higher)
echo(stack_top_z = stack_top_z, enc_under_z = enc_under_z, enc_gap = enc_under_z - stack_top_z,
     disp_hook_z = disp_hook_z, disp_gap = disp_hook_z - stack_top_z,
     case_vh_needed_zero_clearance = case_vh - (enc_under_z - stack_top_z));
// micro-USB jack in the LEFT face. Jack lies flat on the M0: width along the board's short edge
// (case Z), height across the board (case Y). Sizes are PLACEHOLDERS for the receptacle: MEASURE.
usb_w   = 7.5;          // along Z
usb_h   = 2.5;          // along Y
usb_clr = 0.3;          // clearance each side
usb_y   = wall + 0.7*in;               // depth of the jack centre from the OUTER front face (0.7" past the inner face)
usb_z   = proto_v + proto_h/2;         // centred on the M0/proto left edge
echo(case_w = case_w, case_h = case_h, case_vh = case_vh, disp_x = disp_x, usb_y = usb_y, usb_z = usb_z,
     m0_right_gap_to_wall = case_w/2 - wall - (proto_u + m0_w));
connector_len = 0.5*in;                    // connectors protrude this far from the proto face

// ---- bottom lid: a thick plate sitting INSIDE the opening, flush with the rim, on four corner bosses ----
// Four M3 countersunk bolts into heat-set inserts. The shell prints top-face-down, so each boss grows a 45 deg
// gusset toward the top plate (hull down to the wall corner) and needs no support.
lid_t        = 3;       // lid thickness (thicker than the walls; the countersunk heads need depth)
lid_clr      = 0.2;     // lid-to-wall clearance
boss_od      = 6.4;
boss_len     = 6.5;     // from the lid's inner face toward the top plate
boss_inset   = 3.0;     // screw axis distance from both inner wall faces (the printed shell: 2.8 mm to the lid edges)
ins_d        = 3.75;    // insert hole
ins_depth    = 5.5;     // 4 mm insert + 1.5 mm for displaced plastic
lid_hole_d   = 3.4;     // M3 clearance
csk_d        = 5.2;     // countersink head diameter at the outer face (90 deg)
lid_z0       = case_vh - lid_t;     // shell-local z of the lid's inner face (boss end faces)
// Front edge: two tabs on the front wall's inner face enter horizontal slots in the lid's front edge.
// The lid is full size. Assembly: tilt it (rear end low, ~5-15 deg), engage the slots on the tabs, rotate the
// rear end up into the opening onto the bosses, then fit the two rear screws; the tabs hold the front edge.
tab_w        = 10;
tab_t        = 1.0;     // tab thickness (Z)
tab_len      = 1.2;     // protrusion from the front wall's inner face
tab_x        = 20;      // tab centres at x = +/- tab_x
slot_h       = 1.4;     // slot height in the lid (tab_t + 0.4)
slot_d       = 1.6;     // slot depth into the lid's front edge (tab_len + 0.4)
slot_xclr    = 0.3;     // extra slot width each side
lid_len      = case_h - 2*wall - 2*lid_clr;   // FULL width of the opening

function screw_pts() = [
    for (sx = [-1, 1]) [sx*(case_w/2 - wall - boss_inset), case_h/2 - wall - boss_inset]   // rear corners only
];

module corner_pt(p) {   // tiny square at the wall corner this boss grows from
    translate([sign(p[0])*(case_w/2 - wall - 0.01) - 0.01, sign(p[1])*(case_h/2 - wall - 0.01) - 0.01]) square(0.02);
}
module boss2d(p) hull() { translate(p) circle(d = boss_od, $fn = 40); corner_pt(p); }

module lid_bosses() {
    for (p = screw_pts()) {
        reach = norm([abs(p[0]) - (case_w/2 - wall), abs(p[1]) - (case_h/2 - wall)]) + boss_od/2;   // 45 deg
        translate([0, 0, lid_z0 - boss_len]) linear_extrude(boss_len) boss2d(p);
        hull() {
            translate([0, 0, lid_z0 - boss_len]) linear_extrude(0.01) boss2d(p);
            translate([0, 0, lid_z0 - boss_len - reach]) linear_extrude(0.01) corner_pt(p);
        }
    }
}
module lid_insert_holes() {
    for (p = screw_pts())
        translate([p[0], p[1], lid_z0 - ins_depth]) cylinder(d = ins_d, h = ins_depth + 0.01, $fn = 40);
}

// Bottom lid, outer face on z=0 (prints outer-face-down; the countersinks open onto the bed side and are self-supporting).
// Drawn in shell-local x, y (seated position: front face lid_clr behind the front wall).
module lid() {
    lw = case_w - 2*wall - 2*lid_clr;
    y0 = -case_h/2 + wall + lid_clr;
    difference() {
        translate([-lw/2, y0, 0]) cube([lw, lid_len, lid_t]);
        for (sx = [-1, 1])
            translate([sx*tab_x - tab_w/2 - slot_xclr, y0 - 0.01, lid_t/2 - slot_h/2])
                cube([tab_w + 2*slot_xclr, slot_d + 0.01, slot_h]);
        for (p = screw_pts()) {
            translate([p[0], p[1], -0.01]) cylinder(d = lid_hole_d, h = lid_t + 0.02, $fn = 40);
            translate([p[0], p[1], -0.01]) cylinder(d1 = csk_d + 0.02, d2 = lid_hole_d, h = (csk_d - lid_hole_d)/2 + 0.01, $fn = 40);
        }
    }
}

// Whole case body: top plate + front, back, left and right walls, open at the BOTTOM (lid closes it).
// Local frame = the top plate's: x = world X, y = world Y - case_h/2 (toward the back), z = depth below the top face = case_vh - world Z.
module shell_raw() {
    difference() {
        union() {
            top_plate();
            translate([-case_w/2, -case_h/2, 0]) cube([wall, case_h, case_vh]);               // left
            translate([case_w/2 - wall, -case_h/2, 0]) cube([wall, case_h, case_vh]);          // right
            translate([-case_w/2, -case_h/2, 0]) cube([case_w, wall, case_vh]);                // front
            translate([-case_w/2, case_h/2 - wall, 0]) cube([case_w, wall, case_vh]);          // back
            lid_bosses();
            // lid tabs on the front wall's inner face
            for (sx = [-1, 1])
                translate([sx*tab_x - tab_w/2, -case_h/2 + wall - 0.01, lid_z0 + lid_t/2 - tab_t/2])
                    cube([tab_w, tab_len + 0.01, tab_t]);
        }
        lid_insert_holes();
        // front: standoff bolt holes
        for (h = proto_hole)
            translate([proto_u + h[0], -case_h/2 - 0.01, case_vh - (proto_v + h[1])])
                rotate([-90, 0, 0]) cylinder(d = fp_hole_d, h = wall + 0.02);
        // front: connector openings (proto-grid rectangles plus clearance)
        translate([proto_u + out_x0 - open_clr, -case_h/2 - 0.01, case_vh - (proto_v + out_y0 + out_h + open_clr)])
            cube([out_w + 2*open_clr, wall + 0.02, out_h + 2*open_clr]);
        translate([proto_u + exp_x0 - open_clr, -case_h/2 - 0.01, case_vh - (proto_v + exp_y0 + exp_h + open_clr)])
            cube([exp_w + 2*open_clr, wall + 0.02, exp_h + 2*open_clr]);
        // left: micro-USB jack
        translate([-case_w/2 - 0.01, -case_h/2 + usb_y - (usb_h/2 + usb_clr), case_vh - usb_z - (usb_w/2 + usb_clr)])
            cube([wall + 0.02, usb_h + 2*usb_clr, usb_w + 2*usb_clr]);
    }
}

// Fillet on the 8 exposed outer edges: 4 around the top (display) face and the 4 vertical corners.
// The bottom rim stays sharp so the lid seats flat.
fillet_r = 2;
module envelope() {
    hull() for (sx = [-1, 1], sy = [-1, 1]) {
        translate([sx*(case_w/2 - fillet_r), sy*(case_h/2 - fillet_r), fillet_r]) {
            sphere(r = fillet_r, $fn = 48);
            cylinder(r = fillet_r, h = case_vh - fillet_r, $fn = 48);
        }
    }
}
module shell() { intersection() { shell_raw(); envelope(); } }

// ---------------------------------------------------------------------------
// Parts. Each printable part is exported mirrored in X: the local models are drawn as seen from
// OUTSIDE (x right), but the local frame is right-handed with z pointing INTO the case, so the
// physical part is the mirror image.   openscad -D 'part="plate"' -o plate.stl case.scad
// ---------------------------------------------------------------------------
part = "assembly";   // "shell" | "lid" | "plate" | "assembly"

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

if (part == "shell")      mirror([1, 0, 0]) shell();
else if (part == "plate") mirror([1, 0, 0]) intersection() { top_plate(); envelope(); }
else if (part == "lid")   lid();   // outer face down on the bed
else {
    // top plate: local (x,y,z) -> world (X = x, Y = y + case_h/2, Z = case_vh - z)
    multmatrix([[1,0,0,0],[0,1,0,case_h/2],[0,0,-1,case_vh],[0,0,0,1]]) {
        shell();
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
    // lid: lid-local (x, y, z) -> world (X = x, Y = y + case_h/2, Z = z)
    color("steelblue", 0.6) translate([0, case_h/2, 0]) lid();
    ghost_front();
}
