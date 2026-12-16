# Long Range Camera — Project Knowledge

Solar-powered ESP32 camera that transmits JPEG images over 915MHz Wi-Fi HaLow (~1km range) to a Raspberry Pi server, viewable remotely via Tailscale.

## Status: PoC Complete & Working (March 2026)

HC33 (with swapped OV2640 camera) captures JPEGs every 10s, POSTs over 915MHz HaLow to Pi. Enclosure Print 4 (v6) in use — antenna external due to SMA hole position conflict. Web viewer with battery/RSSI telemetry accessible via Tailscale. OV3660 replacement + calipers arriving Tuesday for v8 enclosure redesign.

## Architecture

```
[HC33 camera node] ---(915MHz HaLow)---> [HT-H7608 gateway] ---(Ethernet)---> [Raspberry Pi 3B]
      cam-01                               192.168.100.33                        192.168.100.1
   192.168.100.10                           (bridge mode)                     (DHCP server, eth0)
                                                                              (home WiFi, wlan1)
                                                                           (Tailscale: <tailscale-ip>)
```

The HC33 captures JPEG images every 10 seconds and HTTP POSTs them (with battery/RSSI telemetry headers) to the Pi's receiver service on port 8080. A separate viewer service on port 8081 serves a web UI.

## Build & Deploy Commands

### Firmware (HC33 Camera Node)
```bash
# Compile
arduino-cli compile --fqbn heltec:esp_halow:HT-HC33 firmware/hc33_camera/

# Upload (board must be connected via USB)
arduino-cli upload --fqbn heltec:esp_halow:HT-HC33 -p /dev/cu.usbserial-0001 firmware/hc33_camera/

# Serial monitor (arduino-cli monitor produces no output — use pyserial instead)
# pyserial with RTS reset: s.rts = True; sleep(0.1); s.rts = False to reboot ESP32-S3
arduino-cli monitor -p /dev/cu.usbserial-0001 -c baudrate=115200
```

The ESP_HaLow Arduino framework is installed at `~/Documents/Arduino/hardware/heltec/esp_halow/`. Board variant pin definitions are in `variants/HT-HC33/` within that package.

### 3D Enclosure (OpenSCAD → STL)
```bash
# Render all variants
openscad -o enclosure/body_a.stl enclosure/export_body.scad
openscad -o enclosure/lid_a.stl enclosure/export_lid.scad
openscad -o enclosure/body_b.stl enclosure/export_body_tight.scad
openscad -o enclosure/lid_b.stl enclosure/export_lid_tight.scad
openscad -o enclosure/solar_clip.stl enclosure/export_solar_clip.scad
openscad -o enclosure/solar_bracket.stl enclosure/export_solar_bracket.scad

# OV3660 variant (taller, 36.5mm)
openscad -o enclosure/body_a_ov3660.stl -D 'cam_module_h=12' enclosure/export_body.scad
openscad -o enclosure/lid_a_ov3660.stl -D 'cam_module_h=12' enclosure/export_lid.scad
```

STLs are imported into **Bambu Studio** for slicing and printing on the Bambu Lab P1S.

### Pi Server (remote)
Server code lives on the Pi at `/home/<pi-user>/camera-server/` (not in this repo). Access via SSH:
```bash
ssh <pi-user>@camera-hub.local        # local network
ssh <pi-user>@<tailscale-ip>           # Tailscale (remote)
```

## Project Structure

- **`firmware/hc33_camera/hc33_camera.ino`** — Single-file Arduino sketch. Handles camera init (OV2640/OV3660 auto-detected, SVGA 800x600), HaLow networking (WPA3/SAE), battery ADC (GPIO1, 16-sample averaging, 2.0x voltage divider), and periodic HTTP POST of JPEG frames with telemetry headers (`X-Node-Id`, `X-Battery-Voltage`, `X-Battery-Percent`, `X-RSSI`).

- **`enclosure/hc33_enclosure.scad`** — Main parametric OpenSCAD design. Contains all modules: `body()`, `lid()`, `solar_clip()`, `solar_bracket()`. Two variants controlled by a `clearance` parameter (2mm "roomy" vs 1mm "tight"). Board is offset left so the camera lens centers in the lid.

- **`enclosure/hc33_enclosure_v6.scad`** — Archived v6 design (before SMA hole relocation).

- **`enclosure/export_*.scad`** — Thin wrappers that `use<>` the main file and call individual modules for STL export. Variant B "tight" wrappers inline their own parameters.

## Hardware

### Camera Node — Heltec HT-HC33 V1.0 (ASIN B0FCB2V7XG)
- ESP32-S3 + HT-HC01 HaLow radio module
- **Current camera: OV2640** (swapped from ESP32-CAM — original OV3660 flex cable damaged March 8)
- `esp_camera` auto-detects sensor; no firmware changes needed for OV2640 vs OV3660
- OV2640 produces smaller JPEGs (~14-18KB vs ~85KB OV3660) but same SVGA 800x600 resolution
- Camera connector: 24-pin 0.5mm pitch FFC — both OV2640 and OV3660 are drop-in compatible
- USB serial: CP2102 at `/dev/cu.usbserial-0001` (Mac)
- Node ID: `cam-01`
- Board FQBN: `heltec:esp_halow:HT-HC33`
- Framework: [ESP_HaLow](https://github.com/HelTecAutomation/ESP_HaLow) — Arduino-based, git clone install (not Board Manager)
- API: `HaLow.init("US")`, `HaLow.begin(ssid, pw)`, standard `esp_camera.h`, `HalowHTTPClient.h`

### Gateway — Heltec HT-H7608 V2 (ASIN B0F2HT6ZFX)
- WiFi HaLow Router, 902-928MHz
- SSID: `YOUR_HALOW_SSID`, password: `<halow-password>`
- HaLow config: Country US, 1MHz bandwidth, Channel 3, SAE/WPA3
- Admin: `http://192.168.100.33` (via Pi SSH tunnel: `ssh -L 8888:192.168.100.33:80`)
- Admin login: `root` / `<gateway-admin-password>`
- Configured via setup wizard: Standard WiFi HaLow → AP, US, 1MHz, Ch3, Bridge mode, Ethernet upstream
- Modes: Gateway (AP), Client (STA), Mesh Gate, Mesh Point

### Other Components
| Component | Product | ASIN |
|-----------|---------|------|
| Battery | MakerHawk 3.7V 3000mAh LiPo 103665 (Micro JST 1.25, 2-pack) | B0D7LLB53Z |
| Solar panel | FlexSolar 6W Mini USB Solar Panel (IP67, monocrystalline) | B09JFYPDNC |
| Antenna | DIYmalls 915MHz LoRa Antenna 2dBi U.FL to SMA (4-pack) | B086ZG5WBR |

### Server — Raspberry Pi 3B
- Debian 13 (trixie) aarch64, 1GB RAM, 16GB SD
- Hostname: `camera-hub.local`, user: `<pi-user>`
- eth0 (192.168.100.1/24) → gateway via Ethernet, static IP via NetworkManager
- wlan1 (USB dongle) → home WiFi (`<home-wifi-ssid>`)
- wlan0 (built-in, weak range — not used)
- Tailscale IP: `<tailscale-ip>`
- **dnsmasq**: DHCP server on eth0, range 192.168.100.10-50, config at `/etc/dnsmasq.d/eth0-dhcp.conf`

### Services on Pi (systemd, all auto-start on boot)
- `camera-receiver.service` — HTTP server on port 8080, receives POSTed JPEGs
- `camera-viewer.service` — Web viewer on port 8081, dark theme, auto-refresh, battery/RSSI display
- `dnsmasq.service` — DHCP for eth0/HaLow subnet
- `tailscaled.service` — VPN for remote access

### Pi Server Files (`/home/<pi-user>/camera-server/`)
- **server.py** — HTTP POST handler, saves images to `images/{node_id}/{timestamp}.jpg` and metadata JSON
- **viewer.py** — Web UI on port 8081: latest image large at top, grid of 20 recent, telemetry bar (battery icon with fill, percentage color-coded green/yellow/red, voltage, RSSI signal bars), auto-refreshes every 5s
- **images/cam-01/** — Stored captures (JPEG + JSON metadata pairs)

## Monitoring URLs
- **Local (home WiFi)**: `http://camera-hub.local:8081`
- **Remote (Tailscale)**: `http://<tailscale-ip>:8081`
- **H7608 admin (via tunnel)**: `ssh -L 8888:192.168.100.33:80 <pi-user>@camera-hub.local` → `http://localhost:8888`

## Measured Dimensions (caliper-verified where noted)
- HC33 board: 62 x 33.5 x 8mm (62mm includes rear protrusion)
- Camera module (OV2640/OV3660): 10mm lens width, centered widthwise on board
- OV2640 camera height: ~8mm above board surface
- OV3660 camera height: 12mm above board surface
- Camera position: 27mm from antenna end, 35mm from USB-C end
- Battery: 67 x 37 x 10mm
- USB-C and antenna: both centered widthwise on board

## 3D Printed Enclosure

### Current Design (v7, March 8)
- **Tool**: OpenSCAD (parametric) → STL export → Bambu Studio → Bambu Lab P1S
- **Layout**: Stacked — battery on bottom, HC33 board on top, camera pointing UP through lid
- **Board shifted left** so camera lens lands at lid center
- **External size**: 76 x 46 x 27.5mm (Variant A, 2mm clearance) — 9mm shorter than v6
- **USB-C cable hole**: Left wall (X-), 12x8mm, centered on board widthwise
- **SMA antenna hole**: Antenna-end short wall (X+), centered widthwise, Z=18mm, 7.5mm diameter
- **Camera hole**: Centered in lid, 10.8mm diameter (10mm lens + 0.8mm tolerance)
- **Lid screws**: M2 x 8mm notebook screws (from Bolt Dropper kit) self-tapping into PLA bosses
- **Screw bosses**: 6.2mm diameter, pushed into corners (outer edge flush with inner wall), 1.2mm pilot holes
- **Board retention**: No internal posts/ribs. Lid pressure + camera lens centering.
- **Gasket groove**: In body rim, with compression ridge on lid underside
- **Labels**: "BODY-A v7" debossed on bottom, "LID-A v7" on lid top

### Print History
1. **Print 1 (failed)**: March 7 — all 4 pieces, lids detached mid-print (adhesion). Bosses blocked battery.
2. **Print 2**: March 7 — body_a + lid_a, 5mm outer brim. Screw bosses still blocked board.
3. **Print 3**: March 8 — Fixed: raised bosses, removed camera hole recess + mounting tabs, fixed SMA/lid holes.
4. **Print 4 (v6, in use)**: March 8 — M2 screws, no retainer posts. SMA hole works but blocks board internally (antenna external). Camera + battery + board all fit. System running with this enclosure.
5. **Print 5 (v7)**: March 8 — OV2640 height, USB-C 12x8mm, SMA on antenna-end wall, corner bosses. Issues: SMA hole too small, screw bosses only 1.5mm tall (unusable).

### Design Decisions & Lessons Learned
- **Camera hole recess removed**: Caused bridging failures (4.6mm bridge at Z=1.3mm when printing flat-side down).
- **Camera alignment ring removed**: Same bridging issues.
- **Screw bosses must start above board level**: Original bosses at battery level blocked the board from fitting.
- **Board retainer posts don't work**: Battery (67x37) is larger than board (62x33.5) — wall posts that constrain board edges block battery insertion.
- **SMA hole at 55% height blocks board (v6)**: Bulkhead barrel protrudes ~10mm inward at board height. Fixed in v7: moved to antenna-end short wall.
- **M2 screws instead of M3**: M3x5mm too short for 5.5mm lid+lip. M2x8mm notebook screws are long enough.
- **M2 pilot hole 1.6mm too large (v6)**: Screws pass through without gripping. Reduced to 1.2mm in v7.
- **USB-C hole 9x6mm too small (v6)**: Metal tip fits but plastic cable housing can't. Enlarged to 12x8mm in v7.
- **PLA hole shrinkage**: ~0.3mm on round holes. 7.5mm design gives correct fit for 6.35mm SMA barrel.
- **Mounting tabs**: Horizontal cantilevers from mid-wall print poorly (no support below). Need bottom-attached or separate bracket.
- **PG7 cable glands don't work**: Molded USB connectors can't pass through them. Use silicone sealant around cable instead.
- **Lid must print flat-side down** (outer face on bed, cavity facing up).

### v8 Redesign Plan (next)
Calipers + OV3660 arriving Tuesday. Current v7 works but is cramped. Plan for v8:
1. Swap OV3660 onto HC33, confirm it works (drop-in, same 24-pin DVP connector)
2. Take caliper measurements of all components (SMA barrel, OV3660 body, board details)
3. Clean redesign (~20-30% more internal space), possibly side-by-side layout instead of stacked:
   - Board screwed to standoffs (proper mounting, not relying on lid pressure)
   - Battery cradled/strapped (not just loose)
   - Full-height screw bosses that don't conflict with board/battery
   - Camera visor/hood (~10-15mm overhang)
   - USB-C hole sealed with silicone sealant around cable
   - SMA bulkhead self-seals with its own rubber washer
4. Print in PETG (Polymaker black, ordered)
5. Heat-set M3 inserts instead of self-tapping into plastic

### Bambu Studio Tips
- **Brim**: Others tab → Bed adhesion → Brim type: "Outer brim" + 5mm width
- **Support**: Disable for these parts (no tree supports needed)
- **External spool (bypass AMS)**: Uncheck "Enable AMS" in print dialog
- **PLA temp**: 200-220°C nozzle, 55-60°C bed. Do NOT use 250°C (will burn PLA)
- **Flip lid**: Select → right-click → "Place on Face", then click the flat outer face
- **AMS trouble** with third-party spools — Bambu filament works fine, or use external spool holder
- **First layer calibration**: Run after failed prints (Calibration menu on touchscreen)
- **Clean PEI plate with IPA** before printing for better adhesion

### Shopping List
- **Ordered**: Neiko 01407A calipers
- **Ordered**: Aideepen OV3660 2-pack (68° lens, 75mm cable, 24-pin 0.5mm pitch DVP)
- **Ordered**: Preciva heat-set insert kit (iron + tips + 130x M3 inserts) — ASIN B0D78RG821
- **Ordered**: Polymaker PETG black 1kg (high-speed) — ASIN B0FG3HMCVY
- **Need**: M3x8mm flat head hex socket screws (for PETG build with heat-set inserts)
- **Need**: Short USB-A to USB-C cable (~1ft, solar panel to HC33)
- **On hand**: Bolt Dropper 502pc PC screw kit (M2x8mm notebook screws for PLA test prints)
- **On hand**: PG7 cable glands (Lokman 20-pack) — won't work for USB, keeping for other projects
- **On hand**: Loctite clear silicone sealant 2.7oz

## Lessons Learned (General)
- H7608 setup wizard must be completed for HaLow radio to work (country/channel/htmode required)
- H7608 in bridge mode becomes DHCP client — Pi must run dnsmasq as DHCP server
- dnsmasq config: use `interface=eth0` with `bind-interfaces` (or `except-interface` if eth0 not ready at boot)
- Pi built-in wlan0 has weak range — use USB WiFi dongle on wlan1 for reliable home WiFi
- NetworkManager profile names can change after swapping Pis — check with `nmcli con show`
- Battery ADC on HC33: GPIO1, 12-bit, ADC_11db attenuation, voltage divider ratio ~2.0
- OV3660 flex cable failed (March 8): intermittent then permanent. OV2640 is a drop-in replacement.
- Serial monitor: `arduino-cli monitor` produces no output on HC33. Use pyserial with RTS-based reset.
- pyserial: Installed via `pip3 install --break-system-packages pyserial` (macOS Homebrew Python)

## Key Links
- HC33 docs: https://docs.heltec.org/en/wifi_halow/ht-hc32/index.html
- H7608 docs: https://docs.heltec.org/en/wifi_halow/ht-h7608/
- ESP_HaLow repo: https://github.com/HelTecAutomation/ESP_HaLow

## Future Plans

### Mesh Network (researched, not yet built)
- HC33 cameras stay as STA clients; HT-HD01 V2 USB dongles (~$35) as 802.11s mesh relay nodes
- H7608 reconfigured to Mesh Gate mode; each relay: ~1.5W continuous
- Relay power: 15-20W solar + Waveshare Solar Power Manager (B) + battery

### Firmware Improvements
- Deep sleep between captures (major battery life improvement)
- Adaptive capture interval (slower at night or low battery)
- OTA firmware updates (avoid opening sealed enclosure)
- Retry logic for failed POSTs

### Server Improvements
- Image retention policy (16GB SD will fill up)
- Motion/change detection (skip uploading unchanged scenes)
- Push notifications for low battery or signal loss

### Solar Panel Mounting
- Outdoor solar mounting: needs a clamp/bracket with ~30° tilt toward direct sun.
- Panel is frameless (27x17.5cm, ~2.6mm) — needs flat backing plate with zip-tie slots or VHB tape.
- Current solar_clip/solar_bracket in OpenSCAD are placeholder geometry — need redesign after measuring railing.
