// Variant B: tighter clearances (1mm vs 2mm)
use <hc33_enclosure.scad>;

// Override clearance
clearance = 1;
internal_l = max(62, 67) + clearance * 2;  // 69
internal_w = max(33.5, 37) + clearance * 2; // 39
ext_l = internal_l + 2.5 * 2;  // 74
ext_w = internal_w + 2.5 * 2;  // 44

// Can't override calculated vars via use<>, so just make a standalone body
wall = 2.5;
lid_h = 3;
corner_r = 3;
screw_d = 3.2;
insert_d = 4.5;
screw_head_d = 6;
boss_d = insert_d + wall * 2;

board_l = 62; board_w = 33.5; board_h = 8;
batt_l = 67; batt_w = 37; batt_h = 10;
cam_lens_d = 10; cam_module_h = 12;
cam_from_usbc = 35;
wire_gap = 2;
sma_d = 6.5;
usbc_cable_w = 14; usbc_cable_h = 10;
mount_tab_w = 15; mount_tab_l = 25; mount_tab_h = 3;
ziptie_w = 5; ziptie_h = 2;
gasket_w = 2; gasket_d = 1.5;

internal_h = batt_h + wire_gap + board_h + cam_module_h + clearance;
ext_h = internal_h + wall + lid_h;

batt_x = wall + (internal_l - batt_l) / 2;
batt_y = wall + (internal_w - batt_w) / 2;
batt_z = wall + 1;
board_x = ext_l/2 - cam_from_usbc;
board_y = wall + (internal_w - board_w) / 2;
board_z = batt_z + batt_h + wire_gap;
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

difference() {
    union() {
        difference() {
            rounded_box(ext_l, ext_w, ext_h - lid_h, corner_r);
            translate([wall,wall,wall]) rounded_box(internal_l, internal_w, internal_h+1, max(corner_r-wall/2,1));
        }
        // Screw bosses — start above battery level so battery fits
        boss_start_z = batt_z + batt_h + wire_gap;
        for (pos=screw_positions()) translate([pos[0],pos[1],boss_start_z]) cylinder(d=boss_d, h=ext_h-lid_h-boss_start_z-0.5);
        for (x_off=[board_x+3, board_x+board_l-6])
            for (y_off=[board_y+3, board_y+board_w-6])
                translate([x_off,y_off,wall]) cube([3,3,batt_h+wire_gap+1]);
        translate([batt_x, batt_y-1, wall]) cube([batt_l, 1, batt_h*0.4]);
        translate([batt_x, batt_y+batt_w, wall]) cube([batt_l, 1, batt_h*0.4]);
        // Mounting tabs
        for (x_off=[ext_l*0.25, ext_l*0.75])
            translate([x_off-mount_tab_w/2, ext_w-0.1, ext_h*0.35])
                difference() {
                    cube([mount_tab_w, mount_tab_l, mount_tab_h]);
                    translate([-0.1, mount_tab_l/2-ziptie_w/2, -0.1]) cube([mount_tab_w+0.2, ziptie_w, ziptie_h+0.1]);
                    translate([mount_tab_w/2, mount_tab_l*0.75, -0.1]) cylinder(d=screw_d, h=mount_tab_h+0.2);
                }
    }
    for (pos=screw_positions()) translate([pos[0],pos[1],wall+internal_h-10]) cylinder(d=insert_d, h=11);
    // USB-C cable hole (sized for cable only)
    usbc_hole_w = 9;
    usbc_hole_h = 6;
    translate([-0.1, board_y+board_w/2-usbc_hole_w/2, board_z+board_h/2-usbc_hole_h/2]) cube([wall+0.2, usbc_hole_w, usbc_hole_h]);
    // SMA antenna bulkhead (right wall, centered width, upper area)
    translate([ext_l-0.1, ext_w/2, ext_h*0.55]) rotate([0,90,0]) cylinder(d=sma_d, h=wall+0.2);
    groove_inset = wall + gasket_w;
    translate([groove_inset, groove_inset, ext_h-lid_h])
        difference() {
            rounded_box(ext_l-groove_inset*2, ext_w-groove_inset*2, gasket_d, max(corner_r-wall,0.5));
            translate([gasket_w,gasket_w,-0.1]) rounded_box(ext_l-groove_inset*2-gasket_w*2, ext_w-groove_inset*2-gasket_w*2, gasket_d+0.2, max(corner_r-wall-1,0.5));
        }
    // Label "BODY-B" (tight variant)
    translate([ext_l/2, ext_w/2, -0.1]) label_text("BODY-B", size=7, depth=0.7);
}

echo(str("Variant B - External: ", ext_l, " x ", ext_w, " x ", ext_h, " mm (tight)"));
