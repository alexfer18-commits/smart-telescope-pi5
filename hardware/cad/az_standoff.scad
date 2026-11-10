// 4 standoffs for az_motor_mount_v2: Ø10 x 45, M4 through. Print flat.
$fn = 48;
so_d = 10;
so_h = 45;
so_hole = 4.5;
for (i = [0:3]) translate([i*14, 0, 0])
  difference() {
    cylinder(d = so_d, h = so_h);
    translate([0, 0, -1]) cylinder(d = so_hole, h = so_h + 2);
  }
echo(str("4 x Ø", so_d, " x ", so_h, ", M4 through"));
