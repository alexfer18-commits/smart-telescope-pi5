// Compute tray: Raspberry Pi 5 with the Hailo-8L AI HAT+ stacked on top.
//
// The tray bolts to the azimuth platter, so the compute rotates in azimuth but
// never in altitude. That keeps the USB-C cable to the ZV-E10 II short and
// stops the Pi from loading the altitude axis.
//
// The Hailo-8L HAT+ takes the Pi's 40-pin header and its PCIe FFC. It sits on
// 11 mm standoffs, which is exactly the height the Pi's USB/Ethernet jacks
// need, so the HAT clears them. The 5-inch TFT is HDMI + USB only and does not
// touch the header, so both can coexist; see docs/hardware_inventory.md.
//
// part = "tray" | "all"
include <params.scad>

part = "all";

tray_t = 4;
tray_w = pi5_pcb[0] + 20;   // 105
tray_d = pi5_pcb[1] + 24;   // 80
ear_w  = 14;

module pi5_tray() {
    difference() {
        union() {
            translate([0, 0, tray_t / 2])
                cube([tray_w, tray_d, tray_t], center = true);
            // mounting ears, one per side, with an M5 slot to the platter
            for (s = [-1, 1])
                translate([s * (tray_w / 2 + ear_w / 2 - 1), 0, tray_t / 2])
                    cube([ear_w, 40, tray_t], center = true);
            // rails that locate the PCB
            for (s = [-1, 1])
                translate([0, s * (pi5_pcb[1] / 2 + 2), tray_t + 2])
                    cube([pi5_pcb[0], 4, 4], center = true);
        }
        // M2.5 through the board's 58 x 49 grid
        for (x = [-1, 1], y = [-1, 1])
            translate([x * pi5_hole_grid[0] / 2, y * pi5_hole_grid[1] / 2, 0])
                cylinder(d = pi5_hole_d, h = tray_t + 4, center = true);
        // M5 slots in the ears
        for (s = [-1, 1])
            translate([s * (tray_w / 2 + ear_w / 2 - 1), 0, 0])
                hull() {
                    translate([0, -10, 0]) cylinder(d = 5.5, h = tray_t + 4, center = true);
                    translate([0, 10, 0]) cylinder(d = 5.5, h = tray_t + 4, center = true);
                }
        // ventilation, clear of the mounting holes
        for (x = [-25, -12, 1, 14, 27], y = [-18, 0, 18])
            translate([x, y, 0]) cube([8, 14, tray_t + 4], center = true);
        // cable pass-through for the USB-C run to the camera
        translate([0, -tray_d / 2 + 6, 0]) cube([24, 10, tray_t + 4], center = true);
    }
    // M2.5 bosses
    for (x = [-1, 1], y = [-1, 1])
        translate([x * pi5_hole_grid[0] / 2, y * pi5_hole_grid[1] / 2, tray_t])
            difference() {
                cylinder(d = 6, h = 6);
                translate([0, 0, -1]) cylinder(d = 2.2, h = 8);
            }
}

module hailo_standoffs() {
    // Four 11 mm standoffs on the Pi grid, M2.5 clearance top and bottom.
    for (x = [-1, 1], y = [-1, 1])
        translate([x * pi5_hole_grid[0] / 2, y * pi5_hole_grid[1] / 2, tray_t + 6 + hailo_standoff_h / 2])
            difference() {
                cylinder(d = 7, h = hailo_standoff_h, center = true);
                translate([0, 0, 0]) cylinder(d = 2.2, h = hailo_standoff_h + 2, center = true);
            }
}

if (part == "tray" || part == "all") pi5_tray();
if (part == "all") hailo_standoffs();
