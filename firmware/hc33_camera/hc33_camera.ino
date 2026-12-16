#include "esp_camera.h"
#include "HaLow.h"
#include "HalowHTTPClient.h"
#include "esp_adc_cal.h"

// HaLow network credentials (H7608 gateway)
const char* ssid     = "YOUR_HALOW_SSID";
const char* password = "YOUR_HALOW_PASSWORD";

// Pi server endpoint
const char* serverUrl = "http://192.168.100.1:8080/upload";

// Node ID for this camera
const char* nodeId = "cam-01";

// Capture interval in milliseconds
const unsigned long CAPTURE_INTERVAL_MS = 10000;

// Battery ADC - GPIO1 with voltage divider (2:1 ratio typical on Heltec boards)
// LiPo range: 4.2V (full) to 3.0V (empty)
#define BATT_ADC_PIN 1
const float VBAT_FULL = 4.2;
const float VBAT_EMPTY = 3.0;
const float VDIV_RATIO = 2.0;  // voltage divider ratio

unsigned long lastCapture = 0;

float readBatteryVoltage() {
  // Average multiple readings for stability
  uint32_t sum = 0;
  for (int i = 0; i < 16; i++) {
    sum += analogRead(BATT_ADC_PIN);
    delay(2);
  }
  float avg = sum / 16.0;

  // ESP32-S3 ADC: 12-bit (0-4095), 0-3.3V range
  float adcVoltage = (avg / 4095.0) * 3.3;
  float battVoltage = adcVoltage * VDIV_RATIO;
  return battVoltage;
}

int batteryPercent(float voltage) {
  if (voltage >= VBAT_FULL) return 100;
  if (voltage <= VBAT_EMPTY) return 0;
  return (int)((voltage - VBAT_EMPTY) / (VBAT_FULL - VBAT_EMPTY) * 100.0);
}

void initCamera() {
  camera_config_t config;
  config.ledc_channel = LEDC_CHANNEL_0;
  config.ledc_timer = LEDC_TIMER_0;
  config.pin_d0 = Y2_GPIO_NUM;
  config.pin_d1 = Y3_GPIO_NUM;
  config.pin_d2 = Y4_GPIO_NUM;
  config.pin_d3 = Y5_GPIO_NUM;
  config.pin_d4 = Y6_GPIO_NUM;
  config.pin_d5 = Y7_GPIO_NUM;
  config.pin_d6 = Y8_GPIO_NUM;
  config.pin_d7 = Y9_GPIO_NUM;
  config.pin_xclk = XCLK_GPIO_NUM;
  config.pin_pclk = PCLK_GPIO_NUM;
  config.pin_vsync = VSYNC_GPIO_NUM;
  config.pin_href = HREF_GPIO_NUM;
  config.pin_sscb_sda = SIOD_GPIO_NUM;
  config.pin_sscb_scl = SIOC_GPIO_NUM;
  config.pin_pwdn = PWDN_GPIO_NUM;
  config.pin_reset = RESET_GPIO_NUM;
  config.xclk_freq_hz = 20000000;
  config.pixel_format = PIXFORMAT_JPEG;
  config.grab_mode = CAMERA_GRAB_WHEN_EMPTY;
  config.frame_size = FRAMESIZE_SVGA;  // 800x600
  config.jpeg_quality = 12;
  config.fb_count = 1;
  config.fb_location = CAMERA_FB_IN_DRAM;

  esp_err_t err = esp_camera_init(&config);
  if (err != ESP_OK) {
    Serial.printf("Camera init failed: 0x%x\n", err);
    return;
  }

  sensor_t *s = esp_camera_sensor_get();
  s->set_vflip(s, 1);
  s->set_brightness(s, 1);
  s->set_saturation(s, 0);

  Serial.println("Camera initialized");
}

void connectHaLow() {
  Serial.println("Connecting to HaLow...");
  HaLow.init("US");
  HaLow.begin(ssid, password);

  Serial.print("MAC: ");
  Serial.println(HaLow.macAddress());

  while (HaLow.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.print("Connected! IP: ");
  Serial.println(HaLow.localIP());
}

bool captureAndSend() {
  // Read battery before capture
  float battV = readBatteryVoltage();
  int battPct = batteryPercent(battV);
  Serial.printf("Battery: %.2fV (%d%%)\n", battV, battPct);

  camera_fb_t *fb = esp_camera_fb_get();
  if (!fb) {
    Serial.println("Camera capture failed");
    return false;
  }

  Serial.printf("Captured %u bytes\n", fb->len);

  HalowHTTPClient http;
  http.begin(serverUrl);
  http.addHeader("Content-Type", "image/jpeg");
  http.addHeader("X-Node-Id", nodeId);
  http.addHeader("X-Battery-Voltage", String(battV, 2));
  http.addHeader("X-Battery-Percent", String(battPct));
  http.addHeader("X-RSSI", String(HaLow.RSSI()));
  http.setTimeout(15000);

  int httpCode = http.sendRequest("POST", fb->buf, fb->len);

  esp_camera_fb_return(fb);

  if (httpCode > 0) {
    Serial.printf("POST response: %d\n", httpCode);
    return httpCode == 200;
  } else {
    Serial.printf("POST failed: %s\n", http.errorToString(httpCode).c_str());
    return false;
  }
}

void setup() {
  Serial.begin(115200);
  delay(1000);

  Serial.println("=== HC33 Camera Node ===");

  analogReadResolution(12);
  analogSetAttenuation(ADC_11db);

  initCamera();
  connectHaLow();

  // Capture immediately on boot
  captureAndSend();
  lastCapture = millis();
}

void loop() {
  // Reconnect if disconnected
  if (HaLow.status() != WL_CONNECTED) {
    Serial.println("HaLow disconnected, reconnecting...");
    connectHaLow();
  }

  // Capture on interval
  if (millis() - lastCapture >= CAPTURE_INTERVAL_MS) {
    captureAndSend();
    lastCapture = millis();
  }

  delay(1000);
}
