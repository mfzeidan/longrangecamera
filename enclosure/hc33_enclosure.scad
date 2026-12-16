// =============================================================
// HC33 Camera Node Enclosure — v7 (OV2640, SMA relocated)
// Print: ASA or PETG, 4 perimeters, 60%+ infill
// =============================================================

version = "v7";

/* [Measured Component Dimensions] */
// HC33 board
board_l = 62;       // includes rear protrusion
board_w = 33.5;
board_h = 8;        // PCB + underside components (stack minus battery = 18-10)

// Camera module — centered widthwise, 27mm from antenna end
cam_lens_d = 10;    // lens/module width
cam_module_h = 3;   // OV2640 is much shorter than OV3660 (~3mm vs 12mm above board)
cam_from_antenna = 27;  // from antenna (top) end to camera center
cam_from_usbc = 35;     // from USB-C (bottom) end to camera center
// Camera is centered widthwise on board

// Battery - MakerHawk 103665 (measured)
batt_l = 67;
batt_w = 37;
batt_h = 10;

// Total stack with OV2640: batt(10) + gap(1) + board(8) + cam(3) = 22mm

/* [Enclosure Parameters] */
wall = 2.5;
lid_h = 3;
gasket_w = 2;
gasket_d = 1.5;
clearance = 2;      // generous clearance per user request
corner_r = 3;

screw_d = 2.2;      // M2 clearance hole in lid
insert_d = 1.2;     // M2 pilot hole — tighter for better self-tap grip in PLA
screw_head_d = 4;   // M2 screw head countersink

/* [Holes] */
sma_d = 7.5;        // 6.35mm SMA barrel + tolerance for PLA shrinkage
sma_boss_d = 15;    // cylindrical boss outer diameter around SMA hole
sma_boss_depth = 5; // boss protrusion depth beyond case wall
usbc_cable_w = 14;
usbc_cable_h = 10;

/* [Solar Panel Clip] */
clip_w = 15;
clip_grip = 3;
clip_thickness = 3;
panel_thickness = 4;

/* [Mounting] */
mount_tab_w = 15;
mount_tab_l = 25;
mount_tab_h = 3;
ziptie_w = 5;
ziptie_h = 2;

/* [Rendering] */
$fn = 40;

// =============================================================
// Calculated dimensions
// =============================================================

// Wiring gap between battery and board for JST connector
wire_gap = 1;

// Internal sizing: fit the battery (largest footprint) + clearance
internal_l = max(board_l, batt_l) + clearance * 2;  // 71
internal_w = max(board_w, batt_w) + clearance * 2;   // 41

// Height: battery + gap + board + camera (no top clearance — camera flush with lid)
top_clearance = 0;
internal_h = batt_h + wire_gap + board_h + cam_module_h + top_clearance;  // 22

ext_l = internal_l + wall * 2;   // 76
ext_w = internal_w + wall * 2;   // 46
ext_h = internal_h + wall + lid_h;  // 27.5

boss_d = insert_d + wall * 2;

// Battery centered
batt_x = wall + (internal_l - batt_l) / 2;
batt_y = wall + (internal_w - batt_w) / 2;
batt_z = wall + 1;  // 1mm off floor

// Board: shifted so camera lands at lid center
// USB-C end at left wall, antenna at right
// Camera is cam_from_usbc (35mm) from left edge of board
// We want cam_x = ext_l/2
board_x = ext_l/2 - cam_from_usbc;
board_y = wall + (internal_w - board_w) / 2;  // centered widthwise (camera auto-centers)
board_z = batt_z + batt_h + wire_gap;

// Camera position — should be at enclosure center
cam_x = board_x + cam_from_usbc;   // = ext_l/2
cam_y = board_y + board_w / 2;     // centered (camera is centered on board)

echo(str("External: ", ext_l, " x ", ext_w, " x ", ext_h, " mm"));
echo(str("Board X=", board_x, " (needs >= ", wall + 0.5, ")"));
echo(str("Camera: X=", cam_x, " (center=", ext_l/2, ") Y=", cam_y, " (center=", ext_w/2, ")"));

// =============================================================
// Modules
// =============================================================

module rounded_box(l, w, h, r) {
    r2 = max(r, 0.1);
    hull() {
        for (x = [r2, l - r2])
            for (y = [r2, w - r2])
                translate([x, y, 0])
                    cylinder(r = r2, h = h);
    }
}

module label_text(txt, size=6, depth=0.6) {
    linear_extrude(height = depth)
        text(txt, size=size, font="Liberation Sans:style=Bold",
             halign="center", valign="center");
}

module body() {
    difference() {
        union() {
            // Shell
            difference() {
                rounded_box(ext_l, ext_w, ext_h - lid_h, corner_r);
                translate([wall, wall, wall])
                    rounded_box(internal_l, internal_w, internal_h + 1, max(corner_r - wall/2, 1));
            }

            // Screw bosses — start above board level so board fits underneath
            boss_start_z = board_z + board_h;  // above the PCB, only camera (centered) is higher
            for (pos = screw_positions())
                translate([pos[0], pos[1], boss_start_z])
                    cylinder(d = boss_d, h = ext_h - lid_h - boss_start_z - 0.5);

            // Battery retainer lips (front and back)
            translate([batt_x, batt_y - 1, wall])
                cube([batt_l, 1, batt_h * 0.4]);
            translate([batt_x, batt_y + batt_w, wall])
                cube([batt_l, 1, batt_h * 0.4]);

            // Board retainer posts removed — battery (67x37) is larger than board
            // (62x33.5) so any wall posts that constrain the board also block battery
            // insertion from above. Board stays in place via lid pressure (top_clearance=0)
            // and camera lens acting as centering pin through the lid hole.

            // SMA antenna boss — solid cylindrical protrusion on antenna-end wall
            // Barrel passes through wall+boss (7.5mm total), reducing internal protrusion
            translate([ext_l, ext_w/2, 18])
                rotate([0, 90, 0])
                    cylinder(d = sma_boss_d, h = sma_boss_depth);
        }

        // Heat-set insert holes
        for (pos = screw_positions())
            translate([pos[0], pos[1], wall + internal_h - 10])
                cylinder(d = insert_d, h = 11);

        // === USB-C cable hole (left wall) — sized for cable housing ===
        usbc_hole_w = 12;  // wide enough for plastic cable housing
        usbc_hole_h = 8;
        translate([-0.1,
                   board_y + board_w/2 - usbc_hole_w/2,
                   board_z + board_h/2 - usbc_hole_h/2])
            cube([wall + 0.2, usbc_hole_w, usbc_hole_h]);

        // === SMA antenna bulkhead (antenna-end short wall + boss) ===
        // Hole cuts through wall (2.5mm) + boss (5mm) = 7.5mm total
        // Barrel protrudes only ~2.5mm into case → 6mm clearance from board
        translate([ext_l - wall - 0.1, ext_w/2, 18])
            rotate([0, 90, 0])
                cylinder(d = sma_d, h = wall + sma_boss_depth + 0.2);

        // === Gasket groove ===
        groove_inset = wall + gasket_w;
        translate([groove_inset, groove_inset, ext_h - lid_h])
            difference() {
                rounded_box(ext_l - groove_inset * 2,
                           ext_w - groove_inset * 2,
                           gasket_d, max(corner_r - wall, 0.5));
                translate([gasket_w, gasket_w, -0.1])
                    rounded_box(ext_l - groove_inset * 2 - gasket_w * 2,
                               ext_w - groove_inset * 2 - gasket_w * 2,
                               gasket_d + 0.2, max(corner_r - wall - 1, 0.5));
            }

        // === Label debossed on bottom ===
        translate([ext_l/2, ext_w/2, -0.1])
            label_text(str("BODY-A ", version), size=5, depth=0.7);
    }

    // mounting_tabs();  // removed — cantilevers don't print well, revisit later
}

module lid() {
    difference() {
        union() {
            rounded_box(ext_l, ext_w, lid_h, corner_r);
            // Inner lip
            translate([wall + 0.3, wall + 0.3, -2.5])
                rounded_box(internal_l - 0.6, internal_w - 0.6, 2.5, max(corner_r - wall/2, 1));
        }

        // Screw holes + countersink — must cut through inner lip too
        for (pos = screw_positions()) {
            translate([pos[0], pos[1], -2.6])
                cylinder(d = screw_d, h = lid_h + 2.7);
            translate([pos[0], pos[1], lid_h - 1.5])
                cylinder(d = screw_head_d, h = 1.6);
        }

        // === Camera lens hole — CENTERED — through lid + lip ===
        // 10mm lens + 0.8mm tolerance = 10.8mm hole
        translate([cam_x, cam_y, -2.6])
            cylinder(d = cam_lens_d + 0.8, h = lid_h + 2.7);

        // Glass cover recess removed — caused bridging failures around camera hole

        // === Label on top surface ===
        translate([ext_l * 0.25, ext_w/2, lid_h - 0.5])
            label_text(str("LID-A ", version), size=5, depth=0.6);
    }

    // Camera alignment ring removed — caused bridging issues during printing

    // Gasket compression ridge
    gr_inset = wall + gasket_w * 1.5;
    translate([gr_inset, gr_inset, -2.5])
        difference() {
            rounded_box(ext_l - gr_inset * 2,
                       ext_w - gr_inset * 2,
                       0.8, max(corner_r - wall - 0.5, 0.5));
            translate([0.8, 0.8, -0.1])
                rounded_box(ext_l - gr_inset * 2 - 1.6,
                           ext_w - gr_inset * 2 - 1.6,
                           1.0, max(corner_r - wall - 1, 0.5));
        }
}

module mounting_tabs() {
    for (x_off = [ext_l * 0.25, ext_l * 0.75]) {
        translate([x_off - mount_tab_w/2, ext_w - 0.1, ext_h * 0.35])
            difference() {
                cube([mount_tab_w, mount_tab_l, mount_tab_h]);
                translate([-0.1, mount_tab_l/2 - ziptie_w/2, -0.1])
                    cube([mount_tab_w + 0.2, ziptie_w, ziptie_h + 0.1]);
                translate([mount_tab_w/2, mount_tab_l * 0.75, -0.1])
                    cylinder(d = screw_d, h = mount_tab_h + 0.2);
            }
    }
}

module solar_clip() {
    difference() {
        union() {
            cube([clip_w, clip_w, clip_thickness]);
            translate([0, 0, clip_thickness])
                cube([clip_w, clip_thickness, panel_thickness + clip_grip + 2]);
            translate([0, 0, clip_thickness + panel_thickness + 2])
                cube([clip_w, clip_thickness + clip_grip, clip_thickness]);
        }
        translate([clip_w/2, clip_w/2, -0.1])
            cylinder(d = screw_d, h = clip_thickness + 0.2);
    }
}

module solar_bracket() {
    bracket_h = 50;
    bracket_base = 30;
    difference() {
        union() {
            cube([clip_thickness, mount_tab_w, bracket_h]);
            cube([bracket_base, mount_tab_w, clip_thickness]);
            translate([0, 0, clip_thickness])
                linear_extrude(height = mount_tab_w)
                    polygon([[0, 0], [15, 0], [0, bracket_h - clip_thickness]]);
        }
        translate([bracket_base/2, mount_tab_w/2, -0.1])
            cylinder(d = screw_d, h = clip_thickness + 0.2);
        translate([-0.1, mount_tab_w/2, bracket_h - 10])
            rotate([0, 90, 0])
                cylinder(d = screw_d, h = clip_thickness + 0.2);
    }
}

// Bosses pushed into corners — outer edge flush with inner wall face
function screw_positions() = [
    [wall + boss_d/2, wall + boss_d/2],
    [ext_l - wall - boss_d/2, wall + boss_d/2],
    [wall + boss_d/2, ext_w - wall - boss_d/2],
    [ext_l - wall - boss_d/2, ext_w - wall - boss_d/2]
];

// =============================================================
// Preview
// =============================================================

module exploded_view() {
    color("DimGray") body();
    color("SlateGray", 0.7) translate([0, 0, ext_h - lid_h + 25]) lid();
    color("Orange") translate([ext_l + 15, 0, 0]) solar_clip();
    color("Orange") translate([ext_l + 15, clip_w + 5, 0]) solar_bracket();

    color("green", 0.3)
        translate([batt_x, batt_y, batt_z])
            cube([batt_l, batt_w, batt_h]);

    color("blue", 0.3)
        translate([board_x, board_y, board_z])
            cube([board_l, board_w, board_h]);

    color("red", 0.6)
        translate([cam_x - cam_lens_d/2, cam_y - cam_lens_d/2, board_z + board_h])
            cube([cam_lens_d, cam_lens_d, cam_module_h]);
}

exploded_view();

// === For STL export: ===
// body();
// lid();
// solar_clip();
// solar_bracket();
