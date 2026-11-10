// Print orientation for az_coupling_hub_v2.scad: flange on the bed.
// Flipping it is mandatory -- printed base-down, the Ø35 flange is a 913 mm²
// overhang 45 mm up and needs ~35 cm³ of support.
use <az_coupling_hub_v2.scad>
translate([0, 0, 51]) rotate([180, 0, 0]) hub_v2();
