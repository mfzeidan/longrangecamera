# Long Range Camera (ESP32-S3 + 915MHz Wi-Fi HaLow)

Solar-powered **ESP32-S3** remote camera node transmitting JPEG images and battery/RSSI telemetry over **915MHz Wi-Fi HaLow** (~1 km range) to a Raspberry Pi receiver, housed in a custom parametric **OpenSCAD** 3D-printed enclosure.

## Architecture
```
[Heltec HT-HC33 Camera Node] --(915MHz Wi-Fi HaLow)--> [HT-H7608 Gateway] --(Ethernet)--> [Raspberry Pi Receiver]
```

- **Camera node (`firmware/hc33_camera/hc33_camera.ino`):** Single-file Arduino sketch supporting OV2640/OV3660 sensors, WPA3/SAE HaLow networking, ADC battery voltage monitoring, and periodic HTTP POST uploads with telemetry headers (`X-Node-Id`, `X-Battery-Voltage`, `X-Battery-Percent`, `X-RSSI`).
- **Parametric enclosure (`enclosure/`):** OpenSCAD designs (`hc33_enclosure.scad`) and STL export wrappers for stacked LiPo battery + HC33 board, SMA antenna bulkhead, USB-C solar input, and gasket seal.

## Setup
Update `YOUR_HALOW_SSID`, `YOUR_HALOW_PASSWORD`, and `serverUrl` in `firmware/hc33_camera/hc33_camera.ino`, then compile and flash with `arduino-cli` using FQBN `heltec:esp_halow:HT-HC33`.
