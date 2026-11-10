// Azimuth coupling hub: fits inside the 22 mm tower bore with 1 mm radial gap.
// Datum: bottom-centre, Z up. In the assembly it sits at Z = 7 .. 20.5.
// Printed from Z = 0; height is 13.5 mm (not 15) so the hub clears both the
// plate (1.0 mm) and the bearing shoulder (0.5 mm).
// Clamp: headless M4 grub screw (DIN 913) -- a headed screw would protrude
// 4 mm past the OD and foul the 22 mm bore.
$fn = 64;

hub_od     = 20;    // cylinder: a 20x20 square has a 28.3 mm diagonal, it cannot turn in a 22 mm bore
hub_h      = 13.5;  // printed height (assembly 7 .. 20.5)
shaft_d    = 5.1;   // motor shaft clearance
set_d      = 3.4;   // M4 grub screw clearance
set_z      = hub_h/2;
eps        = 0.01;

wall       = (hub_od - shaft_d)/2 - set_d/2;

assert(hub_od/2 < 11, "hub would foul the 22 mm tower bore");
assert(wall >= 5, "too little material around the grub screw");

module az_coupling_hub() {
  difference() {
    cylinder(d = hub_od, h = hub_h);
    translate([0, 0, -eps]) cylinder(d = shaft_d, h = hub_h + 2*eps);
    // M4 grub screw hole, radial, flush with the OD
    translate([0, 0, set_z]) rotate([0, 90, 0]) cylinder(d = set_d, h = hub_od/2 + eps);
  }
}

echo(str("hub OD ", hub_od, " h ", hub_h, ", shaft bore ", shaft_d));
echo(str("grub screw M4 at z ", set_z, ", thread ", (hub_od - shaft_d)/2, " mm, wall ", wall, " mm"));

az_coupling_hub();
