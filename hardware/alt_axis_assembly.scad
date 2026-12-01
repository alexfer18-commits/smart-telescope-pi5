// Altitude axis: fork on the azimuth platter, NEMA 23 + 10:1 gearbox on the
// +X cheek, rigid coupler, 8 mm shaft in two bearings, camera saddle.
//
// The altitude axis is the only one that sees gravity. With the gearbox the
// available torque is 17 N·m at the output, so a 0.9 kg payload on a 100 mm
// arm (0.88 N·m) has ~19x margin and the instrument no longer needs a
// counterweight to hold position. What the gearbox does add is backlash, and
// that is what the paper's learned correction attacks.
//
// explode = 0 assembled, 1 shows the stack apart.
include <params.scad>
use <nema23_gearbox.scad>

explode = 0;
part = "assembly";

fork_h    = 130;
cheek_t   = 14;
cheek_y   = 90;
spread    = 90;
alt_z     = 115;
shaft_d   = 8.2;
bearing_d = 22.2;

function ex(z, k) = z + k * explode * 12;

module foot() {
    difference() {
        translate([0, 0, 5]) cube([70, 110, 10], center = true);
        for (x = [-1, 1])
            translate([x * 25, 0, 5]) cylinder(d = 6.6, h = 14, center = true);
        translate([0, 0, 5]) cube([34, 60, 14], center = true);
    }
}

module cheek(side) {
    difference() {
        translate([side * (spread + cheek_t / 2), 0, fork_h / 2])
            cube([cheek_t, cheek_y, fork_h], center = true);
        translate([side * (spread + cheek_t / 2), 0, alt_z])
            rotate([0, 90, 0]) {
                cylinder(d = bearing_d, h = cheek_t + 18, center = true);
                cylinder(d = shaft_d, h = cheek_t + 20, center = true);
            }
        translate([side * (spread + cheek_t / 2), 0, 42])
            cube([cheek_t + 2, 40, 64], center = true);
        for (y = [-1, 1])
            translate([side * (spread + cheek_t / 2), y * 32, 12])
                cylinder(d = 6.6, h = cheek_t + 4, center = true);
        // 4 x M5 on the 47.14 grid to bolt the gearbox output flange
        if (side > 0)
            for (x = [-1, 1], y = [-1, 1])
                translate([side * (spread + cheek_t / 2),
                           y * nema_hole_grid / 2,
                           alt_z + x * nema_hole_grid / 2])
                    rotate([0, 90, 0]) cylinder(d = nema_hole_d, h = cheek_t + 4, center = true);
    }
    translate([side * (spread - 12), 0, 10])
        linear_extrude(height = cheek_t, center = true)
            polygon([[0, 0], [0, 62], [-26, 0]]);
}

module alt_shaft() {
    rotate([0, 90, 0]) cylinder(d = 8, h = 2 * spread + 50, center = true);
}

module shaft_hub() {
    difference() {
        cube([80, saddle_w, 38], center = true);
        rotate([0, 90, 0]) cylinder(d = 8.6, h = 90, center = true);
        for (y = [-1, 1])
            translate([0, y * 34, 0]) cylinder(d = 6.6, h = 44, center = true);
        cube([90, 2, 7], center = true);
        translate([0, 0, -14]) rotate([0, 90, 0]) cylinder(d = 6.4, h = 90, center = true);
    }
}

module camera_saddle() {
    // Flat plate under the camera body. The 1/4-20 stud comes up through the
    // centre; two M6 bolts fix it to the shaft hub. The camera's own tripod
    // socket sets the height, so no lens-specific cut-outs are needed.
    difference() {
        cube([saddle_w, saddle_w, 14], center = true);
        translate([0, 0, 0]) cylinder(d = 8.4, h = 20, center = true);   // 1/4-20 stud clearance
        for (y = [-1, 1])
            translate([0, y * 34, 0]) cylinder(d = 6.6, h = 20, center = true);
        // weight relief
        for (x = [-1, 1])
            translate([x * 28, 0, 0]) cylinder(d = 16, h = 20, center = true);
    }
}

module altitude_axis() {
    translate([-spread, 0, 0]) foot();
    translate([spread, 0, 0]) foot();
    cheek(-1);
    cheek(1);

    translate([0, 0, alt_z]) alt_shaft();
    translate([0, 0, alt_z]) shaft_hub();

    // motor + gearbox outside the right cheek, output shaft along -X
    translate([spread + cheek_t + gearbox_len + nema_len / 2 + 4 + ex(0, 1), 0, alt_z])
        rotate([0, 90, 0]) nema23_gearbox_ref();
    translate([spread + cheek_t + 14, 0, alt_z])
        rotate([0, 90, 0]) coupler();

    translate([0, 0, alt_z + 26]) camera_saddle();
    // reference camera body, for scale
    %translate([0, 0, alt_z + 26 + cam_mount_h + cam_body[2] / 2])
        cube([cam_body[0], cam_body[1], cam_body[2]], center = true);
}

// Standalone export: the cheek is modelled in place, so undo the X offset and
// keep the base at z = 0. The right cheek carries the gearbox bolt pattern.
module cheek_part(side) {
    translate([-side * (spread + cheek_t / 2), 0, 0]) cheek(side);
}

if (part == "assembly") altitude_axis();
if (part == "shaft_hub") shaft_hub();
if (part == "saddle") camera_saddle();
if (part == "foot") foot();
if (part == "cheek_right") cheek_part(1);
if (part == "cheek_left") cheek_part(-1);
