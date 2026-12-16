---
name: render-check
description: Quick render of the enclosure to verify dimensions and geometry after editing the SCAD file
---

Do a test render of the enclosure to check dimensions without producing a final STL.

1. Export to a temp file to capture echo output:
```bash
openscad -o /tmp/render_check.stl enclosure/hc33_enclosure.scad 2>&1
```

2. Parse and display the echo output, which includes:
   - External dimensions (L x W x H)
   - Board X position (and minimum safe value)
   - Camera X/Y position (and enclosure center for comparison)

3. Report any warnings (manifold warnings from label text are expected).

4. Clean up:
```bash
rm -f /tmp/render_check.stl
```

5. Summarize: Are the dimensions reasonable? Is the camera centered? Is the board position valid (board_x >= wall + 0.5)?
