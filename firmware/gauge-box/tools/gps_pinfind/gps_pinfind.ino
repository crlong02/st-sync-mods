// gps_pinfind.ino - find which GPIO the GPS TX (yellow) actually lands on.
// Leave the GPS wired and powered. Every pin below is set to INPUT only
// (nothing is driven). Prints, once a second, the edge count on each pin.
// The GPS TX pin shows hundreds to thousands of edges; idle pins show 0.
//
// Skipped on purpose: 0/45/46 (boot strapping), 19/20 (USB), 26-37 (flash/PSRAM), 43/44 (UART0).

#include <Arduino.h>
#include "soc/gpio_reg.h"

const int PINS[] = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 21,
                    38, 39, 40, 41, 42, 47, 48};
const int NP = sizeof(PINS) / sizeof(PINS[0]);

static inline uint64_t readAll() {
  uint64_t lo = REG_READ(GPIO_IN_REG);
  uint64_t hi = REG_READ(GPIO_IN1_REG);
  return lo | (hi << 32);
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  for (int i = 0; i < NP; i++) pinMode(PINS[i], INPUT);
  Serial.println("\n=== gps_pinfind === (edges per second; GPS TX = the busy one)");
}

void loop() {
  uint32_t edges[64] = {0};
  uint64_t mask = 0;
  for (int i = 0; i < NP; i++) mask |= 1ULL << PINS[i];

  uint64_t prev = readAll() & mask;
  uint32_t t0 = millis();
  while (millis() - t0 < 1000) {
    uint64_t now = readAll() & mask;
    uint64_t ch = now ^ prev;
    while (ch) {
      int b = __builtin_ctzll(ch);
      edges[b]++;
      ch &= ch - 1;
    }
    prev = now;
  }

  bool any = false;
  for (int i = 0; i < NP; i++) {
    int p = PINS[i];
    if (edges[p]) { Serial.printf("GPIO%-2d: %6lu edges  ", p, (unsigned long)edges[p]); any = true; }
  }
  if (!any) Serial.print("no activity on any watched pin");
  Serial.print("   | levels:");
  for (int i = 0; i < NP; i++) Serial.printf(" %d=%d", PINS[i], (int)((prev >> PINS[i]) & 1));
  Serial.println();
}
