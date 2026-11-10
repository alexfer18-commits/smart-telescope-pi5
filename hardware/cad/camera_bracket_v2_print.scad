// Print orientation for camera_bracket_v2.scad: plate on the bed, stem up.
// Export the STL from this file; there are no overhangs and no supports needed.
use <camera_bracket_v2.scad>
plate_t = 5; // must match camera_bracket_v2.scad
translate([0, 0, plate_t]) rotate([180, 0, 0]) camera_bracket_v2();
