// Counterweight bracket: 30x30 base + vertical M8 rod sleeve with M4 set screw.
// Datum: bottom-centre of the base, Z up. Base spans Z = 0 .. plate_t.
// The rod bore is vertical, so the part prints with no supports.
// Mount: base screws to the rear of the tube/saddle, rod points backwards.
$fn = 64;

plate_w   = 30;    // base edge (square)
plate_t   = 5;     // base thickness
hole_d    = 3.4;   // M3 clearance hole
hole_pitch = 23;   // M3 centre spacing: 1.8 mm of material to the edge and to the sleeve
block_w   = 16;    // square sleeve edge
block_h   = 24;    // sleeve length above the base
rod_d     = 8.4;   // M8 through-bore (sliding fit)
set_d     = 3.4;   // M4 set screw, thread cut by the screw in PETG
set_z     = 12;    // set screw height above the sleeve base
eps       = 0.01;  // boolean overlap so faces never coincide

wall = (block_w - rod_d)/2;   // = 3.8

assert(hole_pitch/2 + hole_d/2 <= plate_w/2 - 1.2, "M3 holes too close to the plate edge");
assert(rod_d < block_w - 2, "sleeve wall would be under 1 mm");
assert(set_z > 0 && set_z < block_h, "set screw outside the sleeve");
assert(set_d/2 < wall, "set screw would break through the sleeve wall");

module counterweight_bracket() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      translate([-block_w/2, -block_w/2, plate_t]) cube([block_w, block_w, block_h]);
    }
    // M8 rod bore, vertical
    translate([0, 0, plate_t - eps]) cylinder(d = rod_d, h = block_h + 2*eps);
    // four M3 mounting holes
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*hole_pitch/2, sy*hole_pitch/2, -eps])
        cylinder(d = hole_d, h = plate_t + 2*eps);
    // M4 set screw, radial from the +X face to the bore
    translate([0, 0, plate_t + set_z]) rotate([0, 90, 0])
      cylinder(d = set_d, h = block_w/2 + eps);
  }
}

echo(str("base ", plate_w, " x ", plate_w, " x ", plate_t, " mm, M3 at ", hole_pitch, " x ", hole_pitch));
echo(str("sleeve ", block_w, " x ", block_w, " x ", block_h, " mm, bore ", rod_d, ", wall ", wall));
echo(str("set screw M4 at z=", plate_t + set_z, " mm, thread length ", wall, " mm"));

counterweight_bracket();
