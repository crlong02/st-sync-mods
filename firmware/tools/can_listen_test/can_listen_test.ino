// CAN listen test for the ST Gauge Box (ESP32-CAN-X2, CAN1 / TWAI)
// Answers one question for the v2 board: does the OBD-side CAN bus carry
// traffic on its own, without the box asking the PCM for anything?
//
// SAFE: listen-only mode. The board never transmits or acknowledges a frame.
// Output: USB serial at 115200, one line every 5 s.
//
// SPDX-License-Identifier: GPL-3.0-or-later

#include <Arduino.h>
#include "driver/twai.h"

// Copy these two values from the gauge box firmware's CAN1 settings.
// The build stops here until they are filled in.
#define CAN_TX_PIN  -1
#define CAN_RX_PIN  -1
#if CAN_TX_PIN < 0 || CAN_RX_PIN < 0
#error "Set CAN_TX_PIN and CAN_RX_PIN from the gauge box firmware"
#endif

static const uint32_t REPORT_MS = 5000;
static const int MAX_IDS = 64;

struct IdCount { uint32_t id; uint32_t n; };
static IdCount ids[MAX_IDS];
static int idUsed = 0;
static uint32_t frames = 0, totalFrames = 0, droppedIds = 0;
static uint32_t lastReport = 0;

static void countId(uint32_t id) {
  for (int i = 0; i < idUsed; i++) if (ids[i].id == id) { ids[i].n++; return; }
  if (idUsed < MAX_IDS) { ids[idUsed].id = id; ids[idUsed].n = 1; idUsed++; }
  else droppedIds++;
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  twai_general_config_t g = TWAI_GENERAL_CONFIG_DEFAULT((gpio_num_t)CAN_TX_PIN, (gpio_num_t)CAN_RX_PIN, TWAI_MODE_LISTEN_ONLY);
  g.rx_queue_len = 64;
  twai_timing_config_t t = TWAI_TIMING_CONFIG_500KBITS();
  twai_filter_config_t f = TWAI_FILTER_CONFIG_ACCEPT_ALL();
  if (twai_driver_install(&g, &t, &f) != ESP_OK || twai_start() != ESP_OK) {
    Serial.println("CAN start FAILED. Check the pins.");
    while (true) delay(1000);
  }
  Serial.println("CAN listen test up: 500 kbps, listen-only, no transmit.");
  Serial.println("Each line: uptime s | frames/s | total | distinct IDs | busiest IDs (count in 5 s)");
  lastReport = millis();
}

void loop() {
  twai_message_t m;
  while (twai_receive(&m, pdMS_TO_TICKS(10)) == ESP_OK) {
    frames++; totalFrames++;
    countId(m.identifier);
  }
  uint32_t now = millis();
  if (now - lastReport < REPORT_MS) return;

  // busiest five IDs this window
  char top[160] = "";
  for (int k = 0; k < 5; k++) {
    int best = -1;
    for (int i = 0; i < idUsed; i++) if (ids[i].n && (best < 0 || ids[i].n > ids[best].n)) best = i;
    if (best < 0) break;
    char item[32];
    snprintf(item, sizeof item, "%s%03lX:%lu", k ? " " : "", (unsigned long)ids[best].id, (unsigned long)ids[best].n);
    strncat(top, item, sizeof top - strlen(top) - 1);
    ids[best].n = 0;  // already listed
  }
  twai_status_info_t s; twai_get_status_info(&s);
  Serial.printf("%6lu s | %6.1f/s | %8lu | %3d IDs%s | %s | rx_err %lu bus_err %lu\n",
                (unsigned long)(now / 1000), frames * 1000.0 / (now - lastReport), (unsigned long)totalFrames,
                idUsed, droppedIds ? "+" : "", frames ? top : "silent",
                (unsigned long)s.rx_error_counter, (unsigned long)s.bus_error_count);
  frames = 0; idUsed = 0; droppedIds = 0;
  lastReport = now;
}
