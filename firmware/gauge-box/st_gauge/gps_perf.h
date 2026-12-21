// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 crlong02 and contributors. See LICENSE.
/*
 * gps_perf.h - GPS performance timer for the ST Gauge Box (v0.8)
 *
 * Module: HGLRC M100-5883 (u-blox M10, ROM SPG 5.10). UBX over UART1:
 *   GPS TX (yellow) -> SV1-15 GPIO38 (ESP RX), GPS RX (green) -> SV1-16 GPIO39 (ESP TX),
 *   GPS VCC -> 3.3 V (SV2-13), GND -> SV2-17. SDA/SCL unused.
 * The ROM module forgets its settings at power-off, so every boot (and whenever
 * NAV-PVT stops for 5 s) the box sends: GPS + Galileo only, 10 Hz, automotive model,
 * NAV-PVT on UART1, NMEA off. All to RAM, nothing written to the module's flash.
 *
 * Timing: speed is the GPS Doppler speed (gSpeed), not position differences.
 * Crossing times are interpolated between the 10 Hz samples (speed linear,
 * distance quadratic inside each 100 ms step). Times use the GPS's own clock
 * (iTOW), not the ESP's.
 *
 * Runs (from a stop): 0-30, 0-60, 60-130 mph, 1/8 and 1/4 mile ET with trap speed
 * (average over the last 66 ft, as at a drag strip). Every time is also given
 * with 1 ft rollout ("_ro"), which is what Dragy and drag-strip timeslips use.
 * Each run carries: peak g, top speed, slope (altitude change / distance), fewest
 * satellites, worst speed accuracy, and how many samples arrived late.
 *
 * The core (UbxParser, PerfTimer) is plain C++ so it can be tested on a PC.
 */
#pragma once
#include <stdint.h>
#include <string.h>
#include <math.h>

#define GPS_MPS_TO_MPH 2.2369363f

// ---------------------------------------------------------------- UBX parser
struct UbxParser {
  enum { S1, S2, CLS, ID, L1, L2, PAY, CKA, CKB } st = S1;
  uint8_t cls = 0, id = 0, ca = 0, cb = 0;
  uint16_t len = 0, idx = 0;
  uint8_t pay[256];
  uint32_t badCk = 0, tooLong = 0;
  bool feed(uint8_t c) {                       // true = a complete, valid frame is in cls/id/pay/len
    switch (st) {
      case S1: if (c == 0xB5) st = S2; break;
      case S2: st = (c == 0x62) ? CLS : (c == 0xB5 ? S2 : S1); break;
      case CLS: cls = c; ca = c; cb = ca; st = ID; break;
      case ID:  id = c; ca += c; cb += ca; st = L1; break;
      case L1:  len = c; ca += c; cb += ca; st = L2; break;
      case L2:  len |= (uint16_t)c << 8; ca += c; cb += ca; idx = 0;
                if (len > sizeof(pay)) { tooLong++; st = S1; }
                else { st = len ? PAY : CKA; }
                break;
      case PAY: pay[idx++] = c; ca += c; cb += ca; if (idx >= len) st = CKA; break;
      case CKA: if (c == ca) st = CKB; else { badCk++; st = S1; } break;
      case CKB: st = S1; if (c == cb) return true; badCk++; break;
    }
    return false;
  }
};
static inline uint32_t ubxU4(const uint8_t* p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }
static inline int32_t  ubxI4(const uint8_t* p) { return (int32_t)ubxU4(p); }
static inline uint16_t ubxU2(const uint8_t* p) { return p[0] | (p[1] << 8); }

// One NAV-PVT sample, already in handy units
struct GpsSample {
  uint32_t iTOW;      // ms, GPS time of week
  uint8_t fix;        // 0 none, 2 2D, 3 3D, 4 GNSS+DR
  bool fixOk;         // flags bit 0 (gnssFixOK)
  uint8_t numSV;
  float speed;        // m/s, ground speed (Doppler)
  float sAcc;         // m/s
  float hAcc;         // m
  float alt;          // m above sea level
  uint32_t unix;      // UTC seconds, 0 if date/time not valid yet
};

static uint32_t gpsUnix(int y, int mo, int d, int h, int mi, int s) {   // days-from-civil
  y -= mo <= 2;
  int era = (y >= 0 ? y : y - 399) / 400;
  unsigned yoe = (unsigned)(y - era * 400);
  unsigned doy = (153 * (mo + (mo > 2 ? -3 : 9)) + 2) / 5 + d - 1;
  unsigned doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
  long days = era * 146097L + (long)doe - 719468L;
  return (uint32_t)(days * 86400L + h * 3600L + mi * 60L + s);
}

static bool gpsParsePvt(const uint8_t* p, uint16_t len, GpsSample& o) {
  if (len != 92) return false;
  o.iTOW = ubxU4(p + 0);
  uint8_t valid = p[11];
  o.fix = p[20];
  o.fixOk = p[21] & 0x01;
  o.numSV = p[23];
  o.hAcc = ubxU4(p + 40) / 1000.0f;
  o.alt = ubxI4(p + 36) / 1000.0f;
  o.speed = ubxI4(p + 60) / 1000.0f;
  o.sAcc = ubxU4(p + 68) / 1000.0f;
  o.unix = ((valid & 0x03) == 0x03) ? gpsUnix(ubxU2(p + 4), p[6], p[7], p[8], p[9], p[10]) : 0;
  return true;
}

// ---------------------------------------------------------------- Performance timer
struct PerfRun {
  uint32_t unix;                 // UTC start time, 0 if unknown
  float t030, t060, t60130;      // s (from the extrapolated launch)
  float t060ro;                  // s, 0-60 with 1 ft rollout
  float t18, trap18, t14, trap14;        // ET s / trap mph, from launch
  float t18ro, t14ro;            // ET with 1 ft rollout (drag-strip style)
  float peakG, maxMph, slopePct; // slope + = uphill, over the measured distance
  float maxSAcc;                 // worst speed accuracy during the run, m/s
  uint8_t minSV;                 // fewest satellites during the run
  uint8_t lateSamples;           // samples more than 150 ms apart
  uint8_t endReason;             // 1 stopped, 2 lifted, 3 timeout, 4 GPS dropout
  char tag[17];                  // e.g. tune name / CVN, set by the main sketch
};

enum PerfState : uint8_t { PERF_NOGPS = 0, PERF_WAIT = 1, PERF_READY = 2, PERF_RUNNING = 3, PERF_DONE = 4 };

class PerfTimer {
 public:
  // Thresholds
  static constexpr float ARM_MAX_SPEED = 0.30f;      // m/s (0.7 mph) counts as stopped
  static constexpr uint32_t ARM_STILL_MS = 1000;     // stopped this long to arm
  static constexpr float LAUNCH_SPEED = 0.30f;       // m/s, first sample above "stopped" starts the clock
  static constexpr float GOOD_SACC = 0.50f;          // m/s, needed to arm
  static constexpr uint8_t GOOD_SV = 6;
  static constexpr float ROLLOUT_M = 0.3048f;
  static constexpr float EIGHTH_M = 201.168f, QUARTER_M = 402.336f, TRAP_M = 20.1168f;
  static constexpr float MPH30 = 30.0f / GPS_MPS_TO_MPH, MPH60 = 60.0f / GPS_MPS_TO_MPH, MPH130 = 130.0f / GPS_MPS_TO_MPH;
  static constexpr float LIFT_DROP = 5.0f / GPS_MPS_TO_MPH;   // 5 mph below the run's top speed = lifted
  static constexpr uint32_t MAX_RUN_MS = 60000;
  static constexpr uint32_t DROPOUT_MS = 1000;

  PerfState state = PERF_NOGPS;
  PerfRun cur;                   // the run in progress, or the last one finished
  bool haveFinished = false;     // a new finished run waits in cur
  float liveG = 0;               // smoothed acceleration, g
  char tag[17] = "";

  // Live time since launch, s (call with ms since the last sample to smooth between samples)
  float elapsed(uint32_t msSinceSample) const {
    if (state != PERF_RUNNING) return 0;
    return (tdiff(lastT, t0ms) + t0back + (float)msSinceSample) / 1000.0f;
  }
  float ageMs(uint32_t t) const { return tdiff(t, lastT); }

  void feed(const GpsSample& s) {
    bool good = s.fixOk && s.fix >= 3 && s.numSV >= GOOD_SV && s.sAcc <= GOOD_SACC;
    bool usable = s.fixOk && s.fix >= 2;
    float dtMs = havePrev ? tdiff(s.iTOW, lastT) : 100.0f;
    if (havePrev && (dtMs <= 0 || dtMs > 5000)) havePrev = false;   // time jump (first fix, restart)

    // Smoothed acceleration from the last ~300 ms
    if (havePrev && dtMs > 0) {
      float a = (s.speed - lastV) / (dtMs / 1000.0f) / 9.80665f;
      liveG = liveG + 0.35f * (a - liveG);
    }

    switch (state) {
      case PERF_NOGPS:
      case PERF_WAIT:
        state = usable ? PERF_WAIT : PERF_NOGPS;
        tryArm(s, good);
        break;
      case PERF_DONE:
        tryArm(s, good);
        if (!usable) state = PERF_NOGPS;
        break;
      case PERF_READY:
        if (!good && !(usable && s.speed > LAUNCH_SPEED)) { state = usable ? PERF_WAIT : PERF_NOGPS; stillMs = 0; pending = false; break; }
        // First moving sample: hold it; the next one gives the acceleration to place the launch exactly
        if (pending) {
          if (s.speed > pendV && tdiff(s.iTOW, pendT) > 0) startRun(s);
          else pending = false;                                // GPS speed spike, stay armed
        } else if (s.speed > LAUNCH_SPEED && havePrev) {
          pending = true; pendT = s.iTOW; pendV = s.speed; pendAlt = s.alt;
          pendSV = s.numSV; pendSAcc = s.sAcc; pendUnix = s.unix;
        }
        break;
      case PERF_RUNNING:
        if (!usable || dtMs > DROPOUT_MS) { finish(4); break; }
        step(s, dtMs);
        break;
    }
    lastT = s.iTOW; lastV = s.speed; havePrev = true;
  }

  static const char* stateName(PerfState s) {
    switch (s) { case PERF_NOGPS: return "no_gps"; case PERF_WAIT: return "waiting";
                 case PERF_READY: return "ready"; case PERF_RUNNING: return "running"; default: return "done"; }
  }

 private:
  bool havePrev = false;
  uint32_t lastT = 0;            // iTOW of the last sample
  float lastV = 0;
  float stillMs = 0;
  uint32_t t0ms = 0;             // iTOW of the sample just before launch
  float t0back = 0;              // launch was this many ms before t0ms (extrapolated)
  float segD = 0;                // distance from launch at lastT
  float tRo = NAN;               // s from launch when 1 ft was covered
  float altStart = 0, altLast = 0, distLast = 0;
  bool pending = false;          // one moving sample seen while armed
  uint32_t pendT = 0, pendUnix = 0;
  float pendV = 0, pendAlt = 0, pendSAcc = 0;
  uint8_t pendSV = 0;

  static float tdiff(uint32_t a, uint32_t b) {             // a - b in ms across the week wrap
    int32_t d = (int32_t)(a - b);
    const int32_t WEEK = 604800000;
    if (d > WEEK / 2) d -= WEEK; else if (d < -WEEK / 2) d += WEEK;
    return (float)d;
  }

  void tryArm(const GpsSample& s, bool good) {
    if (!good || s.speed > ARM_MAX_SPEED) { stillMs = 0; if (state == PERF_READY) state = PERF_WAIT; return; }
    if (havePrev) stillMs += tdiff(s.iTOW, lastT);
    if (stillMs >= ARM_STILL_MS) state = PERF_READY;
  }

  // s from launch for a sample time
  float since(uint32_t iTOW) const { return (tdiff(iTOW, t0ms) + t0back) / 1000.0f; }

  void startRun(const GpsSample& s) {
    // v(t) = a (t - launch); a from the first two moving samples (pend, s)
    float dt = tdiff(s.iTOW, pendT);                         // ms
    float a = (s.speed - pendV) / dt;                        // m/s per ms
    float back = a > 1e-6f ? pendV / a : 0;                  // launch was this long before pend
    if (back > 300) back = 300;                              // sanity limit (a slow roll-in, or noise)
    t0ms = pendT; t0back = back;
    pending = false;

    memset(&cur, 0, sizeof(cur));
    cur.t030 = cur.t060 = cur.t60130 = cur.t060ro = NAN;
    cur.t18 = cur.trap18 = cur.t14 = cur.trap14 = cur.t18ro = cur.t14ro = NAN;
    cur.slopePct = NAN;
    cur.unix = pendUnix;
    cur.minSV = pendSV; cur.maxSAcc = pendSAcc;
    strncpy(cur.tag, tag, sizeof(cur.tag) - 1);
    tRo = NAN; segD = 0;
    t60 = NAN; t8trap = t4trap = t8ro = t4ro = NAN;
    altStart = altLast = pendAlt; distLast = 0;
    state = PERF_RUNNING;
    haveFinished = false;

    float tp = since(pendT);
    segment(0, 0, tp, pendV);                                // launch -> first moving sample
    segment(tp, pendV, since(s.iTOW), s.speed);              // -> this sample
    track(s);
  }

  void step(const GpsSample& s, float dtMs) {
    if (dtMs > 150) { if (cur.lateSamples < 255) cur.lateSamples++; }
    float ta = since(lastT), tb = since(s.iTOW);
    segment(ta, lastV, tb, s.speed);
    track(s);
    float mph = s.speed * GPS_MPS_TO_MPH;
    if (s.speed < ARM_MAX_SPEED || (s.speed < 0.5f && cur.maxMph > 3.0f)) { finish(1); return; }   // stopped (or a creep / GPS speed spike)
    if (cur.maxMph - mph > LIFT_DROP * GPS_MPS_TO_MPH) { finish(2); return; }
    if (tb * 1000.0f > MAX_RUN_MS) { finish(3); return; }
  }

  void track(const GpsSample& s) {
    float mph = s.speed * GPS_MPS_TO_MPH;
    if (mph > cur.maxMph) cur.maxMph = mph;
    if (s.numSV < cur.minSV) cur.minSV = s.numSV;
    if (s.sAcc > cur.maxSAcc) cur.maxSAcc = s.sAcc;
    if (liveG > cur.peakG) cur.peakG = liveG;
    altLast = s.alt; distLast = segD;
  }

  // time (s from launch) when distance D is reached inside [ta,tb] with speed linear va->vb
  static float distCross(float ta, float va, float da, float tb, float vb, float D) {
    float dt = tb - ta, need = D - da;
    float a = dt > 0 ? (vb - va) / dt : 0;
    float tau;
    if (fabsf(a) < 1e-6f) tau = va > 0 ? need / va : 0;
    else {
      float disc = va * va + 2 * a * need;
      if (disc < 0) disc = 0;
      tau = (-va + sqrtf(disc)) / a;
    }
    if (tau < 0) tau = 0;
    if (tau > dt) tau = dt;
    return ta + tau;
  }
  static float speedCross(float ta, float va, float tb, float vb, float S) {
    return (vb == va) ? tb : ta + (S - va) / (vb - va) * (tb - ta);
  }

  float t60 = NAN, t8trap = NAN, t4trap = NAN, t8ro = NAN, t4ro = NAN;

  void segment(float ta, float va, float tb, float vb) {
    float da = segD, db = da + 0.5f * (va + vb) * (tb - ta);
    // speed marks (first crossing only)
    if (isnan(cur.t030) && va < MPH30 && vb >= MPH30) cur.t030 = speedCross(ta, va, tb, vb, MPH30);
    if (isnan(cur.t060) && va < MPH60 && vb >= MPH60) { cur.t060 = speedCross(ta, va, tb, vb, MPH60); t60 = cur.t060; }
    if (isnan(cur.t60130) && !isnan(t60) && va < MPH130 && vb >= MPH130) cur.t60130 = speedCross(ta, va, tb, vb, MPH130) - t60;
    // distance marks
    auto mark = [&](float D, float& out) { if (isnan(out) && da < D && db >= D) out = distCross(ta, va, da, tb, vb, D); };
    mark(ROLLOUT_M, tRo);
    mark(EIGHTH_M - TRAP_M, t8trap);
    mark(EIGHTH_M, cur.t18);
    mark(QUARTER_M - TRAP_M, t4trap);
    mark(QUARTER_M, cur.t14);
    mark(EIGHTH_M + ROLLOUT_M, t8ro);
    mark(QUARTER_M + ROLLOUT_M, t4ro);
    segD = db;
  }

  void finish(uint8_t why) {
    cur.endReason = why;
    if (!isnan(tRo)) {
      if (!isnan(cur.t060)) cur.t060ro = cur.t060 - tRo;
      if (!isnan(t8ro)) cur.t18ro = t8ro - tRo;
      if (!isnan(t4ro)) cur.t14ro = t4ro - tRo;
    }
    if (!isnan(cur.t18) && !isnan(t8trap) && cur.t18 > t8trap) cur.trap18 = TRAP_M / (cur.t18 - t8trap) * GPS_MPS_TO_MPH;
    if (!isnan(cur.t14) && !isnan(t4trap) && cur.t14 > t4trap) cur.trap14 = TRAP_M / (cur.t14 - t4trap) * GPS_MPS_TO_MPH;
    if (distLast > 50) cur.slopePct = (altLast - altStart) / distLast * 100.0f;
    haveFinished = !isnan(cur.t030);           // ignore creeping / parking-lot moves
    state = PERF_DONE;
    stillMs = 0;
  }
};

// ---------------------------------------------------------------- Arduino side
#ifdef ARDUINO
#include <Arduino.h>
#include <Preferences.h>

#ifndef GPS_RX_PIN
#define GPS_RX_PIN 38          // ESP receives (GPS TX, yellow, SV1-15)
#endif
#ifndef GPS_TX_PIN
#define GPS_TX_PIN 39          // ESP sends (GPS RX, green, SV1-16)
#endif
#define GPS_BAUD 115200
#define PERF_KEEP 10           // runs kept in flash

static HardwareSerial& GPSU = Serial1;
static UbxParser gpsP;
static PerfTimer perf;
static GpsSample gpsLast = {};
static uint32_t gpsLastMs = 0, gpsPvtN = 0, gpsPvtWin = 0, gpsWinMs = 0;
static float gpsHz = 0;
static char gpsSw[31] = "", gpsHw[11] = "";
static uint8_t gpsCfgStep = 0;           // 0 ask version, 1 send signals, 2 send rate, 3 running
static uint32_t gpsCfgAt = 0, gpsCfgRounds = 0;
static int8_t gpsAckSig = -1, gpsAckRate = -1;   // -1 none, 0 NAK, 1 ACK
static PerfRun perfRuns[PERF_KEEP];
static uint8_t perfN = 0;                // runs stored (newest first)
static Preferences perfPrefs;

static void gpsSend(uint8_t cls, uint8_t id, const uint8_t* p, uint16_t n) {
  uint8_t h[6] = {0xB5, 0x62, cls, id, (uint8_t)(n & 0xFF), (uint8_t)(n >> 8)};
  uint8_t a = 0, b = 0;
  for (int i = 2; i < 6; i++) { a += h[i]; b += a; }
  for (uint16_t i = 0; i < n; i++) { a += p[i]; b += a; }
  GPSU.write(h, 6); if (n) GPSU.write(p, n); GPSU.write(a); GPSU.write(b);
}
struct GpsValSet {
  uint8_t b[96]; uint16_t n = 4;
  GpsValSet() { b[0] = 0; b[1] = 0x01; b[2] = 0; b[3] = 0; }      // version 0, RAM layer
  void key(uint32_t k) { for (int i = 0; i < 4; i++) b[n++] = (k >> (8 * i)) & 0xFF; }
  void u1(uint32_t k, uint8_t v) { key(k); b[n++] = v; }
  void u2(uint32_t k, uint16_t v) { key(k); b[n++] = v & 0xFF; b[n++] = v >> 8; }
};

static void gpsConfigStep(uint32_t now) {
  switch (gpsCfgStep) {
    case 0:                                                   // MON-VER (proves a real M10)
      gpsSend(0x0A, 0x04, nullptr, 0);
      gpsCfgStep = 1; gpsCfgAt = now; gpsCfgRounds++;
      break;
    case 1:
      if (now - gpsCfgAt < 400) return;
      { GpsValSet v;                                          // signals: one message, as u-blox requires
        v.u1(0x1031001F, 1); v.u1(0x10310021, 1); v.u1(0x10310022, 0); v.u1(0x10310025, 0);
        gpsAckSig = -1; gpsSend(0x06, 0x8A, v.b, v.n); }
      gpsCfgStep = 2; gpsCfgAt = now;
      break;
    case 2:
      if (now - gpsCfgAt < 1300) return;                      // GNSS restarts after a signal change
      { GpsValSet v;
        v.u2(0x30210001, 100);   // CFG-RATE-MEAS 100 ms = 10 Hz
        v.u2(0x30210002, 1);     // CFG-RATE-NAV
        v.u1(0x20110021, 4);     // CFG-NAVSPG-DYNMODEL automotive
        v.u1(0x20910007, 1);     // CFG-MSGOUT-UBX_NAV_PVT_UART1
        v.u1(0x10740002, 0);     // CFG-UART1OUTPROT-NMEA off
        gpsAckRate = -1; gpsSend(0x06, 0x8A, v.b, v.n); }
      gpsCfgStep = 3; gpsCfgAt = now;
      break;
    default: break;
  }
}

static void perfLoad() {
  uint8_t ver = perfPrefs.getUChar("ver", 0);
  if (ver != 1) return;
  perfN = perfPrefs.getUChar("n", 0);
  if (perfN > PERF_KEEP) perfN = 0;
  if (perfN && perfPrefs.getBytes("runs", perfRuns, sizeof(PerfRun) * perfN) != sizeof(PerfRun) * perfN) perfN = 0;
}
static void perfSave() {
  perfPrefs.putUChar("ver", 1);
  perfPrefs.putUChar("n", perfN);
  if (perfN) perfPrefs.putBytes("runs", perfRuns, sizeof(PerfRun) * perfN);
}
static void perfStore(const PerfRun& r) {
  for (int i = (perfN < PERF_KEEP ? perfN : PERF_KEEP - 1); i > 0; i--) perfRuns[i] = perfRuns[i - 1];
  perfRuns[0] = r;
  if (perfN < PERF_KEEP) perfN++;
  perfSave();
}
static void perfClear() { perfN = 0; perfSave(); }

// Tag runs with something from the main sketch (tune name or CVN). Up to 16 characters.
static void perfSetTag(const char* t) {
  strncpy(perf.tag, t ? t : "", sizeof(perf.tag) - 1); perf.tag[sizeof(perf.tag) - 1] = 0;
  for (char* c = perf.tag; *c; c++) if (*c == '"' || *c == '\\' || *c < 0x20) *c = '_';   // safe inside JSON
}

static void gpsBegin() {
  GPSU.setRxBufferSize(4096);
  GPSU.begin(GPS_BAUD, SERIAL_8N1, GPS_RX_PIN, GPS_TX_PIN);
  perfPrefs.begin("stperf", false);
  perfLoad();
  gpsCfgStep = 0;
}

// Call every loop(). Never blocks.
static void gpsLoop() {
  uint32_t now = millis();
  int budget = 2048;                                          // bytes per call; the 4 KB buffer covers the rest
  while (budget-- > 0 && GPSU.available()) {
    if (!gpsP.feed((uint8_t)GPSU.read())) continue;
    if (gpsP.cls == 0x01 && gpsP.id == 0x07) {
      GpsSample s;
      if (gpsParsePvt(gpsP.pay, gpsP.len, s)) {
        gpsLast = s; gpsLastMs = now; gpsPvtN++; gpsPvtWin++;
        perf.feed(s);
        if (perf.haveFinished) { perf.haveFinished = false; perfStore(perf.cur); }
      }
    } else if (gpsP.cls == 0x0A && gpsP.id == 0x04 && gpsP.len >= 40) {
      memcpy(gpsSw, gpsP.pay, 30); gpsSw[30] = 0;
      memcpy(gpsHw, gpsP.pay + 30, 10); gpsHw[10] = 0;
    } else if (gpsP.cls == 0x05 && gpsP.len >= 2 && gpsP.pay[0] == 0x06 && gpsP.pay[1] == 0x8A) {
      int8_t r = gpsP.id == 0x01 ? 1 : 0;
      if (gpsAckSig < 0) gpsAckSig = r; else gpsAckRate = r;
    }
  }
  if (now - gpsWinMs >= 1000) { gpsHz = gpsPvtWin * 1000.0f / (now - gpsWinMs); gpsPvtWin = 0; gpsWinMs = now; }
  gpsConfigStep(now);
  // No NAV-PVT for 5 s after configuring (module unplugged or re-powered): configure again
  if (gpsCfgStep == 3 && now - gpsCfgAt > 5000 && (!gpsLastMs || now - gpsLastMs > 5000)) gpsCfgStep = 0;
  if (gpsLastMs && now - gpsLastMs > 2000 && perf.state != PERF_NOGPS) {
    GpsSample none = {}; none.iTOW = gpsLast.iTOW + (now - gpsLastMs);
    perf.feed(none);                                          // ends a run on a dropout
  }
}

static bool gpsFresh() { return gpsLastMs && millis() - gpsLastMs < 1000; }

static String perfNum(float v, int d) { return isnan(v) ? String("null") : String(v, d); }

// Keys for SYNC, only those named in its ?sel= list
static String gpsSlimJson(const String& sel) {
  String j;
  bool fresh = gpsFresh();
  uint32_t since = millis() - gpsLastMs;
  if (sel.indexOf("gps_mph") >= 0 && fresh) j += ",\"gps_mph\":" + String(gpsLast.speed * GPS_MPS_TO_MPH, 1);
  if (sel.indexOf("accel_g") >= 0 && fresh) j += ",\"accel_g\":" + String(perf.liveG, 2);
  if (sel.indexOf("perf_state") >= 0) j += String(",\"perf_state\":\"") + PerfTimer::stateName(perf.state) + "\"";
  if (sel.indexOf("perf_t") >= 0 && perf.state == PERF_RUNNING) j += ",\"perf_t\":" + String(perf.elapsed(since), 2);
  const PerfRun* r = perfN ? &perfRuns[0] : nullptr;
  if (sel.indexOf("last_060") >= 0 && r && !isnan(r->t060ro)) j += ",\"last_060\":" + String(r->t060ro, 2);
  if (sel.indexOf("last_qm") >= 0 && r && !isnan(r->t14ro)) j += ",\"last_qm\":" + String(r->t14ro, 2);
  if (sel.indexOf("last_trap") >= 0 && r && !isnan(r->trap14)) j += ",\"last_trap\":" + String(r->trap14, 1);
  return j;
}

static String perfRunJson(const PerfRun& r) {
  static const char* ends[] = {"", "stopped", "lifted", "timeout", "gps_dropout"};
  String j = "{\"utc\":" + String(r.unix) + ",\"tag\":\"" + String(r.tag) + "\"";
  j += ",\"t0_30\":" + perfNum(r.t030, 2) + ",\"t0_60\":" + perfNum(r.t060, 2) + ",\"t0_60_ro\":" + perfNum(r.t060ro, 2);
  j += ",\"t60_130\":" + perfNum(r.t60130, 2);
  j += ",\"eighth\":" + perfNum(r.t18, 2) + ",\"eighth_ro\":" + perfNum(r.t18ro, 2) + ",\"eighth_trap\":" + perfNum(r.trap18, 1);
  j += ",\"quarter\":" + perfNum(r.t14, 2) + ",\"quarter_ro\":" + perfNum(r.t14ro, 2) + ",\"quarter_trap\":" + perfNum(r.trap14, 1);
  j += ",\"peak_g\":" + String(r.peakG, 2) + ",\"max_mph\":" + String(r.maxMph, 1) + ",\"slope_pct\":" + perfNum(r.slopePct, 1);
  j += ",\"min_sv\":" + String(r.minSV) + ",\"max_sacc\":" + String(r.maxSAcc, 2) + ",\"late\":" + String(r.lateSamples);
  j += ",\"ok\":" + String((r.minSV >= 6 && r.maxSAcc <= 0.5f && r.lateSamples == 0) ? "true" : "false");
  j += String(",\"end\":\"") + ends[r.endReason < 5 ? r.endReason : 0] + "\"}";
  return j;
}

// "gps" object for the full /data.json
static String gpsDetailJson() {
  bool fresh = gpsFresh();
  uint32_t since = millis() - gpsLastMs;
  String j = ",\"gps\":{\"fresh\":" + String(fresh ? "true" : "false");
  j += ",\"hw\":\"" + String(gpsHw) + "\",\"sw\":\"" + String(gpsSw) + "\"";
  j += ",\"m10\":" + String(strncmp(gpsHw, "000A0000", 8) == 0 ? "true" : "false");
  j += ",\"cfg\":{\"rounds\":" + String(gpsCfgRounds) + ",\"signals\":" + String(gpsAckSig) + ",\"rate\":" + String(gpsAckRate) + "}";
  j += ",\"hz\":" + String(gpsHz, 1) + ",\"pvt\":" + String(gpsPvtN) + ",\"bad_ck\":" + String(gpsP.badCk);
  if (gpsLastMs) {
    j += ",\"fix\":" + String(gpsLast.fixOk ? gpsLast.fix : 0) + ",\"sv\":" + String(gpsLast.numSV);
    j += ",\"mph\":" + String(gpsLast.speed * GPS_MPS_TO_MPH, 1) + ",\"sacc\":" + String(gpsLast.sAcc, 2);
    j += ",\"hacc\":" + String(gpsLast.hAcc, 1) + ",\"alt_m\":" + String(gpsLast.alt, 1);
    j += ",\"age_ms\":" + String(since);
  }
  j += "},\"perf\":{\"state\":\"" + String(PerfTimer::stateName(perf.state)) + "\"";
  j += ",\"t\":" + String(perf.state == PERF_RUNNING ? perf.elapsed(since) : 0.0f, 2);
  j += ",\"g\":" + String(fabsf(perf.liveG) < 0.005f ? 0.0f : perf.liveG, 2) + ",\"runs\":" + String(perfN);
  if (perfN) j += ",\"last\":" + perfRunJson(perfRuns[0]);
  j += "}";
  return j;
}

// /perf: every stored run, newest first
static String perfListJson() {
  String j = "{\"runs\":[";
  for (uint8_t i = 0; i < perfN; i++) { if (i) j += ","; j += perfRunJson(perfRuns[i]); }
  return j + "]}";
}
#endif  // ARDUINO
