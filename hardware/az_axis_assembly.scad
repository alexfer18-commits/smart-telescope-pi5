// Azimuth axis: base plate, tower housing the NEMA 23 + 10:1 gearbox, rigid
// coupler, thrust-bearing turntable.
//
// The gearbox output turns the platter through a rigid coupler. The vertical
// axis carries no gravitational torque (docs/mechanical_analysis.md §4), so
// all the motor has to beat is inertia and the thrust-ring friction; the
// gearbox is there for resolution and for the backlash the paper models.
//
// explode = 0 assembled, 1 shows the stack apart.
include <params.scad>
use <nema23_gearbox.scad>

explode = 0;
part = "assembly";

base_t   = 8;
base_w   = 240;
tower_h  = 150;     // fits gearbox 62 + motor 76 + 12 clearance
tower_w  = 170;
deck_t   = 8;
post_h   = 26;
ring_t   = 8;
plate_t  = 10;
plate_d  = 190;
hub_d    = 90;
post_r   = 75;

function ex(z, k) = z + k * explode * 14;

module base_plate() {
    difference() {
        translate([0, 0, base_t / 2]) cube([base_w, base_w, base_t], center = true);
        // 4 x M8 to the tripod head
        for (x = [-1, 1], y = [-1, 1])
            translate([x * 95, y * 95, 0]) cylinder(d = 8.6, h = base_t + 4, center = true);
        translate([0, 0, base_t]) cylinder(d = 50, h = 4);
    }
}

module tower() {
    difference() {
        translate([0, 0, base_t + tower_h / 2]) cube([tower_w, tower_w, tower_h], center = true);
        translate([0, 0, base_t + tower_h / 2 + 5])
            cube([tower_w - 20, tower_w - 20, tower_h - 5], center = true);
        // lead exit at the back
        translate([0, tower_w / 2, base_t + 40]) cube([50, 24, 26], center = true);
        // ventilation for the TB6600 heatsink
        for (x = [-40, 0, 40])
            translate([x, -tower_w / 2, base_t + 60]) cube([16, 12, 60], center = true);
    }
}

module deck() {
    difference() {
        translate([0, 0, base_t + tower_h + deck_t / 2])
            cube([tower_w + 20, tower_w + 20, deck_t], center = true);
        // output shaft + coupler pass through
        translate([0, 0, base_t + tower_h + deck_t / 2])
            cylinder(d = coupler_d + 6, h = deck_t + 4, center = true);
        // 4 x M5 that hold the deck to the tower
        for (x = [-1, 1], y = [-1, 1])
            translate([x * 75, y * 75, base_t + tower_h + deck_t / 2])
                cylinder(d = 5.5, h = deck_t + 4, center = true);
    }
}

module platter() {
    z0 = ex(base_t + tower_h + deck_t + post_h + ring_t, 3);
    difference() {
        translate([0, 0, z0 + plate_t / 2]) cylinder(d = plate_d, h = plate_t, center = true);
        // 3 x M6 for the fork feet on a 150 mm bolt circle
        for (a = [0, 120, 240])
            rotate([0, 0, a]) translate([75, 0, z0 + plate_t / 2])
                cylinder(d = 6.6, h = plate_t + 4, center = true);
        // lightening pockets
        for (a = [60, 120, 180, 240, 300, 360])
            rotate([0, 0, a]) translate([55, 0, z0 + plate_t / 2])
                cylinder(d = 18, h = plate_t + 4, center = true);
    }
    translate([0, plate_d / 2 - 8, z0 + plate_t]) cube([4, 10, 2], center = true);
}

module hub() {
    z0 = ex(base_t + tower_h + deck_t + post_h + ring_t - 8, 3);
    difference() {
        translate([0, 0, z0 + 4]) cylinder(d = hub_d, h = 8, center = true);
        for (a = [0, 120, 240])
            rotate([0, 0, a]) translate([34, 0, z0 + 4])
                cylinder(d = 5.5, h = 12, center = true);
    }
    // spigot down into the coupler
    translate([0, 0, z0 - 12]) cylinder(d = gearbox_shaft_d, h = 14);
}

module azimuth_axis() {
    base_plate();
    tower();
    deck();

    // motor + gearbox, output shaft up, inside the tower
    translate([0, 0, base_t + tower_h - gearbox_len])
        rotate([180, 0, 0]) nema23_gearbox_ref();

    // coupler between the output shaft and the hub spigot
    translate([0, 0, ex(base_t + tower_h + deck_t, 2) + 12]) coupler();

    for (a = [90, 210, 330])
        rotate([0, 0, a])
            translate([post_r, 0, ex(base_t + tower_h + deck_t + post_h / 2, 2)])
                difference() {
                    cylinder(d = 18, h = post_h, center = true);
                    translate([0, 0, 0]) cylinder(d = 5.5, h = post_h + 2, center = true);
                }
    translate([0, 0, ex(base_t + tower_h + deck_t + post_h + ring_t / 2, 2)])
        difference() {
            cylinder(d = plate_d, h = ring_t, center = true);
            cylinder(d = hub_d - 4, h = ring_t + 2, center = true);
        }

    hub();
    platter();
}

if (part == "assembly") azimuth_axis();
if (part == "platter") platter();
if (part == "hub") hub();
if (part == "deck") deck();
if (part == "base") base_plate();
