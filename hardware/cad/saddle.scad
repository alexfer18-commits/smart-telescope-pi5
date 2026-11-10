// Tube saddle for the altitude axis: two PETG halves clamping a Ø60 tube, bolted
// together with 2 x M6 across a diametral seam. The -X half also carries a base
// plate that slides over the Ø8 hub stem AND houses the outboard 608, so the
// tube's bending moment reaches a steel bearing instead of a PETG shaft.
//
// Print orientation = as modelled: tube axis vertical (+Z), both halves flat on
// the bed, no supports. Only the Ø16 neck bridges.
// Assembly mapping (print -> assembly): x = z - 13, y = x + 89, z = y + 60
//   i.e. print +X runs toward the hub, print +Y is assembly +Z (up),
//   print +Z is the tube axis (assembly X). Ring centre = assembly (y 89, z 60).
$fn = 64;

tube_od   = 60.0;              // tube to clamp
bore_d    = tube_od + 0.4;     // 0.2 mm radial: slides on, no forcing
ring_od   = 76;                // 7.8 mm wall: room for the M6 lugs
ring_w    = 26;                // along the tube axis = print height; 26 keeps the
                               // Ø22 bearing seat inside the base plate
cham      = 0.8;               // bore lead-in, both ends

lug_x     = 12;                // each half's lug length across the seam (24 total)
lug_in    = 35;                // 3 mm inside the ring OD -> fuses to the wall
lug_out   = 48;
lug_z0    = 0;                 // full height: a lug lifted off the bed is a 10 mm
lug_z1    = ring_w;            // horizontal overhang, and it buys nothing
bolt_d    = 6.4;               // M6 clearance
bolt_y    = 41.5;              // 3.5 mm to each lug end; 38.3 > OD (no scallop)

// base plate: slides over the stem until it butts the outboard 608
plate_x0  = -60;               // assembly y 29: 5 mm clear, so the plate can swing
                               // ~19 deg before its inboard face reaches the wall at 24
plate_x1  = -41;               // assembly y 48 = seat's outer face; ring OD at y 51
plate_hw  = 13;                // 26 wide (assembly z 47..73)
stub_hole = 8.2;               // Ø7.95 stem +0.25 radial; also clears the Ø8.10 land
brg_d     = 22.1;              // 608 OD 22.00 in PETG: 0.1 so it enters by hand
brg_lip_d = 19;                // retaining lip, same trick as alt_motor_mount
brg_lip   = 1;
seat_x0   = -48;               // assembly y 41 = bearing 2 inboard face
seat_x1   = -41;               // bearing 2 outer face, flush with the plate
jack_d    = 4.6;               // M4 access passage
jack1_x   = -57;               // hub set screw along +X, assembly y 32
jack2_x   = -52;               // hub set screw along +Z, assembly y 37
neck_d    = 16;
neck_x0   = -41;               // from the plate
neck_x1   = -36;               // 2 mm into the Ø76 wall (OD at x = -38)

gap       = 10;                // print gap between the halves
eps       = 0.01;

assert(bore_d > tube_od, "tube must not be a press fit");
assert(ring_od/2 - bore_d/2 >= 6, "ring wall too thin for the M6 load");
assert(lug_in < ring_od/2, "lug must reach into the wall or it floats");
assert(lug_in < sqrt(pow(ring_od/2, 2) - pow(lug_x, 2)), "lug inner corner leaves the wall");
assert(bolt_y - bolt_d/2 > lug_in + 1, "bolt too close to the lug's inner end");
assert(lug_out - bolt_y - bolt_d/2 > 2, "bolt breaks the lug's outer end");
assert(lug_z0 >= 0 && lug_z1 <= ring_w, "lug must stay inside the ring's height");
assert(neck_x1 > -ring_od/2 && neck_x1 < -ring_od/2 + 4, "neck must sit in the wall, 2..4 mm");
assert(plate_x1 - plate_x0 >= 18, "base plate too short to span both bearings");
assert(brg_d/2 + 1.5 <= plate_hw, "bearing seat breaks out of the plate's sides");
assert(brg_d/2 + 1.5 <= ring_w/2, "bearing seat breaks out of the plate's print height");
assert(seat_x1 - seat_x0 == 7, "seat must be exactly one bearing wide");
assert(seat_x0 > plate_x0 + 9, "no room for the Ø8.2 stub bore inboard of the seat");
assert(jack2_x + jack_d/2 < seat_x0 - brg_lip, "M4 jack would break into the bearing lip");
assert(abs(jack2_x - jack1_x) > jack_d, "the two M4 jacks would break into each other");

module ring_solid() {
  difference() {
    cylinder(d = ring_od, h = ring_w);
    translate([0, 0, -eps]) cylinder(d = bore_d, h = ring_w + 2*eps);
    // lead-in chamfers: the tube starts on a slope and the part has no knife edge
    translate([0, 0, -eps]) cylinder(r1 = bore_d/2 + cham, r2 = bore_d/2, h = cham + eps);
    translate([0, 0, ring_w - cham]) cylinder(r1 = bore_d/2, r2 = bore_d/2 + cham, h = cham + eps);
  }
}

// one half of the C: the annulus clipped to x0..x1 (0 = seam plane)
module c_half(x0, x1) {
  intersection() {
    ring_solid();
    translate([x0, -60, -eps]) cube([x1 - x0, 120, ring_w + 2*eps]);
  }
}

module lugs(x0, x1) {
  for (sy = [-1, 1])
    translate([x0, sy > 0 ? lug_in : -lug_out, lug_z0])
      cube([x1 - x0, lug_out - lug_in, lug_z1 - lug_z0]);
}

module lug_holes(x0, x1) {
  for (sy = [-1, 1])
    translate([x0 - eps, sy*bolt_y, ring_w/2]) rotate([0, 90, 0])
      cylinder(d = bolt_d, h = x1 - x0 + 2*eps);
}

module half_a() {   // -X half: base plate with bearing 2, neck, two lugs
  difference() {
    union() {
      c_half(-ring_od/2 - 2, 0);
      lugs(-lug_x, 0);
      translate([neck_x0, 0, ring_w/2]) rotate([0, 90, 0]) cylinder(d = neck_d, h = neck_x1 - neck_x0);
      translate([plate_x0, -plate_hw, 0]) cube([plate_x1 - plate_x0, 2*plate_hw, ring_w]);
    }
    lug_holes(-lug_x, 0);
    // Ø8.2 stem bore, flat base face on the -X side
    translate([plate_x0 - eps, 0, ring_w/2]) rotate([0, 90, 0])
      cylinder(d = stub_hole, h = seat_x0 - plate_x0 + 2*eps);
    // bearing 2: seat entered from the outboard face, retained by a Ø19 lip
    translate([seat_x0, 0, ring_w/2]) rotate([0, 90, 0]) cylinder(d = brg_d, h = seat_x1 - seat_x0 + eps);
    translate([seat_x0 - brg_lip, 0, ring_w/2]) rotate([0, 90, 0])
      cylinder(d = brg_lip_d, h = brg_lip + 2*eps);
    // M4 access passages for the two hub set screws (one along +X, one along +Z)
    translate([jack1_x, 0, -eps]) cylinder(d = jack_d, h = ring_w + 2*eps);
    translate([jack2_x, -plate_hw - eps, ring_w/2]) rotate([-90, 0, 0])
      cylinder(d = jack_d, h = 2*plate_hw + 2*eps);
  }
}

module half_b() {   // +X half: C + two lugs
  difference() {
    union() {
      c_half(0, ring_od/2 + 2);
      lugs(0, lug_x);
    }
    lug_holes(0, lug_x);
  }
}

module saddle() {   // print layout: both halves on the bed, 10 mm apart
  half_a();
  translate([gap, 0, 0]) half_b();
}

echo(str("tube Ø", tube_od, " in bore Ø", bore_d, " = ", (bore_d - tube_od)/2, " mm radial"));
echo(str("ring Ø", ring_od, " x ", ring_w, " wide, wall ", ring_od/2 - bore_d/2));
echo(str("base plate ", plate_x1 - plate_x0, " x ", 2*plate_hw, " x ", ring_w,
         " (assembly y ", plate_x0 + 89, "..", plate_x1 + 89, "): Ø", stub_hole,
         " stem bore + Ø", brg_d, " x ", seat_x1 - seat_x0, " bearing seat, lip Ø", brg_lip_d));
echo(str("M4 access at x ", jack1_x, " (y ", jack1_x + 89, ") and ", jack2_x, " (y ", jack2_x + 89, "), d", jack_d));
echo(str("2 x M6 d", bolt_d, " at y ±", bolt_y, ", lugs ", lug_out - lug_in, " x ",
         lug_z1 - lug_z0, " x ", lug_x, "; need M6x35 + nut + washer"));

saddle();
