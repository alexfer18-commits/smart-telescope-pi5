// Camera Module 3 bracket: 40x40 base plate + optical stem
// Datum: bottom-centre of the plate, Z up. Plate spans Z = 0 .. plate_t.
// The stem hangs below Z = 0; the camera PCB sits on the top face.
// Print: rotate 180 deg about X so the plate lies on the bed (no supports).
$fn = 64;

plate_w      = 40;    // base edge (square)
plate_t      = 5;     // base thickness
hole_d       = 2.5;   // mounting hole, already a clearance fit for M2
hole_pitch_x = 30;    // mounting-hole centre spacing, X
hole_pitch_y = 30;    // mounting-hole centre spacing, Y
stem_d       = 10;    // central stem outside diameter
stem_h       = 30;    // stem length below the plate
bore_d       = 8;     // optical bore, through plate and stem
eps          = 0.01;  // boolean overlap so faces never coincide

assert(hole_pitch_x/2 + hole_d/2 <= plate_w/2 - 2, "mounting holes too close to the edge");
assert(hole_pitch_y/2 + hole_d/2 <= plate_w/2 - 2, "mounting holes too close to the edge");
assert(bore_d < stem_d, "bore must be smaller than the stem");
assert(bore_d < plate_w - 2*hole_d, "bore collides with the mounting holes");

module camera_bracket() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      translate([0, 0, -stem_h]) cylinder(d = stem_d, h = stem_h + eps);
    }
    // optical bore through plate and stem
    translate([0, 0, -stem_h - eps])
      cylinder(d = bore_d, h = stem_h + plate_t + 2*eps);
    // four M2 mounting holes
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*hole_pitch_x/2, sy*hole_pitch_y/2, -eps])
        cylinder(d = hole_d, h = plate_t + 2*eps);
  }
}

echo(str("plate ", plate_w, " x ", plate_w, " x ", plate_t, " mm"));
echo(str("stem OD ", stem_d, " x ", stem_h, " mm, bore ", bore_d, " mm"));
echo(str("mounting holes ", hole_d, " mm at ", hole_pitch_x, " x ", hole_pitch_y, " mm"));

camera_bracket();
