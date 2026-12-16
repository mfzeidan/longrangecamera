---
name: flash
description: Compile and upload HC33 camera firmware to the board via USB
argument-hint: "[compile-only]"
---

Compile and flash the HC33 camera node firmware.

**Default (compile + upload):**

1. Compile:
```bash
arduino-cli compile --fqbn heltec:esp_halow:HT-HC33 firmware/hc33_camera/
```

2. If compilation succeeds, upload:
```bash
arduino-cli upload --fqbn heltec:esp_halow:HT-HC33 -p /dev/cu.usbserial-0001 firmware/hc33_camera/
```

3. Report success/failure and binary size.

**If argument is "compile-only":** Skip the upload step.

Notes:
- Board must be connected via USB (CP2102 serial at /dev/cu.usbserial-0001)
- FQBN: `heltec:esp_halow:HT-HC33`
- Framework: ESP_HaLow (installed at ~/Documents/Arduino/hardware/heltec/esp_halow/)
