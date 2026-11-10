// Camera Module 3 bracket v2: 40x40 plate, lateral stem, no optical bore.
// Datum: bottom-centre of the plate, Z up. Plate spans Z = 0 .. plate_t.
// The stem hangs below Z = 0 at the +Y edge; the camera PCB sits on top.
// Print: rotate 180 deg about X so the plate lies on the bed (no supports).
$fn = 64;

plate_w      = 40;    // base edge (square)
plate_t      = 5;     // base thickness
hole_d       = 2.2;   // M2 clearance hole
hole_pitch_x = 21;    // Camera Module 3 mounting pattern
hole_pitch_y = 12.5;  // Camera Module 3 mounting pattern
stem_d       = 12;    // stem outside diameter
stem_wall    = 2;     // 2 mm wall -> 8 mm through-bore for the mount screw
stem_h       = 30;    // stem length below the plate
stem_inset   = 6;     // centre distance from the +Y edge: tangent to it
eps          = 0.01;  // boolean overlap so faces never coincide

stem_y  = plate_w/2 - stem_inset;      // = 14
bore_d  = stem_d - 2*stem_wall;        // = 8
hole_r  = hole_d/2;
stem_r  = stem_d/2;
nearest_hole_d = sqrt(pow(hole_pitch_x/2, 2) + pow(stem_y - hole_pitch_y/2, 2));

assert(hole_pitch_x/2 + hole_r <= plate_w/2 - 2, "mounting holes too close to the edge in X");
assert(hole_pitch_y/2 + hole_r <= plate_w/2 - 2, "mounting holes too close to the edge in Y");
assert(stem_inset >= stem_r, "stem would overhang the plate edge");
assert(bore_d > 0 && stem_wall > 0, "wall must be positive");
assert(nearest_hole_d > stem_r + hole_r + 1, "stem collides with a mounting hole");

module camera_bracket_v2() {
  difference() {
    union() {
      translate([-plate_w/2, -plate_w/2, 0]) cube([plate_w, plate_w, plate_t]);
      translate([0, stem_y, -stem_h]) cylinder(d = stem_d, h = stem_h + eps);
    }
    // through-bore for the tube mounting screw
    translate([0, stem_y, -stem_h - eps])
      cylinder(d = bore_d, h = stem_h + plate_t + 2*eps);
    // four M2 mounting holes
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*hole_pitch_x/2, sy*hole_pitch_y/2, -eps])
        cylinder(d = hole_d, h = plate_t + 2*eps);
  }
}

echo(str("plate ", plate_w, " x ", plate_w, " x ", plate_t, " mm"));
echo(str("holes ", hole_d, " mm at ", hole_pitch_x, " x ", hole_pitch_y, " mm"));
echo(str("stem OD ", stem_d, " wall ", stem_wall, " bore ", bore_d, " height ", stem_h, " mm"));
echo(str("stem centre y=", stem_y, ", nearest hole centre ", nearest_hole_d, " mm"));

camera_bracket_v2();
