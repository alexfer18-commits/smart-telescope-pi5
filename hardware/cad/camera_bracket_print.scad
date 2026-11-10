// Print orientation for camera_bracket.scad: plate on the bed, stem up.
// Export STL from this file; there are no overhangs and no supports needed.
use <camera_bracket.scad>
plate_t = 5; // must match camera_bracket.scad
translate([0, 0, plate_t]) rotate([180, 0, 0]) camera_bracket();
