// Altitude motor mount: same plate / tabs / 4 standoffs as the AZ mount, but the
// bearing tower is horizontal (altitude axis = +Y, perpendicular to the 2020 rail).
// Datum: bottom-centre of the plate, Z up. Plate Z = 0..6. Altitude axis at
// (x = 0, z = 60), along Y. Motor hangs on the -Y side, hub exits on +Y.
// Print: as modelled -- plate on the bed, two vertical walls, 82 mm tall, no supports.
$fn = 64;

plate_w      = 50;
plate_t      = 6;

// tabs + standoff holes: identical interface to az_motor_mount_v2
tab_w        = 32;
tab_in       = 18;      // buried in the plate
tab_out      = 37;      // outer edge
tab_t        = 6;
tab_hole_d   = 4.5;
tab_hole_x   = 10;      // +/-10 -> 20 mm apart
tab_hole_y   = 30;

axis_z       = 60;
wall_w       = 40;
wall_top     = 82;

motor_y      = -24;     // motor wall: -24..-18 (6 thick)
motor_t      = 6;
nema_pitch   = 31;
nema_hole_d  = 3.4;
reg_d        = 22.2;    // NEMA 17 boss register, 22.0 nominal -> 0.2 clearance
reg_h        = 2.2;     // boss is 2 mm; 0.2 of bed clearance
shaft_hole_d = 10.2;

brg_y        = 16;      // bearing wall: 16..24 (8 thick)
brg_t        = 8;
brg_od       = 22;      // 608: 8 x 22 x 7, flush with the +Y face
brg_w        = 7;
lip_d        = 19;
lip_t        = 1;       // 1 + 7 = 8 = wall thickness

gus_hw       = 6;       // central gusset x +/-6
gus_top      = 34;

eps          = 0.01;

z_hole_bot   = axis_z - nema_pitch/2 - nema_hole_d/2;
z_hole_top   = axis_z + nema_pitch/2 + nema_hole_d/2;
z_tear       = axis_z + brg_od/2 * sqrt(2);   // 45 deg teardrop peak

assert(motor_y + motor_t < brg_y, "motor and bearing walls overlap");
assert(axis_z - brg_od/2 - 2 > plate_t, "bearing bore would break the plate top");
assert(nema_pitch/2 + nema_hole_d/2 < wall_w/2 - 2, "motor holes too close to the wall edge");
assert(z_hole_top < wall_top - 2, "top motor hole too close to the wall top");
assert(z_tear < wall_top - 2, "bearing teardrop would break the wall top");
assert(lip_t < brg_w, "lip thicker than the bearing");
assert(gus_top < axis_z - brg_od/2, "gusset would reach the bearing bore");

// teardrop: 45 deg roof so the horizontal bore prints without a 22 mm bridge
module td(d) {
  hull() {
    circle(d = d);
    translate([0, d/2 * 1.4143]) circle(d = 0.02);
  }
}

// extrude an XZ profile from y_start to y_start+h, centred at height z0
// (apex of the profile points +Z)
module prof_y(y_start, h, z0) {
  translate([0, y_start + h, z0]) rotate([90, 0, 0]) linear_extrude(height = h) children();
}

module wing() {
  // plain tab: the AZ rib leaned on the tower, and the ALT has no tower at y=14
  translate([-tab_w/2, tab_in, 0]) cube([tab_w, tab_out - tab_in, tab_t]);
}

module wing_holes() {
  for (x = [-tab_hole_x, tab_hole_x])
    translate([x, tab_hole_y, -eps]) cylinder(d = tab_hole_d, h = tab_t + 2*eps);
}

module alt_motor_mount() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      wing(); mirror([0, 1, 0]) wing();
      // two upright walls
      translate([-wall_w/2, motor_y, plate_t]) cube([wall_w, motor_t, wall_top - plate_t]);
      translate([-wall_w/2, brg_y,   plate_t]) cube([wall_w, brg_t,   wall_top - plate_t]);
      // central gusset joining both walls to the plate
      translate([-gus_hw, motor_y, plate_t]) cube([2*gus_hw, brg_y + brg_t - motor_y, gus_top - plate_t]);
    }
    // 4 x M3 NEMA (31 x 31) through the motor wall
    for (sx = [-1, 1], sz = [-1, 1])
      translate([sx*nema_pitch/2, motor_y - eps, axis_z + sz*nema_pitch/2])
        rotate([-90, 0, 0]) cylinder(d = nema_hole_d, h = motor_t + 2*eps);
    // motor boss register + shaft clearance
    translate([0, motor_y - eps, axis_z]) rotate([-90, 0, 0]) cylinder(d = reg_d, h = reg_h + eps);
    translate([0, motor_y + reg_h, axis_z]) rotate([-90, 0, 0]) cylinder(d = shaft_hole_d, h = motor_t - reg_h + 2*eps);
    // 608 seat (7) + retaining lip (1), both with a printable teardrop roof
    prof_y(brg_y + lip_t, brg_w, axis_z) td(brg_od);
    prof_y(brg_y - eps, lip_t + 2*eps, axis_z) td(lip_d);
    // 4 x M4 tab / standoff holes
    wing_holes(); mirror([0, 1, 0]) wing_holes();
  }
}

echo(str("plate ", plate_w, "x", plate_w, "x", plate_t, "; walls x +/-", wall_w/2, " z ", plate_t, "..", wall_top));
echo(str("altitude axis Y at z ", axis_z, "; motor wall y ", motor_y, "..", motor_y + motor_t, ", bearing wall y ", brg_y, "..", brg_y + brg_t));
echo(str("608 seat d", brg_od, " x ", brg_w, " + lip d", lip_d, " x ", lip_t, " (teardrop roof to z ", z_tear, ")"));
echo(str("NEMA: 4 x M3 d", nema_hole_d, " at ", nema_pitch, "x", nema_pitch, " centred on the axis; register d", reg_d, " x ", reg_h));
echo(str("standoffs: 4 x d10 x 45 at (+/-10, +/-30), reused az_standoff.stl"));

alt_motor_mount();
