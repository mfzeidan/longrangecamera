---
name: export-stls
description: Export all OpenSCAD enclosure parts to STL files
argument-hint: "[variant: all|body|lid|solar|ov3660]"
---

Export STL files from the OpenSCAD enclosure design. Default exports all Variant A parts.

Run the appropriate exports based on the argument (default: all):

**body** — Body only:
```bash
openscad -o enclosure/body_a.stl enclosure/export_body.scad
```

**lid** — Lid only:
```bash
openscad -o enclosure/lid_a.stl enclosure/export_lid.scad
```

**solar** — Solar clip and bracket:
```bash
openscad -o enclosure/solar_clip.stl enclosure/export_solar_clip.scad
openscad -o enclosure/solar_bracket.stl enclosure/export_solar_bracket.scad
```

**ov3660** — Body and lid with OV3660 camera height (cam_module_h=12):
```bash
openscad -D 'cam_module_h=12' -o enclosure/body_a_ov3660.stl enclosure/export_body.scad
openscad -D 'cam_module_h=12' -o enclosure/lid_a_ov3660.stl enclosure/export_lid.scad
```

**all** (default) — Body + lid + solar:
Run body, lid, and solar exports above.

After each export, report whether it succeeded or had warnings (manifold warnings from label text are expected and harmless).
