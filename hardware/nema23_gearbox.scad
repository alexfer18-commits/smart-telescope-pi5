// NEMA 23 + 10:1 planetary gearbox bracket and output coupler.
//
// The bracket bolts the gearbox output flange to the frame and takes the
// reaction torque; the motor hangs off the gearbox and never touches the
// structure. That is deliberate: a 1.9 N·m motor on a printed foot would peel
// the plate off. The foot is 50 mm deep and carries two M6 slots so the
// bracket can slide along the 2020 extrusion to tension the drive.
//
// part = "bracket" | "coupler" | "motor" | "all"
include <params.scad>

part = "all";

plate_t   = 8;             // gearbox face plate
foot_l    = 50;            // foot reach along the frame
gusset_w  = 5;             // rib thickness
set_screw = 3.4;           // M4 tap for the coupler set screw

module nema23_gearbox_ref() {
    // Reference body for the assembly views: motor + gearbox, output shaft
    // pointing +Z. Gearbox flange sits on z = 0.
    color([0.15, 0.15, 0.17]) {
        translate([0, 0, -gearbox_len / 2])
            cube([gearbox_flange, gearbox_flange, gearbox_len], center = true);
        translate([0, 0, -gearbox_len - nema_len / 2])
            cube([nema_body, nema_body, nema_len], center = true);
    }
    color([0.6, 0.6, 0.62])
        translate([0, 0, 10])
            cylinder(d = gearbox_shaft_d, h = 20);
}

module gearbox_bracket() {
    // Face plate + foot + two ribs. The 47.14 grid serves the gearbox flange;
    // the motor bolts to the gearbox, not to this part.
    difference() {
        union() {
            translate([0, 0, plate_t / 2])
                cube([nema_body + 14, nema_body + 14, plate_t], center = true);
            translate([0, -(nema_body + 14) / 2 + plate_t / 2, -foot_l / 2])
                cube([nema_body + 14, plate_t, foot_l], center = true);
            for (x = [-1, 1])
                translate([x * (nema_body / 2 - 3), -(nema_body + 14) / 2 - 1, 0])
                    rotate([90, 0, 0])
                        linear_extrude(height = gusset_w, center = true)
                            polygon([[0, 0], [26, 0], [0, 26]]);
        }
        // pilot boss relief for the gearbox output flange
        translate([0, 0, plate_t / 2])
            cylinder(d = nema_boss_d + clearance, h = plate_t + 2, center = true);
        // output shaft pass-through, 8 mm + running clearance
        translate([0, 0, plate_t / 2])
            cylinder(d = gearbox_shaft_d + 2, h = plate_t + 2, center = true);
        // 4 x M5 on the 47.14 grid
        for (x = [-1, 1], y = [-1, 1])
            translate([x * nema_hole_grid / 2, y * nema_hole_grid / 2, plate_t / 2])
                cylinder(d = nema_hole_d, h = plate_t + 2, center = true);
        // two M6 slots in the foot, along Y, for frame adjustment
        for (x = [-1, 1])
            translate([x * 18, -(nema_body + 14) / 2 + plate_t / 2, -foot_l / 2])
                hull() {
                    translate([0, 0, -12]) cylinder(d = 6.6, h = 24, center = true);
                    translate([0, 0, 12]) cylinder(d = 6.6, h = 24, center = true);
                }
    }
}

module coupler(l = coupler_l, d = coupler_d) {
    // Rigid 8 mm to 8 mm coupler, two M4 set screws per end at 90 degrees.
    // File a flat on both shafts where the screws land: a cone point on a round
    // shaft slips at about half the rated torque.
    difference() {
        cylinder(d = d, h = l, center = true);
        cylinder(d = gearbox_shaft_d + clearance, h = l + 2, center = true);
        for (z = [-1, 1], a = [0, 90])
            rotate([0, 0, a])
                translate([d / 2 - 1, 0, z * (l / 2 - 5)])
                    rotate([90, 0, 0]) {
                        cylinder(d = set_screw, h = 14, center = true);
                        translate([0, 0, 5])
                            cylinder(d = 5.4, h = 5, center = true);  // M4 insert
                    }
        for (z = [-1, 1])
            translate([0, 0, z * (l / 2 + 0.4)])
                cylinder(d1 = gearbox_shaft_d + clearance,
                         d2 = gearbox_shaft_d + 3, h = 1.2, center = true);
    }
}

if (part == "bracket" || part == "all") gearbox_bracket();
if (part == "coupler" || part == "all")
    translate([95, 0, 0]) rotate([0, 90, 0]) coupler();
if (part == "motor" || part == "all") translate([-110, 0, 0]) nema23_gearbox_ref();
