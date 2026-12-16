// Variant B lid: tighter clearances (1mm vs 2mm)
wall = 2.5; lid_h = 3; corner_r = 3;
screw_d = 3.2; insert_d = 4.5; screw_head_d = 6;
boss_d = insert_d + wall * 2;
clearance = 1;
board_l = 62; board_w = 33.5; board_h = 8;
batt_l = 67; batt_w = 37; batt_h = 10;
cam_lens_d = 10; cam_module_h = 12;
cam_from_usbc = 35; wire_gap = 2;
gasket_w = 2;

internal_l = max(board_l, batt_l) + clearance * 2;  // 69
internal_w = max(board_w, batt_w) + clearance * 2;   // 39
internal_h = batt_h + wire_gap + board_h + cam_module_h + clearance;
ext_l = internal_l + wall * 2;  // 74
ext_w = internal_w + wall * 2;  // 44
ext_h = internal_h + wall + lid_h;

board_y = wall + (internal_w - board_w) / 2;
cam_x = ext_l / 2;
cam_y = ext_w / 2;

$fn = 40;

module rounded_box(l, w, h, r) {
    r2 = max(r, 0.1);
    hull() { for (x=[r2,l-r2]) for (y=[r2,w-r2]) translate([x,y,0]) cylinder(r=r2,h=h); }
}
module label_text(txt, size=6, depth=0.6) {
    linear_extrude(height=depth) text(txt, size=size, font="Liberation Sans:style=Bold", halign="center", valign="center");
}

function screw_positions() = [
    [wall/2+boss_d/2, wall/2+boss_d/2],
    [ext_l-wall/2-boss_d/2, wall/2+boss_d/2],
    [wall/2+boss_d/2, ext_w-wall/2-boss_d/2],
    [ext_l-wall/2-boss_d/2, ext_w-wall/2-boss_d/2]
];

gr_inset = wall + gasket_w * 1.5;

difference() {
    union() {
        rounded_box(ext_l, ext_w, lid_h, corner_r);
        translate([wall+0.3, wall+0.3, -2.5])
            rounded_box(internal_l-0.6, internal_w-0.6, 2.5, max(corner_r-wall/2,1));
    }
    for (pos=screw_positions()) {
        translate([pos[0],pos[1],-0.1]) cylinder(d=screw_d, h=lid_h+0.2);
        translate([pos[0],pos[1],lid_h-1.5]) cylinder(d=screw_head_d, h=1.6);
    }
    // Camera hole centered
    translate([cam_x, cam_y, -2.6]) cylinder(d=cam_lens_d+2, h=lid_h+2.7);
    translate([cam_x, cam_y, lid_h-1.2]) cylinder(d=cam_lens_d+10, h=1.3);
    // Label
    translate([ext_l*0.25, ext_w/2, lid_h-0.5]) label_text("LID-B", size=7, depth=0.6);
}
// Alignment ring
translate([cam_x, cam_y, -2.5-4])
    difference() {
        cylinder(d=cam_lens_d+5, h=4);
        translate([0,0,-0.1]) cylinder(d=cam_lens_d+2, h=4.2);
        translate([-1.5, cam_lens_d/2+1, -0.1]) cube([3,3,4.2]);
    }
// Gasket ridge
translate([gr_inset, gr_inset, -2.5])
    difference() {
        rounded_box(ext_l-gr_inset*2, ext_w-gr_inset*2, 0.8, max(corner_r-wall-0.5,0.5));
        translate([0.8,0.8,-0.1]) rounded_box(ext_l-gr_inset*2-1.6, ext_w-gr_inset*2-1.6, 1.0, max(corner_r-wall-1,0.5));
    }

echo(str("Variant B Lid - External: ", ext_l, " x ", ext_w));
