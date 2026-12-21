// gps_bench.ino - standalone GPS bring-up for the ESP32-CAN-X2 (Rev D)
// Module: HGLRC M100-5883 (u-blox M10), UBX over UART.
//
// Wiring (test setup):
//   GPS TX  (yellow) -> SV1-15 (GPIO38)  = ESP RX
//   GPS RX  (green)  -> SV1-16 (GPIO39)  = ESP TX
//   GPS VCC (red)    -> SV2-13 (3.3 V). SV2-14/15 (5 V) are dead on USB-only power.
//   GPS GND (black)  -> SV2-17
//   SV2 counts from the USB-C end (pin 20 = USB end); SV1 counts from the X1 end.
//   SCL/SDA unconnected.
//
// Board in Arduino IDE: "AutosportLabs ESP-CAN-X2". Serial monitor 115200.
// Does not touch CAN. Config goes to RAM only (nothing saved on the module).
//
// Serial commands (type in the monitor, then Enter):
//   v  = re-read MON-VER      c = re-send config      r = cold restart GNSS
//   p  = enter passthrough (USB <-> GPS raw, for u-center 2). Reset the board to leave.

#include <Arduino.h>

#define GPS_RX_PIN 38   // ESP receives on this (module TX, yellow)
#define GPS_TX_PIN 39   // ESP transmits on this (module RX, green)
#define GPS_BAUD   115200

HardwareSerial &GPS = Serial1;

// ---------------- UBX frame building ----------------
static void ubxChecksum(const uint8_t *data, size_t len, uint8_t &a, uint8_t &b) {
  a = 0; b = 0;
  for (size_t i = 0; i < len; i++) { a += data[i]; b += a; }
}

static void ubxSend(uint8_t cls, uint8_t id, const uint8_t *payload, uint16_t len) {
  uint8_t hdr[6] = {0xB5, 0x62, cls, id, (uint8_t)(len & 0xFF), (uint8_t)(len >> 8)};
  uint8_t a = 0, b = 0;
  // checksum covers class, id, length, payload
  for (int i = 2; i < 6; i++) { a += hdr[i]; b += a; }
  for (uint16_t i = 0; i < len; i++) { a += payload[i]; b += a; }
  GPS.write(hdr, 6);
  if (len) GPS.write(payload, len);
  GPS.write(a); GPS.write(b);
}

// CFG-VALSET builder
struct ValSet {
  uint8_t buf[128];
  uint16_t n = 4;
  ValSet() { buf[0] = 0x00; buf[1] = 0x01; /*RAM*/ buf[2] = 0; buf[3] = 0; }
  void key(uint32_t k) { for (int i = 0; i < 4; i++) buf[n++] = (k >> (8 * i)) & 0xFF; }
  void u1(uint32_t k, uint8_t v)  { key(k); buf[n++] = v; }
  void u2(uint32_t k, uint16_t v) { key(k); buf[n++] = v & 0xFF; buf[n++] = v >> 8; }
};

// M10 configuration keys (u-blox M10 interface description)
const uint32_t CFG_SIGNAL_GPS_ENA          = 0x1031001F;
const uint32_t CFG_SIGNAL_GAL_ENA          = 0x10310021;
const uint32_t CFG_SIGNAL_BDS_ENA          = 0x10310022;
const uint32_t CFG_SIGNAL_GLO_ENA          = 0x10310025;
const uint32_t CFG_RATE_MEAS               = 0x30210001; // ms
const uint32_t CFG_RATE_NAV                = 0x30210002; // cycles per solution
const uint32_t CFG_NAVSPG_DYNMODEL         = 0x20110021; // 4 = automotive
const uint32_t CFG_MSGOUT_UBX_NAV_PVT_UART1= 0x20910007;
const uint32_t CFG_UART1OUTPROT_NMEA       = 0x10740002;

// ---------------- UBX parser ----------------
struct UbxParser {
  enum { S1, S2, CLS, ID, L1, L2, PAY, CKA, CKB } st = S1;
  uint8_t cls, id, ca, cb;
  uint16_t len, idx;
  uint8_t pay[256];
  uint32_t badCk = 0, tooLong = 0;
  // returns true when a full valid frame is in cls/id/pay/len
  bool feed(uint8_t c) {
    switch (st) {
      case S1: if (c == 0xB5) st = S2; break;
      case S2: st = (c == 0x62) ? CLS : (c == 0xB5 ? S2 : S1); break;
      case CLS: cls = c; ca = c; cb = ca; st = ID; break;
      case ID:  id = c; ca += c; cb += ca; st = L1; break;
      case L1:  len = c; ca += c; cb += ca; st = L2; break;
      case L2:  len |= (uint16_t)c << 8; ca += c; cb += ca; idx = 0;
                if (len > sizeof(pay)) { tooLong++; st = S1; }
                else st = len ? PAY : CKA; break;
      case PAY: pay[idx++] = c; ca += c; cb += ca; if (idx >= len) st = CKA; break;
      case CKA: if (c == ca) st = CKB; else { badCk++; st = S1; } break;
      case CKB: st = S1; if (c == cb) return true; badCk++; break;
    }
    return false;
  }
} P;

static inline uint32_t rdU4(const uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }
static inline int32_t  rdI4(const uint8_t *p) { return (int32_t)rdU4(p); }
static inline uint16_t rdU2(const uint8_t *p) { return p[0] | (p[1] << 8); }

// ---------------- state ----------------
struct Pvt {
  uint32_t iTOW; uint8_t fixType, flags, numSV;
  int32_t lat, lon, hMSL, gSpeed, velD;
  uint32_t hAcc, sAcc; uint16_t pDOP;
} pvt;

bool gotVer = false;
volatile int lastAckCls = -1, lastAckId = -1, lastAckOk = -1;
uint32_t pvtCount = 0, pvtCountWin = 0;
uint32_t lastITOW = 0, dtMin = 0xFFFFFFFF, dtMax = 0;
uint32_t lastPrint = 0;
bool passthru = false;

static void handleFrame() {
  if (P.cls == 0x01 && P.id == 0x07 && P.len == 92) {          // NAV-PVT
    const uint8_t *p = P.pay;
    pvt.iTOW = rdU4(p + 0);
    pvt.fixType = p[20]; pvt.flags = p[21]; pvt.numSV = p[23];
    pvt.lon = rdI4(p + 24); pvt.lat = rdI4(p + 28); pvt.hMSL = rdI4(p + 36);
    pvt.hAcc = rdU4(p + 40);
    pvt.velD = rdI4(p + 56); pvt.gSpeed = rdI4(p + 60);
    pvt.sAcc = rdU4(p + 68); pvt.pDOP = rdU2(p + 76);
    if (pvtCount) {
      uint32_t dt = pvt.iTOW - lastITOW;
      if (dt < dtMin) dtMin = dt;
      if (dt > dtMax) dtMax = dt;
    }
    lastITOW = pvt.iTOW; pvtCount++; pvtCountWin++;
  } else if (P.cls == 0x0A && P.id == 0x04 && P.len >= 40) {   // MON-VER
    char sw[31], hw[11], ext[31];
    memcpy(sw, P.pay, 30); sw[30] = 0;
    memcpy(hw, P.pay + 30, 10); hw[10] = 0;
    Serial.printf("MON-VER  sw: %s  hw: %s\n", sw, hw);
    for (int o = 40; o + 30 <= P.len; o += 30) {
      memcpy(ext, P.pay + o, 30); ext[30] = 0;
      Serial.printf("         ext: %s\n", ext);
    }
    if (strncmp(hw, "000A0000", 8) == 0) Serial.println("         -> hw 000A0000 = u-blox M10 (genuine)");
    else Serial.println("         -> hw is NOT 000A0000: not a u-blox M10?");
    gotVer = true;
  } else if (P.cls == 0x05 && P.len >= 2) {                    // ACK / NAK
    lastAckCls = P.pay[0]; lastAckId = P.pay[1]; lastAckOk = (P.id == 0x01);
  }
}

static void pump(uint32_t ms) {
  uint32_t t0 = millis();
  do {
    while (GPS.available()) if (P.feed(GPS.read())) handleFrame();
    delay(1);
  } while (millis() - t0 < ms);
}

static bool waitAck(uint8_t cls, uint8_t id, uint32_t ms) {
  lastAckCls = -1;
  uint32_t t0 = millis();
  while (millis() - t0 < ms) {
    pump(5);
    if (lastAckCls == cls && lastAckId == id) return lastAckOk == 1;
  }
  Serial.println("   (no ACK/NAK - timeout)");
  return false;
}

static bool readVersion() {
  gotVer = false;
  for (int i = 0; i < 3 && !gotVer; i++) {
    ubxSend(0x0A, 0x04, nullptr, 0);
    uint32_t t0 = millis();
    while (!gotVer && millis() - t0 < 700) pump(10);
  }
  return gotVer;
}

static void findBaud() {
  const uint32_t bauds[] = {115200, 38400, 9600, 230400, 57600};
  for (uint32_t b : bauds) {
    GPS.updateBaudRate(b);
    pump(50);
    Serial.printf("Trying %lu baud... ", (unsigned long)b);
    if (readVersion()) { Serial.printf("module answered at %lu\n", (unsigned long)b); return; }
    Serial.println("no answer");
  }
  Serial.println("!! No UBX reply at any baud. Check TX/RX (try swapping), power, GND.");
}

static void configure() {
  // 1) signals: GPS + Galileo only (one message, as u-blox requires for signal config)
  ValSet s;
  s.u1(CFG_SIGNAL_GPS_ENA, 1);
  s.u1(CFG_SIGNAL_GAL_ENA, 1);
  s.u1(CFG_SIGNAL_BDS_ENA, 0);
  s.u1(CFG_SIGNAL_GLO_ENA, 0);
  ubxSend(0x06, 0x8A, s.buf, s.n);
  Serial.printf("CFG signals GPS+GAL      : %s\n", waitAck(0x06, 0x8A, 1500) ? "ACK" : "NAK");
  pump(1200); // GNSS subsystem restarts after a signal change

  // 2) rate, dynamic model, output
  ValSet r;
  r.u2(CFG_RATE_MEAS, 100);
  r.u2(CFG_RATE_NAV, 1);
  r.u1(CFG_NAVSPG_DYNMODEL, 4);
  r.u1(CFG_MSGOUT_UBX_NAV_PVT_UART1, 1);
  r.u1(CFG_UART1OUTPROT_NMEA, 0);
  ubxSend(0x06, 0x8A, r.buf, r.n);
  Serial.printf("CFG 10Hz/auto/PVT/noNMEA : %s\n", waitAck(0x06, 0x8A, 1500) ? "ACK" : "NAK");
  dtMin = 0xFFFFFFFF; dtMax = 0; pvtCount = 0;
}

static void coldStart() {
  uint8_t p[4] = {0xFF, 0xFF, 0x02, 0x00}; // clear all BBR, controlled GNSS restart
  ubxSend(0x06, 0x04, p, 4);
  Serial.println("Cold restart sent (config in RAM survives a GNSS-only restart; press c if not).");
}

static const char *fixName(uint8_t f) {
  switch (f) { case 0: return "none"; case 1: return "DR"; case 2: return "2D";
               case 3: return "3D"; case 4: return "3D+DR"; case 5: return "time"; }
  return "?";
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println("\n=== gps_bench: HGLRC M100-5883 / u-blox M10 ===");
  GPS.setRxBufferSize(2048);
  GPS.begin(GPS_BAUD, SERIAL_8N1, GPS_RX_PIN, GPS_TX_PIN);
  findBaud();
  configure();
  Serial.println("Commands: v=version c=config r=cold start p=passthrough");
  Serial.println("Pass: rate 10.0 Hz, dt 100/100 ms, numSV>=12 at a window, sAcc<0.5 m/s stationary.\n");
}

void loop() {
  if (passthru) {
    while (Serial.available()) GPS.write(Serial.read());
    while (GPS.available()) Serial.write(GPS.read());
    return;
  }

  while (GPS.available()) if (P.feed(GPS.read())) handleFrame();

  if (Serial.available()) {
    char c = Serial.read();
    if (c == 'v') readVersion();
    else if (c == 'c') configure();
    else if (c == 'r') coldStart();
    else if (c == 'p') {
      Serial.println("Passthrough on. Close the monitor, connect u-center 2 to this COM port at 115200.");
      Serial.flush(); passthru = true; return;
    }
  }

  uint32_t now = millis();
  if (now - lastPrint >= 1000) {
    float hz = pvtCountWin * 1000.0f / (now - lastPrint);
    pvtCountWin = 0; lastPrint = now;
    if (pvtCount == 0) {
      Serial.printf("no NAV-PVT yet  (bad ck %lu)\n", (unsigned long)P.badCk);
      return;
    }
    float mph  = pvt.gSpeed * 0.00223694f;   // mm/s -> mph
    float sacc = pvt.sAcc / 1000.0f;         // m/s
    Serial.printf("%5.1f Hz  dt %lu/%lu ms  fix %-5s SV %2u  pDOP %.2f  hAcc %.1f m  "
                  "spd %5.1f mph  sAcc %.2f m/s  alt %.1f m  badck %lu\n",
                  hz, (unsigned long)(dtMin == 0xFFFFFFFF ? 0 : dtMin), (unsigned long)dtMax,
                  fixName(pvt.fixType), pvt.numSV, pvt.pDOP / 100.0f, pvt.hAcc / 1000.0f,
                  mph, sacc, pvt.hMSL / 1000.0f, (unsigned long)P.badCk);
    dtMin = 0xFFFFFFFF; dtMax = 0;
  }
}
