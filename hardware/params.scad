// Shared dimensions for the smart-telescope mechanical design.
// All values in millimetres, from the supplier drawings:
//   Raspberry Pi 5 PCB 85 x 56, M2.5 holes on a 58 x 49 grid.
//   Hailo-8L AI HAT+ 65 x 56.5, holes on the Pi's 58 x 49 grid, 11 mm standoffs.
//   NEMA 23 (JK57HS76-3004X-04) 57 x 57 body, 76 long, M5 on a 47.14 grid,
//   pilot boss 38.1 dia, shaft 8 dia, 21 long.
//   Planetary gearbox 10:1, 57 mm flange, 8 mm output shaft.
//   Sony ZV-E10 II body 115 x 68 x 55, 1/4-20 tripod socket, ~0.38 kg.
//   Sony E PZ 16-50 mm kit lens, ~0.11 kg, 40.5 mm filter thread.

pi5_pcb = [85, 56, 1.6];
pi5_hole_grid = [58, 49];
pi5_hole_d = 2.7;          // M2.5 clearance

hailo_pcb = [65, 56.5, 1.6];
hailo_standoff_h = 11;     // clears the Pi's USB/Ethernet connectors

// --- NEMA 23 + planetary gearbox -------------------------------------------
nema_body      = 57;
nema_len       = 76;
nema_hole_grid = 47.14;    // NEMA 23 standard, 1.856 in
nema_hole_d    = 5.5;      // M5 clearance
nema_boss_d    = 38.1;
nema_shaft_d   = 8.0;

gearbox_flange = 57;
gearbox_len    = 62;       // single-stage planetary, 10:1
gearbox_ratio  = 10;
gearbox_shaft_d = 8.0;
gearbox_backlash_arcmin = 15;   // declared by the supplier; measured in §2
coupler_d = 20;                 // rigid 8->8 mm coupler outside diameter
coupler_l = 24;

// --- payload ----------------------------------------------------------------
cam_body    = [115, 68, 55];    // ZV-E10 II, grip included
cam_mount_h = 12;               // 1/4-20 socket depth + plate
cam_mass    = 0.49;             // body + kit lens, kg
saddle_w    = 90;               // camera plate width along the alt axis

// --- structure --------------------------------------------------------------
frame_w    = 20;           // 2020 extrusion profile
wall       = 3;
clearance  = 0.4;          // FDM fit allowance
$fn = 64;
