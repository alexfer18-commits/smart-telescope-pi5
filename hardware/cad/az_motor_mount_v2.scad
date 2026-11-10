// Azimuth motor mount v2: raised plate, 2 opposed wing tabs, 2 ribs.
// Datum: bottom-centre of the plate, Z up. Plate Z = 0..6, tower to Z = 46.
// The 4 standoffs are a SEPARATE print (az_standoff.stl), Z = 0 down to -45.
// Print: as modelled, plate and tabs flat on the bed, 52 mm tall, no supports.
$fn = 64;

plate_w      = 50;
plate_t      = 6;
nema_hole_d  = 3.4;
nema_pitch   = 31;
shaft_hole_d = 24;

tower_od     = 30;
tower_id     = 22;
tower_h      = 40;
hub_bay_h    = 15;
shoulder_id  = 18;
bearing_h    = 7;

tab_w        = 32;    // tab width in X
tab_in       = 18;    // buried in the plate
tab_out      = 37;    // outer edge
tab_t        = 6;
tab_hole_d   = 4.5;
tab_hole_x   = 10;    // +/-10 -> 20 mm apart, centred on the tab
tab_hole_y   = 30;

rib_t        = 6;
rib_out      = 25;    // rib foot, measured in Y
rib_top      = 20;    // rib height on the tower

window_d     = 12;
window_z     = 14;

so_h         = 45;    // standoff height: 5 mm clear over a 40 mm motor
eps          = 0.01;

z_top  = plate_t + tower_h;
z_bay  = plate_t + hub_bay_h;
z_seat = z_top - bearing_h;

assert(z_seat > z_bay, "hub bay and bearing seat overlap");
assert(window_z - window_d/2 > plate_t + 1, "access window would leave a sliver above the plate");
assert(window_z + window_d/2 <= z_bay - 1, "access window would break the bore ceiling");
assert(tab_hole_y + tab_hole_d/2 < tab_out - 4, "tab hole too close to the outer edge");
assert(tab_hole_x + tab_hole_d/2 < tab_w/2 - 3, "tab hole too close to the side edge");
assert(rib_out < tab_out, "rib foot longer than the tab");
assert(rib_top < z_bay, "rib would reach the hub bay");

module wing() {
  translate([-tab_w/2, tab_in, 0]) cube([tab_w, tab_out - tab_in, tab_t]);
  // triangular rib: 6 mm wide, foot on the tab, leaning on the tower (51.8 deg)
  rotate([0, 90, 0]) linear_extrude(height = rib_t, center = true)
    polygon([[-plate_t, tab_in - 4], [-plate_t, rib_out], [-rib_top, tab_in - 4]]);
}

module wing_holes() {
  for (x = [-tab_hole_x, tab_hole_x])
    translate([x, tab_hole_y, -eps]) cylinder(d = tab_hole_d, h = tab_t + 2*eps);
}

module az_motor_mount_v2() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      translate([0, 0, plate_t]) cylinder(d = tower_od, h = tower_h);
      wing(); mirror([0, 1, 0]) wing();
    }
    translate([0, 0, -eps]) cylinder(d = shaft_hole_d, h = plate_t + 2*eps);
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*nema_pitch/2, sy*nema_pitch/2, -eps])
        cylinder(d = nema_hole_d, h = plate_t + 2*eps);
    // bore: hub bay, bearing shoulder, bearing seat
    translate([0, 0, plate_t - eps]) cylinder(d = tower_id, h = hub_bay_h + 2*eps);
    translate([0, 0, z_bay - eps]) cylinder(d = shoulder_id, h = (z_seat - z_bay) + 2*eps);
    translate([0, 0, z_seat - eps]) cylinder(d = tower_id, h = bearing_h + 2*eps);
    // access window to the hub grub screw
    translate([9, 0, window_z]) rotate([0, 90, 0]) cylinder(d = window_d, h = 8);
    wing_holes(); mirror([0, 1, 0]) wing_holes();
  }
}

echo(str("plate ", plate_w, "x", plate_w, "x", plate_t, ", tower ", tower_od, "/", tower_id, " h", tower_h, " -> ", z_top));
echo(str("tabs: 2 x ", tab_w, " wide, 2 x M4 d", tab_hole_d, " at x +/-", tab_hole_x, " y ", tab_hole_y));
echo(str("standoffs: 4 x d10 x ", so_h, " at (+/-10, +/-30), separate print"));

az_motor_mount_v2();
