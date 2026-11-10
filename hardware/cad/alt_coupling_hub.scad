// Altitude coupling hub: clamps the motor shaft, runs through the two 608 bearings
// and carries the tube saddle on the exposed stem between them. Two M4 set screws,
// 90 deg apart, lock the saddle plate and take the tube's reaction torque.
//
// The second bearing does not live in this part's wall: it is pressed into the
// saddle base plate (saddle.scad), which is what turns the tube's 1.7 N.m from a
// cantilever into a couple 24 mm apart. The stub only has to be a pivot.
//
// Datum: bottom-centre of the Ø17 base, Z up (this is also the print orientation:
// base on the bed, no supports). In the assembly local +Z maps to +Y and the
// base bottom sits at y = -17.5, so local 0..66 -> y -17.5..48.5.
$fn = 64;

base_d    = 17;     // 0.5 mm in front of the motor wall, 2 mm inside the Ø19 lip
base_h    = 20;
cone_h    = 4.5;    // 45 deg Ø17 -> Ø7.95, printable, no flange overhang
stem_d    = 7.95;   // a printed Ø8.00 will not enter a Ø8.00 bearing bore
shldr_d   = 11;     // thrust shoulder, sits inside the Ø19 lip with 4 mm clearance
shldr_h   = 1;
land_d    = 8.10;   // press land: 0.1 mm interference in the 608 inner ring
land_h    = 7;      // = bearing width
land_cham = 0.5;
z_shldr   = base_h + cone_h + 9;        // 33.5
z_land    = z_shldr + shldr_h;          // 34.5, bearing 1 at y 17..24
z_land2   = z_land + 24;                // 58.5, bearing 2 at y 41..48 (24 mm c-c)
land2_h   = land_h - land_cham;         // 6.5: the saddle neck starts at y 48, so the
                                        // chamfer must end flush with the plate face
z_tip     = z_land2 + land2_h + land_cham;  // 65.5, y 48
bore_d    = 5.2;
bore_h    = 18;     // blind: 0.5 mm of air over the 24 mm motor shaft
grub_d    = 3.4;    // M4 grub on the Ø5 motor shaft
grub_z    = 10;
set_d     = 3.7;    // M4 set screw for the saddle plate
set_z     = 49.5;   // y 32 (screw enters along +X)
set_z2    = 54.5;   // y 37 (enters along +Z): stops the plate rocking on the stem
set_depth = 6;      // leaves ~1.95 mm of wall opposite

eps       = 0.01;

assert(stem_d < 8, "a printed Ø8.0 stem will not enter a Ø8.00 bearing bore");
assert(land_d > 8, "press land must interfere with the Ø8.00 inner ring");
assert(bore_h >= 17.5, "bore must swallow the shaft protruding from the 6 mm wall");
assert(bore_h <= base_h, "blind bore would reach the cone");
assert(land2_h >= land_h - 1, "bearing 2 land too short for a press fit");
assert(z_land2 - z_land >= 24, "bearings closer than 24 mm c-c cannot react the tube moment");
assert(z_land + land_h + land_cham < set_z - set_d, "set screw would break into bearing 1");
assert(set_z2 - set_z > set_d, "the two set screws would break into each other");
assert(z_land2 - set_z2 > set_d, "set screw would break into bearing 2");
assert(grub_z + grub_d/2 < bore_h, "grub would break into the blind bore floor");
assert((base_d - bore_d)/2 >= 5, "grub wall too thin");

module hub() {
  difference() {
    union() {
      cylinder(d = base_d, h = base_h);
      translate([0, 0, base_h]) cylinder(r1 = base_d/2, r2 = stem_d/2, h = cone_h);
      translate([0, 0, base_h + cone_h]) cylinder(d = stem_d, h = z_shldr - base_h - cone_h);
      translate([0, 0, z_shldr]) cylinder(d = shldr_d, h = shldr_h);
      // bearing 1 land, then the stem the saddle uses as its pivot
      translate([0, 0, z_land]) cylinder(d = land_d, h = land_h);
      translate([0, 0, z_land + land_h]) cylinder(r1 = land_d/2, r2 = stem_d/2, h = land_cham);
      translate([0, 0, z_land + land_h + land_cham])
        cylinder(d = stem_d, h = z_land2 - z_land - land_h - land_cham);
      // bearing 2 land, pressed from the saddle side
      translate([0, 0, z_land2]) cylinder(d = land_d, h = land2_h);
      translate([0, 0, z_land2 + land2_h])
        cylinder(r1 = land_d/2, r2 = stem_d/2, h = z_tip - z_land2 - land2_h);
    }
    translate([0, 0, -eps]) cylinder(d = bore_d, h = bore_h + eps);
    // M4 grub, radial, clamps the Ø5 motor shaft
    translate([0, 0, grub_z]) rotate([0, 90, 0]) cylinder(d = grub_d, h = base_d/2 + eps);
    // M4 set screw, radial, 6 mm deep from the stem surface, for the saddle plate
    translate([stem_d/2, 0, set_z]) rotate([0, -90, 0]) cylinder(d = set_d, h = set_depth);
    // second M4 set screw, 90 deg round from it, so the plate cannot rock
    translate([0, -stem_d/2, set_z2]) rotate([-90, 0, 0]) cylinder(d = set_d, h = set_depth);
  }
}

echo(str("base Ø", base_d, " x ", base_h, " + 45deg cone to Ø", stem_d));
echo(str("bearing 1 land Ø", land_d, " x ", land_h, " at ", z_land, " (y 17..24)"));
echo(str("bearing 2 land Ø", land_d, " x ", land2_h, " at ", z_land2, " (y 41..47.5), ",
         z_land2 - z_land, " mm centre to centre"));
echo(str("stem Ø", stem_d, " y 24..41 between the bearings; tip at ", z_tip, " (y ", z_tip - 17.5, ")"));
echo(str("bore Ø", bore_d, " x ", bore_h, "; M4 grub at ", grub_z, "; 2 x M4 set at ", set_z,
         " and ", set_z2, ", ", set_depth, " deep (assembly y ", set_z - 17.5, " and ", set_z2 - 17.5, ")"));

hub();
