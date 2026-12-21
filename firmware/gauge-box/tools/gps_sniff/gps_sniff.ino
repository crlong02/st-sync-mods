// gps_sniff.ino - raw UART sniffer for the GPS on the ESP32-CAN-X2
// Listens for ANY bytes on GPIO38/39, both pin orders, common bauds.
// No UBX needed: a working u-blox module streams NMEA/UBX on its own every second.
//
// Loopback mode: unplug the GPS, jumper SV1-15 to SV1-16, then type 'l' + Enter.
// Re-run the scan with 's' + Enter.

#include <Arduino.h>

HardwareSerial &U = Serial1;
const uint32_t BAUDS[] = {115200, 9600, 38400, 57600, 230400};

static void listen(int rx, int tx, uint32_t baud) {
  U.end();
  U.setRxBufferSize(2048);
  U.begin(baud, SERIAL_8N1, rx, tx);
  delay(50);
  while (U.available()) U.read();          // drop junk from the switch

  uint32_t t0 = millis(), n = 0, printable = 0;
  uint8_t first[48]; int nf = 0;
  while (millis() - t0 < 2200) {
    while (U.available()) {
      uint8_t c = U.read(); n++;
      if ((c >= 32 && c < 127) || c == '\r' || c == '\n') printable++;
      if (nf < 48) first[nf++] = c;
    }
  }
  Serial.printf("RX=GPIO%d TX=GPIO%d %6lu baud: %5lu bytes", rx, tx, (unsigned long)baud, (unsigned long)n);
  if (n) {
    Serial.printf("  (%lu%% text)\n   hex:", (unsigned long)(printable * 100 / n));
    for (int i = 0; i < nf; i++) Serial.printf(" %02X", first[i]);
    Serial.print("\n   txt: ");
    for (int i = 0; i < nf; i++) Serial.print((first[i] >= 32 && first[i] < 127) ? (char)first[i] : '.');
    Serial.println();
  } else {
    Serial.println();
  }
}

static void scan() {
  Serial.println("\n--- scan (GPS connected, powered) ---");
  // Idle level check: a powered UART TX line sits HIGH.
  pinMode(38, INPUT_PULLDOWN); pinMode(39, INPUT_PULLDOWN); delay(20);
  Serial.printf("Idle level with pulldown: GPIO38=%d GPIO39=%d  (the module TX line should read 1)\n",
                digitalRead(38), digitalRead(39));
  for (uint32_t b : BAUDS) listen(38, 39, b);
  for (uint32_t b : BAUDS) listen(39, 38, b);
  Serial.println("--- done. Lots of mostly-text bytes = NMEA, that order/baud works. ---");
}

static void loopback() {
  Serial.println("\n--- loopback (GPS unplugged, SV1-15 jumpered to SV1-16) ---");
  U.end();
  U.begin(115200, SERIAL_8N1, 38, 39);
  delay(50);
  while (U.available()) U.read();
  const char *msg = "LOOPTEST123";
  U.print(msg);
  uint32_t t0 = millis(); String got;
  while (millis() - t0 < 300) while (U.available()) got += (char)U.read();
  Serial.printf("sent '%s' got '%s' -> %s\n", msg, got.c_str(),
                got == msg ? "PASS (ESP side and those header pins are fine)" : "FAIL (pin map or header problem)");
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println("\n=== gps_sniff ===  s = scan, l = loopback");
  scan();
}

void loop() {
  if (Serial.available()) {
    char c = Serial.read();
    if (c == 's') scan();
    else if (c == 'l') loopback();
  }
}
