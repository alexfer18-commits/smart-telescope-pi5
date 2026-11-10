// Azimuth coupling hub v2: driven shaft through the 608 bearing + saddle flange.
// Datum: bottom-centre of the Ø20 base, Z up. In the assembly the base bottom
// sits at Z = +1, so the flange underside lands exactly on the tower top (46).
// Sections (local Z): 0..20 Ø20 | 20..25 Ø12 | 25..45 Ø7.95 | 45..51 Ø35
$fn = 64;

base_d    = 20;    // 1..21 in the assembly, inside the Ø22 bore bay
base_h    = 20;
cup_d     = 12;    // 21..26, clears the Ø18 shoulder by 3 mm
cup_h     = 5;
stem_d    = 7.95;  // through the 608 bore: a printed Ø8.00 will not enter Ø8.00
stem_h    = 20;    // 26..46, the full bearing width plus 5 mm
flange_d  = 35;
flange_h  = 6;     // 46..52, sits on the tower top
shaft_d   = 5.2;
bore_h    = 25;    // blind cup swallows the 24 mm shaft, 1 mm of air above it
grub_d    = 3.4;
grub_z    = 11;
relief_d  = 15;    // only the 608 inner ring (r 4..5.5) touches the flange
relief_h  = 0.6;
bolt_d    = 4.5;
bolt_r    = 12.5;
eps       = 0.01;

z_flange  = base_h + cup_h + stem_h;          // 45
z_bottom  = 1;                                // assembly offset, for the checks

assert(stem_d < 8, "a printed Ø8.0 stem will not enter a Ø8.00 bearing bore");
assert(bore_h >= 24.5, "bore must swallow the 24 mm motor shaft");
assert(bore_h <= base_h + cup_h, "blind bore would reach the solid stem");
assert(relief_d/2 > 5.6, "relief would touch the inner ring");
assert(relief_d/2 < 9.5, "relief would not clear the outer ring");
assert(bolt_r + bolt_d/2 < flange_d/2 - 2.5, "flange bolt holes too close to the edge");

module hub_v2() {
  difference() {
    union() {
      cylinder(d = base_d, h = base_h - 4);
      // 45 deg fillet under the base: without it the flipped print has a
      // 201 mm2 ring overhang. Clears the Ø22 bay by 1 mm.
      translate([0, 0, base_h - 4]) cylinder(r1 = base_d/2, r2 = cup_d/2, h = 4);
      translate([0, 0, base_h]) cylinder(d = cup_d, h = cup_h);
      translate([0, 0, base_h + cup_h]) cylinder(r1 = cup_d/2, r2 = stem_d/2, h = 2);
      translate([0, 0, base_h + cup_h + 2]) cylinder(d = stem_d, h = stem_h - 2);
      translate([0, 0, z_flange]) cylinder(d = flange_d, h = flange_h);
    }
    // blind bore for the motor shaft
    translate([0, 0, -eps]) cylinder(d = shaft_d, h = bore_h + eps);
    // M4 grub screw, radial, flush with the Ø20
    translate([0, 0, grub_z]) rotate([0, 90, 0]) cylinder(d = grub_d, h = base_d/2 + eps);
    // annular relief under the flange: outer ring and tower top run free
    translate([0, 0, z_flange - eps]) difference() {
      cylinder(d = flange_d + 2, h = relief_h + 2*eps);
      translate([0, 0, -eps]) cylinder(d = relief_d, h = relief_h + 4*eps);
    }
    // 4 x M4 for the saddle flange
    for (a = [0, 90, 180, 270]) rotate([0, 0, a + 45])
      translate([bolt_r, 0, z_flange - eps])
        cylinder(d = bolt_d, h = flange_h + 2*eps);
  }
}

echo(str("base Ø", base_d, " h", base_h, " bore Ø", shaft_d, " x ", bore_h));
echo(str("cup Ø", cup_d, " 21..26, stem Ø", stem_d, " 26..46, flange Ø", flange_d, " 46..52"));
echo(str("bearing contact ring r ", relief_d/2, "..? inner ring only; relief ", relief_h, " mm"));

hub_v2();
