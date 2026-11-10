// Azimuth motor mount: 50x50 base + 608 bearing tower + 2020 anchor tabs
// Datum: bottom-centre, Z up. Plate Z = 0..6, tower Z = 6..46.
// Motor sits under the plate; the shaft comes up through the 24 mm hole.
$fn = 64;

plate_w        = 50;   // base plate edge
plate_t        = 6;    // base plate thickness
nema_hole_d    = 3.4;  // M3 clearance
nema_pitch     = 31;   // NEMA 17 mounting pattern
shaft_hole_d   = 24;   // shaft + collar clearance
tower_od       = 30;   // tower outside diameter
tower_id       = 22;   // bearing bore
tower_h        = 40;   // tower height above the plate
hub_bay_h      = 15;   // Z 6..21: free bore for the coupling hub
shoulder_id    = 18;   // Z 21..39: bearing shoulder
bearing_seat_h = 7;    // 608 width
tab_len        = 15;   // anchor tab length (5 mm overlaps the plate)
tab_w          = 12;   // anchor tab width
tab_t          = 6;    // anchor tab thickness
tab_hole_d     = 4.5;  // M4 clearance
tab_hole_r     = 30;   // anchor hole radius from the axis
window_d       = 12;   // access window for the hub set screw
window_z       = 14;   // window centre height: 8..20, clear of the plate and the bore ceiling
eps            = 0.01;

z_tower_top = plate_t + tower_h;         // 46
z_hub_top   = plate_t + hub_bay_h;       // 21
z_seat      = z_tower_top - bearing_seat_h;  // 39

assert(z_seat > z_hub_top, "hub bay and bearing seat overlap");
assert(window_z - window_d/2 > plate_t + 1, "access window would leave a sliver above the base plate");
assert(window_z + window_d/2 <= plate_t + hub_bay_h - 1, "access window would break the bore ceiling");
assert(tab_hole_r + tab_hole_d/2 <= plate_w/2 + tab_len - 3, "tab hole too close to the tab edge");
assert(tower_id > 20, "hub needs 22 mm of bore");

module az_motor_mount() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      translate([0, 0, plate_t]) cylinder(d = tower_od, h = tower_h);
      for (a = [0, 90, 180, 270]) rotate([0, 0, a])
        translate([plate_w/2 - 5, -tab_w/2, 0]) cube([tab_len, tab_w, tab_t]);
    }
    // shaft + collar clearance through the plate
    translate([0, 0, -eps]) cylinder(d = shaft_hole_d, h = plate_t + 2*eps);
    // 4 x M3 to the motor (heads arrive from above, clear of the 30 mm tower)
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*nema_pitch/2, sy*nema_pitch/2, -eps])
        cylinder(d = nema_hole_d, h = plate_t + 2*eps);
    // tower bore: hub bay, bearing shoulder, bearing seat
    translate([0, 0, plate_t - eps]) cylinder(d = tower_id, h = hub_bay_h + 2*eps);
    translate([0, 0, z_hub_top - eps]) cylinder(d = shoulder_id, h = (z_seat - z_hub_top) + 2*eps);
    translate([0, 0, z_seat - eps]) cylinder(d = tower_id, h = bearing_seat_h + 2*eps);
    // access window to the hub set screw
    translate([9, 0, window_z]) rotate([0, 90, 0]) cylinder(d = window_d, h = 8);
    // 4 x M4 to the 2020 extrusion
    for (a = [0, 90, 180, 270]) rotate([0, 0, a])
      translate([tab_hole_r, 0, -eps]) cylinder(d = tab_hole_d, h = tab_t + 2*eps);
  }
}

echo(str("plate ", plate_w, "x", plate_w, "x", plate_t, ", M3 at ", nema_pitch, ", shaft hole ", shaft_hole_d));
echo(str("tower OD ", tower_od, " ID ", tower_id, " h ", tower_h, " -> z ", plate_t, "..", z_tower_top));
echo(str("hub bay z ", plate_t, "..", z_hub_top, ", shoulder ", shoulder_id, " to z ", z_seat, ", bearing seat ", bearing_seat_h));
echo(str("tabs: 4 x M4 d", tab_hole_d, " at r", tab_hole_r));

az_motor_mount();
