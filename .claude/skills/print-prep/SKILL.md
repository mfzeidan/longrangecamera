---
name: print-prep
description: Export STLs and open them in Bambu Studio for slicing and printing
argument-hint: "[variant: default|ov3660]"
---

Full print preparation pipeline: export STLs then open in Bambu Studio.

1. **Export STLs** — run the appropriate OpenSCAD exports:

Default (OV2640 / current cam_module_h):
```bash
openscad -o enclosure/body_a.stl enclosure/export_body.scad
openscad -o enclosure/lid_a.stl enclosure/export_lid.scad
```

If argument is "ov3660":
```bash
openscad -D 'cam_module_h=12' -o enclosure/body_a_ov3660.stl enclosure/export_body.scad
openscad -D 'cam_module_h=12' -o enclosure/lid_a_ov3660.stl enclosure/export_lid.scad
```

2. **Report** any export warnings or errors.

3. **Open first STL in Bambu Studio**:
```bash
open -a "BambuStudio" enclosure/body_a.stl
```
(or `body_a_ov3660.stl` for ov3660 variant)

4. **Remind user**: Bambu Studio only opens the first file from `open -a`. Use File → Import to add the lid STL manually.

5. **Print checklist reminder**:
   - Layer height: 0.20mm
   - Brim: Outer brim, 5mm width (Others tab → Bed adhesion)
   - Support: Disabled
   - Lid: right-click → "Place on Face" → flat outer face down
   - External spool: Uncheck "Enable AMS" if using non-Bambu filament
   - PLA: 200-220°C nozzle, 55-60°C bed
   - PETG: 230-240°C nozzle, 80°C bed
