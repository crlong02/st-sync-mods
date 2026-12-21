// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 crlong02 and contributors. See LICENSE.
/*
 * ST Gauge Box - firmware v0.8 (ESP32-CAN-X2 Rev D)
 * v0.8: GPS performance timer (gps_perf.h). u-blox M10 GPS on UART1 (GPS TX ->
 *       GPIO38 / SV1-15, GPS RX -> GPIO39 / SV1-16, 3.3 V, GND), 10 Hz Doppler
 *       speed. Auto-arms when stopped with a good fix; times 0-30, 0-60, 60-130,
 *       1/8 and 1/4 mile ET + trap, with and without 1 ft rollout. Last 10 runs
 *       kept in flash (NVS "stperf"), each tagged with the PCM calibration ID
 *       (or CVN) from v0.7.7. New: /perf (all runs, ?clear=1 to wipe), "gps"
 *       and "perf" in /data.json, GPS row and run list on the web page.
 *       SYNC can ask for gps_mph, accel_g, perf_state, perf_t, last_060,
 *       last_qm, last_trap by naming them in ?sel= (only named keys are sent).
 * v0.7.7: tune ID. When the PCM starts answering (each start), the box first
 *       reads Mode 09 from it once: which info it supports (09 00), then VIN
 *       (09 02), calibration ID (09 04) and CVN (09 06), up to 3 tries each,
 *       alternating with normal polling (gauges keep updating). A new start =
 *       the PCM answers again after 10 s or more of silence. Shown on the web page ("PCM" line) and in
 *       /data.json under "pcm_id" with the raw replies and any refusal code.
 *       /pcmid?again=1 reads them again. Not sent to SYNC. ISO-TP receive
 *       buffer 64 -> 128 bytes (several calibration IDs need more than 64).
 * v0.7.6: Wi-Fi diagnostics, nothing else changed. The box remembers devices
 *       that joined STGauge before (SYNC, your phone; up to 6, kept in flash
 *       across power cycles) and always keeps them in sys.wifi_probes, marked
 *       with "*", so SYNC's searches after a cold start are no longer pushed
 *       out by passing phones. New sys.wifi_known lists the remembered devices.
 * v0.7.5: Wi-Fi drop diagnostics, nothing else changed. Each drop in
 *       sys.wifi_log now carries the 802.11 reason code ("drop ..9f:b0:de r8"),
 *       so the log shows whether SYNC left (e.g. r3/r8) or the box dropped it
 *       (e.g. r4 inactivity, r15 handshake timeout). Needs ESP-IDF 5.1.1+
 *       (Arduino ESP32 core 3.x); older cores log the drop without a reason.
 *       New sys.wifi_now lists who is connected right now with signal strength.
 * v0.7.4: Wi-Fi start-up diagnostics, nothing else changed. Records when the
 *       access point came up (sys.ap_up_s) and every device that searched for it
 *       (probe requests: first/last seen as box uptime, count, signal) in
 *       sys.wifi_probes. Shows whether SYNC looks for STGauge early and fails to
 *       join, or doesn't look until minutes after start-up.
 * v0.7.3: SYNC (requests with ?sel=) gets a slim reply with only the gauge values;
 *       the 2 s serial dump runs only when a computer is connected to USB (an
 *       unread USB serial port can stall the loop and delay SYNC's replies);
 *       Link line adds SYNC request timing (longest gap, slow count, reply ms).
 * v0.7.2: Wi-Fi AP allows 8 devices (was 4) and drops dead stations after 30 s
 *       (was 300 s), so SYNC's re-joins can't fill every slot. Logs the last 12
 *       Wi-Fi joins / drops / IPs handed out (sys.wifi_log, Link line).
 * v0.7.1: "sys" diagnostics (SYNC request count/age, Wi-Fi stations, data age,
 *       free heap, last reset reason) and a Link line on the web page, to find
 *       where the SYNC readout stalls. JSON buffer reserved up front.
 * v0.7: fuel temperature from the flex sensor's LOW pulse width (confirmed on the
 *       truck 2026-12-01: low gave 15.9 C, high gave 520 C). Sent as fuel_c
 *       (smoothed, 1-5 ms valid range) for the SYNC Fuel gauge; Fuel on the web page.
 * v0.4: battery voltage (Mode 01 PID 0x42) sent as batt_v; Mode 01
 *       supported-PID discovery (reported in /data.json "supported_01");
 *       read-only Mode 22 identifier scanner: /scan?start=F400&end=F4FF,
 *       results at /scan.json (used to find IAT2, CHT etc.).
 * v0.4.1: IAT2 (charge air, after the intercooler) from standard Mode 01
 *       PID 0x68 (intake air temp sensors 1 and 2); sent as iat2_c.
 * v0.5: ISO-TP multi-frame receive with flow control (v0.4.x never sent the
 *       flow-control frame, so long replies such as PID 0x68 stalled the PCM
 *       for ~1 s each). Watch tool: /watch?ids=0307,0466,... polls up to 8
 *       Mode 22 identifiers and records last/min/max at /watch.json, with
 *       MAP and RPM min/max over the same period for matching.
 * v0.6: new Wi-Fi password; trans temp asked of the PCM (7E0) first (this
 *       truck has no TCM); polls Ford throttle-inlet boost TCBP (22 0307,
 *       raw/64 kPa) and requested boost (22 0466, raw/128 kPa), shown in
 *       /data.json under obd and on the web page with IAT2, trans, battery.
 * v0.2.2: adds the gauges mod's native keys boost_kpa, eth_pct, ect_c.
 * v0.3: transmission fluid temp (Ford Mode 22 DID 1E1C), probed on the TCM
 *       (7E1) then the PCM (7E0); sent as tft_c. Scaling raw/16 C is assumed.
 *
 * Change from v0.1: the 2020+ Explorer's OBD port sits behind the Gateway
 * Module, so it is silent until a tool asks for something. v0.2 polls the
 * PCM with standard OBD-II Mode 01 requests (read-only, like any scan tool)
 * instead of listening passively.
 *
 *  - CAN1 (X1) 500 kbps, NORMAL mode. Requests go to the PCM's physical
 *    address 0x7E0; replies come back on 0x7E8.
 *  - Polls: RPM (0x0C), MAP (0x0B), barometric pressure (0x33),
 *    intake air temp (0x0F), coolant temp (0x05). About 20 requests/s total (v0.2.1).
 *  - Boost (psi) = (MAP - baro) * 0.145. Note: Mode 01 MAP tops out at
 *    255 kPa absolute (~22 psi boost). Ford extended PIDs come later.
 *  - If the PCM stops answering (key off), polling backs off to one request
 *    every 2 s so the box doesn't keep the network busy.
 *  - Flex sensor on GPIO47 (SV1-9) and 100 Hz test signal on GPIO21 (SV1-8):
 *    unchanged from v0.1.
 *  - Wi-Fi AP "STGauge" at 192.168.4.1. /data.json now also carries the
 *    SYNC status-bar fields: {"seq":..,"boost":..,"eth":..}.
 *
 * UNPLUG THE BOX before any FORScan module programming.
 * Board (Arduino IDE): "AutosportLabs ESP32-CAN-X2" (USB CDC On Boot: Enabled).
 */

#include <WiFi.h>
#include <WebServer.h>
#include "driver/twai.h"
#include "esp_system.h"
#include "esp_wifi.h"
#include "esp_idf_version.h"                       // v0.7.5: ESP_IDF_VERSION for the drop reason
#include <Preferences.h>                            // v0.7.6: remembered devices in flash (NVS)
#include "gps_perf.h"                               // v0.8: GPS performance timer

static const char* AP_SSID = "STGauge";
// Wi-Fi password lives in secrets.h (not in git). Copy secrets.example.h to
// secrets.h and set your own; SYNC must be given it once.
#include "secrets.h"
#ifndef AP_PASS
#error "Create secrets.h from secrets.example.h and set AP_PASS"
#endif

#define LED_PIN      2
#define CAN1_TX_PIN  GPIO_NUM_7
#define CAN1_RX_PIN  GPIO_NUM_6
#define FLEX_PIN     47
#define TEST_OUT_PIN 21

#define PCM_REQ_ID   0x7E0
#define PCM_RESP_ID  0x7E8

WebServer server(80);

// ---------------- Flex sensor (unchanged) ----------------
volatile uint32_t lastFall = 0, lastRise = 0;
volatile uint32_t periodUs = 0, lowUs = 0, highUs = 0;
volatile uint32_t lastEdgeMs = 0, edgeCount = 0;

void IRAM_ATTR flexIsr() {
  uint32_t now = micros();
  if (digitalRead(FLEX_PIN) == LOW) {
    if (lastFall) periodUs = now - lastFall;
    if (lastRise) highUs = now - lastRise;
    lastFall = now;
  } else {
    if (lastFall) lowUs = now - lastFall;
    lastRise = now;
  }
  lastEdgeMs = millis();
  edgeCount++;
}

// ---------------- OBD polling ----------------
// Boost-related PIDs more often; temps rarely.
// 0xFF = Ford Mode 22 transmission fluid temp (TFT) request, once per cycle.
static const uint8_t pollOrder[] = { 0x0B, 0x0C, 0x0B, 0x0C, 0x0B, 0x0C, 0x33, 0x0B, 0x0C, 0x0F, 0x0B, 0x0C, 0x05, 0xFF, 0x0B, 0x0C, 0x42, 0x0B, 0x0C, 0x68, 0xFB, 0x0B, 0x0C, 0xFA };
#define SLOT_TFT  0xFF
#define SLOT_SCAN 0xFE
#define SLOT_SUP  0xFD
#define SLOT_TCBP 0xFB          // Mode 22 0307: throttle-inlet boost, raw/64 kPa abs
#define SLOT_TDSD 0xFA          // Mode 22 0466: requested boost, raw/128 kPa abs
#define SLOT_M09  0xF9          // v0.7.7: Mode 09 vehicle information (tune ID)
static const int POLL_N = sizeof(pollOrder);

static bool canOk = false;
static int pollIdx = 0;
static bool waiting = false;
static uint8_t waitingPid = 0;
static uint32_t reqSentMs = 0, lastReqMs = 0, lastReplyMs = 0;
static uint32_t txCount = 0, rxReplies = 0, timeouts = 0, txFails = 0, otherFrames = 0;
static uint32_t seq = 0;
static uint32_t seqAtMs = 0;                       // v0.7.1: when seq last advanced
static uint32_t webReqs = 0, syncReqs = 0, syncAtMs = 0;  // v0.7.1: SYNC sends ?sel=
static uint32_t syncGapMax = 0, syncSlow = 0, replyMsMax = 0;  // v0.7.3: request timing

// v0.7.2: Wi-Fi station log (ring of 12). kind: 'J' joined, 'D' dropped, 'I' IP handed out.
struct WifiEv { uint32_t ms; char kind; uint8_t mac[3]; uint8_t ip; uint8_t reason; };  // v0.7.5: reason (drops; 0 = unknown)
static WifiEv wifiLog[12];
static volatile uint8_t wifiLogN = 0;
static volatile uint32_t wifiJoins = 0, wifiDrops = 0;
static void wifiNote(char kind, const uint8_t* mac, uint8_t ip, uint8_t reason = 0) {
  WifiEv& e = wifiLog[wifiLogN % 12];
  e.ms = millis(); e.kind = kind; e.ip = ip; e.reason = reason;
  if (mac) { e.mac[0] = mac[3]; e.mac[1] = mac[4]; e.mac[2] = mac[5]; } else { e.mac[0] = e.mac[1] = e.mac[2] = 0; }
  wifiLogN++;
}
// v0.7.6: devices that joined before (most recent first), saved in flash when a new one joins
static uint8_t knownMac[6][6];
static volatile uint8_t knownN = 0;
static volatile bool knownDirty = false;
static Preferences prefs;
static bool isKnown(const uint8_t* mac) {
  for (uint8_t i = 0; i < knownN; i++) if (memcmp(knownMac[i], mac, 6) == 0) return true;
  return false;
}
// Joins move a device to the front (most recent first), so the device left out longest drops
// off when a 7th joins. Only a NEW device is saved to flash (a re-join reorders in RAM only).
static void knownAdd(const uint8_t* mac) {             // runs in the Wi-Fi event task
  int at = -1;
  for (uint8_t i = 0; i < knownN; i++) if (memcmp(knownMac[i], mac, 6) == 0) { at = i; break; }
  uint8_t n = at >= 0 ? knownN : (knownN < 6 ? knownN + 1 : 6);
  int from = at >= 0 ? at : n - 1;
  for (int i = from; i > 0; i--) memcpy(knownMac[i], knownMac[i - 1], 6);
  memcpy(knownMac[0], mac, 6);
  knownN = n;
  if (at < 0) knownDirty = true;                       // saved from loop(), not from the event task
}
static void knownLoad() {
  uint8_t b[37] = {0};
  if (prefs.getBytes("known", b, sizeof(b)) == sizeof(b) && b[0] <= 6) {
    memcpy(knownMac, b + 1, 36);
    knownN = b[0];
  }
}
static void knownSave() {
  uint8_t b[37] = {0};
  b[0] = knownN;
  memcpy(b + 1, knownMac, 36);
  prefs.putBytes("known", b, sizeof(b));
}
// v0.7.4: devices searching for the AP (probe requests), up to 8, and when the AP came up
// v0.7.6: known = joined before; known devices are never pushed out of the table
struct ProbeDev { uint8_t mac[3]; uint32_t firstMs, lastMs, n; int8_t rssi; bool known; };
static ProbeDev probes[8];
static volatile uint8_t probeN = 0;
static volatile uint32_t probeOther = 0;           // probes from devices past the first 8
static volatile uint32_t apUpMs = 0;
static void probeNote(const uint8_t* mac, int rssi) {
  uint32_t now = millis();
  for (uint8_t i = 0; i < probeN; i++) {
    ProbeDev& d = probes[i];
    if (d.mac[0] == mac[3] && d.mac[1] == mac[4] && d.mac[2] == mac[5]) {
      d.lastMs = now; d.n++; if (rssi > d.rssi) d.rssi = rssi;
      if (!d.known) d.known = isKnown(mac);
      return;
    }
  }
  bool known = isKnown(mac);
  uint8_t slot = probeN;
  if (probeN >= 8) {
    // full (busy parking lot): reuse the unknown entry seen least; known devices are never replaced
    int s = -1;
    for (uint8_t i = 0; i < 8; i++) {
      if (probes[i].known) continue;
      if (s < 0 || probes[i].n < probes[s].n || (probes[i].n == probes[s].n && probes[i].lastMs < probes[s].lastMs)) s = i;
    }
    probeOther++;
    if (s < 0) return;                               // all 8 are known devices
    if (!known && probes[s].n > 3) return;           // all regulars: keep them (a known device always gets in)
    slot = (uint8_t)s;
  }
  ProbeDev& d = probes[slot];
  d.mac[0] = mac[3]; d.mac[1] = mac[4]; d.mac[2] = mac[5];
  d.firstMs = d.lastMs = now; d.n = 1; d.rssi = rssi; d.known = known;
  if (probeN < 8) probeN++;
}
static void onWifi(WiFiEvent_t ev, WiFiEventInfo_t info) {
  if (ev == ARDUINO_EVENT_WIFI_AP_STACONNECTED) {
    wifiJoins++; wifiNote('J', info.wifi_ap_staconnected.mac, 0);
    knownAdd(info.wifi_ap_staconnected.mac);           // v0.7.6
  }
  else if (ev == ARDUINO_EVENT_WIFI_AP_STADISCONNECTED) {
    uint8_t why = 0;
#if defined(ESP_IDF_VERSION) && ESP_IDF_VERSION >= ESP_IDF_VERSION_VAL(5, 1, 1)
    why = info.wifi_ap_stadisconnected.reason;                 // v0.7.5: 802.11 reason code
#endif
    wifiDrops++; wifiNote('D', info.wifi_ap_stadisconnected.mac, 0, why);
  }
  else if (ev == ARDUINO_EVENT_WIFI_AP_PROBEREQRECVED) probeNote(info.wifi_ap_probereqrecved.mac, info.wifi_ap_probereqrecved.rssi);
  else if (ev == ARDUINO_EVENT_WIFI_AP_START) { if (!apUpMs) apUpMs = millis(); }
  else if (ev == ARDUINO_EVENT_WIFI_AP_STAIPASSIGNED) {
    uint32_t a = info.wifi_ap_staipassigned.ip.addr;          // network order: last octet is the top byte
    wifiNote('I', nullptr, (uint8_t)(a >> 24));
  }
}
static String wifiLogJson(uint32_t now) {
  String s = "[";
  uint8_t n = wifiLogN, cnt = n < 12 ? n : 12;
  for (uint8_t k = 0; k < cnt; k++) {
    const WifiEv& e = wifiLog[(n - cnt + k) % 12];
    char b[64];
    if (e.kind == 'I') snprintf(b, sizeof(b), "%s\"%lus IP .%u\"", k ? "," : "", (unsigned long)((now - e.ms) / 1000), e.ip);
    else if (e.kind == 'D' && e.reason) snprintf(b, sizeof(b), "%s\"%lus drop ..%02x:%02x:%02x r%u\"", k ? "," : "",
                  (unsigned long)((now - e.ms) / 1000), e.mac[0], e.mac[1], e.mac[2], e.reason);
    else snprintf(b, sizeof(b), "%s\"%lus %s ..%02x:%02x:%02x\"", k ? "," : "", (unsigned long)((now - e.ms) / 1000),
                  e.kind == 'J' ? "join" : "drop", e.mac[0], e.mac[1], e.mac[2]);
    s += b;
  }
  return s + "]";
}
// v0.7.5: stations connected right now, "..9f:b0:de -31dBm"
static String staNowJson() {
  wifi_sta_list_t l;
  if (esp_wifi_ap_get_sta_list(&l) != ESP_OK) return "[]";
  String s = "[";
  for (int i = 0; i < l.num; i++) {
    char b[40];
    snprintf(b, sizeof(b), "%s\"..%02x:%02x:%02x %ddBm\"", i ? "," : "", l.sta[i].mac[3], l.sta[i].mac[4], l.sta[i].mac[5], l.sta[i].rssi);
    s += b;
  }
  return s + "]";
}
// v0.7.4: "..aa:bb:cc 31-150s x40 -45dBm" = first and last probe as box uptime, count, best signal
// v0.7.6: "..aa:bb:cc*" = a device that joined before
static String probeJson() {
  String s = "[";
  uint8_t n = probeN;
  for (uint8_t i = 0; i < n; i++) {
    const ProbeDev& d = probes[i];
    char b[72];
    snprintf(b, sizeof(b), "%s\"..%02x:%02x:%02x%s %lu-%lus x%lu %ddBm\"", i ? "," : "", d.mac[0], d.mac[1], d.mac[2],
             d.known ? "*" : "", (unsigned long)(d.firstMs / 1000), (unsigned long)(d.lastMs / 1000), (unsigned long)d.n, (int)d.rssi);
    s += b;
  }
  if (probeOther) s += String(n ? "," : "") + "\"" + String(probeOther) + " others dropped\"";
  return s + "]";
}
// v0.7.6: remembered devices, most recent first
static String knownJson() {
  String s = "[";
  uint8_t n = knownN;
  for (uint8_t i = 0; i < n; i++) {
    char b[20];
    snprintf(b, sizeof(b), "%s\"..%02x:%02x:%02x\"", i ? "," : "", knownMac[i][3], knownMac[i][4], knownMac[i][5]);
    s += b;
  }
  return s + "]";
}

static float rpm = NAN, mapKpa = NAN, baroKpa = NAN, iatC = NAN, ectC = NAN, battV = NAN;
static uint32_t mapAtMs = 0, baroAtMs = 0, battAtMs = 0;
// PID 0x68: A = which sensors are present (bit0 = 1, bit1 = 2), B = sensor 1 - 40, C = sensor 2 - 40
static float iat68s1 = NAN, iat68s2 = NAN;
static uint8_t iat68A = 0, iat68B = 0, iat68C = 0;
static uint32_t iat68AtMs = 0;
static float tcbpKpa = NAN, tdsdKpa = NAN;
static uint32_t tcbpAtMs = 0, tdsdAtMs = 0;

// ---- Mode 01 supported-PID discovery (PIDs 0x00, 0x20, ... 0xC0) ----
static uint32_t supMask[7] = {0};
static int supIdx = 0;              // next block to ask for
static bool supDone = false;
static int supTries = 0;

// ---- Mode 22 identifier scanner (read-only) ----
struct ScanHit { uint16_t did; uint8_t len; uint8_t b[5]; bool multi; };
#define SCAN_MAX_HITS 160
static ScanHit scanHits[SCAN_MAX_HITS];
static int scanHitN = 0;
static bool scanActive = false;
static uint32_t scanStart = 0, scanEnd = 0, scanCur = 0;
static uint16_t scanDid = 0;
static uint32_t scanNeg = 0, scanTo = 0;
static bool scanTurn = false;       // alternate scan/watch requests with normal polling

// ---- Watch: poll a short list of Mode 22 identifiers repeatedly ----
#define SLOT_WATCH 0xFC
#define WATCH_MAX 8
struct WatchEnt { uint16_t did; uint8_t b[8]; uint8_t n; uint32_t at, cnt, neg; int32_t vmin, vmax; };
static WatchEnt watchList[WATCH_MAX];
static int watchN = 0, watchIdx = 0;
static bool watchActive = false;
static uint16_t watchDid = 0;
static uint32_t watchStartMs = 0;
static float wMapMin = NAN, wMapMax = NAN, wRpmMax = NAN;

// ---- ISO-TP receive (multi-frame replies) ----
static uint8_t tpBuf[128];                          // v0.7.7: was 64 (Mode 09 04 can be long)
static int tpLen = 0, tpGot = 0;
static uint32_t tpId = 0;
static uint8_t tpNextSn = 0;

// ---- Transmission fluid temp: Ford Mode 22, DID 0x1E1C ----
// Probe order: PCM (0x7E0, replies 0x7E8), then TCM (0x7E1, replies 0x7E9).
// Scaling assumed raw/16 = deg C; check against FORScan's TFT and adjust TFT_DIV.
#define TFT_DID_HI 0x1E
#define TFT_DID_LO 0x1C
#define TFT_DIV 16.0f
static const uint32_t tftTargets[] = { 0x7E0, 0x7E1 };   // v0.6: PCM first (no TCM on this truck)
static int tftIdx = 0;              // index into tftTargets; 2 = gave up
static bool tftFound = false;
static int tftFails = 0;
static uint32_t tftGaveUpMs = 0;
static float tftC = NAN;
static uint32_t tftRaw = 0, tftAtMs = 0;
static uint8_t tftLastNrc = 0;

void tftFail(uint8_t nrc) {
  if (nrc) tftLastNrc = nrc;
  if (tftFound) return;             // once found, ignore occasional misses
  if (++tftFails >= 3) {
    tftFails = 0;
    tftIdx++;
    if (tftIdx >= 2) tftGaveUpMs = millis();
  }
}

// ---------------- v0.7.7: Mode 09 tune ID ----------------
// Steps: 0x00 (supported), 0x02 VIN, 0x04 calibration ID, 0x06 CVN. Each step
// ends as "ok", "no" (not in the 09 00 list), "neg XX" (PCM refused) or "timeout".
static const uint8_t m9Pids[4] = { 0x00, 0x02, 0x04, 0x06 };
static int m9Step = 0;               // next step; 4 = finished
static int m9Tries = 0;
static uint32_t m9Sup = 0;           // 09 00 bitmask (bit 31 = PID 01)
static bool m9SupOk = false;
static char m9Vin[18] = "";
static char m9Cal[4][17];            // up to 4 calibration IDs
static uint8_t m9CalN = 0;
static uint32_t m9Cvn[4];
static uint8_t m9CvnN = 0;
static String m9Res[4];              // result per step
static String m9Raw[4];              // reply bytes as hex (after 49 PID)
static uint32_t m9DoneMs = 0;
static uint32_t m9QuietMs = 0;       // when the PCM went quiet (0 = answering)
static bool m9Turn = false;
static void m9Reset() {
  m9Step = 0; m9Tries = 0; m9Sup = 0; m9SupOk = false; m9Vin[0] = 0; m9CalN = 0; m9CvnN = 0; m9DoneMs = 0;
  for (int i = 0; i < 4; i++) { m9Res[i] = ""; m9Raw[i] = ""; }
}
static bool m9Supported(uint8_t pid) { return pid == 0 || !m9SupOk || (m9Sup & (0x80000000UL >> (pid - 1))); }   // 09 00 failed: try anyway
static String m9Hex(const uint8_t* d, int n) {
  String s; char b[3];
  for (int i = 0; i < n; i++) { snprintf(b, sizeof(b), "%02X", d[i]); s += b; }
  return s;
}
static void m9Text(char* out, const uint8_t* d, int n) {   // printable ASCII, trailing 00/spaces dropped
  int k = 0;
  for (int i = 0; i < n; i++) out[k++] = (d[i] >= 0x20 && d[i] < 0x7F) ? (char)d[i] : (d[i] == 0 ? ' ' : '.');
  while (k > 0 && out[k - 1] == ' ') k--;
  out[k] = 0;
}
static void m9Next(const char* res) {
  m9Res[m9Step] = res;
  m9Step++; m9Tries = 0;
  while (m9Step < 4 && !m9Supported(m9Pids[m9Step])) { m9Res[m9Step] = "no"; m9Step++; }
  if (m9Step >= 4) m9DoneMs = millis();
}
static void m9Reply(const uint8_t* p, int n) {             // p[0] = 0x49, p[1] = PID
  if (m9Step >= 4 || p[1] != m9Pids[m9Step]) return;
  const uint8_t* d = p + 2; int dn = n - 2;
  m9Raw[m9Step] = m9Hex(d, dn);
  switch (p[1]) {
    case 0x00:
      if (dn >= 4) { m9Sup = ((uint32_t)d[0] << 24) | ((uint32_t)d[1] << 16) | ((uint32_t)d[2] << 8) | d[3]; m9SupOk = true; }
      break;
    case 0x02: {                                           // 01 + 17 chars (count byte on CAN)
      const uint8_t* v = dn >= 18 ? d + dn - 17 : d;
      m9Text(m9Vin, v, dn >= 17 ? 17 : dn);
      break;
    }
    case 0x04: {                                           // N + 16 bytes each
      int cnt = dn > 0 ? d[0] : 0;
      m9CalN = 0;
      for (int i = 0; i < cnt && m9CalN < 4 && 1 + 16 * (i + 1) <= dn; i++) m9Text(m9Cal[m9CalN++], d + 1 + 16 * i, 16);
      break;
    }
    case 0x06: {                                           // N + 4 bytes each
      int cnt = dn > 0 ? d[0] : 0;
      m9CvnN = 0;
      for (int i = 0; i < cnt && m9CvnN < 4 && 1 + 4 * (i + 1) <= dn; i++) {
        const uint8_t* c = d + 1 + 4 * i;
        m9Cvn[m9CvnN++] = ((uint32_t)c[0] << 24) | ((uint32_t)c[1] << 16) | ((uint32_t)c[2] << 8) | c[3];
      }
      break;
    }
  }
  m9Next("ok");
}
void sendM09() {
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x02; m.data[1] = 0x09; m.data[2] = m9Pids[m9Step];
  m9Tries++;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++; waiting = true; waitingPid = SLOT_M09; reqSentMs = lastReqMs = millis();
  } else { txFails++; lastReqMs = millis(); }
}
static String m9Json() {
  String j = "{\"state\":\"" + String(m9Step >= 4 ? "done" : (m9Step == 0 && m9Tries == 0 ? "waiting for PCM" : "reading")) + "\"";
  j += ",\"vin\":" + (m9Vin[0] ? "\"" + String(m9Vin) + "\"" : String("null"));
  j += ",\"cal_ids\":[";
  for (int i = 0; i < m9CalN; i++) j += String(i ? "," : "") + "\"" + String(m9Cal[i]) + "\"";
  j += "],\"cvns\":[";
  for (int i = 0; i < m9CvnN; i++) { char b[12]; snprintf(b, sizeof(b), "%s\"%08lX\"", i ? "," : "", (unsigned long)m9Cvn[i]); j += b; }
  j += "]";
  if (m9SupOk) { char b[12]; snprintf(b, sizeof(b), "\"%08lX\"", (unsigned long)m9Sup); j += ",\"sup_09\":" + String(b); }
  j += ",\"steps\":{";
  for (int i = 0; i < 4; i++) {
    char k[6]; snprintf(k, sizeof(k), "%02X", m9Pids[i]);
    j += String(i ? "," : "") + "\"" + k + "\":\"" + (m9Res[i].length() ? m9Res[i] : String("-")) +
         (m9Raw[i].length() ? " " + m9Raw[i] : String("")) + "\"";
  }
  return j + "}}";
}

bool startCan() {
  twai_general_config_t g = TWAI_GENERAL_CONFIG_DEFAULT(CAN1_TX_PIN, CAN1_RX_PIN, TWAI_MODE_NORMAL);
  g.rx_queue_len = 32;
  g.tx_queue_len = 4;
  twai_timing_config_t t = TWAI_TIMING_CONFIG_500KBITS();
  // Accept replies from 0x7E8 (PCM) and 0x7E9 (TCM): mask ignores the low ID bit.
  twai_filter_config_t f;
  f.acceptance_code = (uint32_t)PCM_RESP_ID << 21;
  f.acceptance_mask = ~((uint32_t)0x7FE << 21);
  f.single_filter = true;
  if (twai_driver_install(&g, &t, &f) != ESP_OK) return false;
  return twai_start() == ESP_OK;
}

void sendRequest(uint8_t pid) {
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x02;      // 2 bytes follow
  m.data[1] = 0x01;      // Mode 01: current data
  m.data[2] = pid;
  for (int i = 3; i < 8; i++) m.data[i] = 0x00;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++;
    waiting = true;
    waitingPid = pid;
    reqSentMs = lastReqMs = millis();
  } else {
    txFails++;
    lastReqMs = millis();
  }
}

void sendScan() {
  if (scanCur > scanEnd) { scanActive = false; return; }
  scanDid = (uint16_t)scanCur++;
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x03; m.data[1] = 0x22;
  m.data[2] = scanDid >> 8; m.data[3] = scanDid & 0xFF;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++; waiting = true; waitingPid = SLOT_SCAN; reqSentMs = lastReqMs = millis();
  } else { txFails++; lastReqMs = millis(); }
}

void sendWatch() {
  if (watchN == 0) { watchActive = false; return; }
  watchDid = watchList[watchIdx].did;
  watchIdx = (watchIdx + 1) % watchN;
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x03; m.data[1] = 0x22;
  m.data[2] = watchDid >> 8; m.data[3] = watchDid & 0xFF;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++; waiting = true; waitingPid = SLOT_WATCH; reqSentMs = lastReqMs = millis();
  } else { txFails++; lastReqMs = millis(); }
}

void sendM22(uint16_t did, uint8_t slot) {
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x03; m.data[1] = 0x22;
  m.data[2] = did >> 8; m.data[3] = did & 0xFF;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++; waiting = true; waitingPid = slot; reqSentMs = lastReqMs = millis();
  } else { txFails++; lastReqMs = millis(); }
}

void sendFlowControl(uint32_t replyId) {
  twai_message_t m = {};
  m.identifier = replyId - 8;          // 0x7E8 -> 0x7E0, 0x7E9 -> 0x7E1
  m.data_length_code = 8;
  m.data[0] = 0x30;                    // continue to send, no block limit
  m.data[1] = 0x00;                    // block size 0 = send everything
  m.data[2] = 0x00;                    // no minimum gap between frames
  twai_transmit(&m, pdMS_TO_TICKS(5));
}

void scanRecord(uint16_t did, const uint8_t* bytes, int n, int total, bool multi) {
  if (scanHitN >= SCAN_MAX_HITS) return;
  ScanHit& h = scanHits[scanHitN++];
  h.did = did; h.len = (uint8_t)(total > 255 ? 255 : total); h.multi = multi;
  for (int i = 0; i < 5; i++) h.b[i] = i < n ? bytes[i] : 0;
}

void sendSup() {
  twai_message_t m = {};
  m.identifier = PCM_REQ_ID;
  m.data_length_code = 8;
  m.data[0] = 0x02; m.data[1] = 0x01; m.data[2] = (uint8_t)(supIdx * 0x20);
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++; waiting = true; waitingPid = SLOT_SUP; reqSentMs = lastReqMs = millis();
  } else { txFails++; lastReqMs = millis(); }
}

void sendTft() {
  if (tftIdx >= 2) {                // gave up: retry the probe every 60 s
    if (millis() - tftGaveUpMs < 60000) return;
    tftIdx = 0; tftFails = 0;
  }
  twai_message_t m = {};
  m.identifier = tftTargets[tftIdx];
  m.data_length_code = 8;
  m.data[0] = 0x03;      // 3 bytes follow
  m.data[1] = 0x22;      // Mode 22: read data by identifier
  m.data[2] = TFT_DID_HI;
  m.data[3] = TFT_DID_LO;
  if (twai_transmit(&m, pdMS_TO_TICKS(5)) == ESP_OK) {
    txCount++;
    waiting = true;
    waitingPid = SLOT_TFT;
    reqSentMs = lastReqMs = millis();
  } else {
    txFails++;
    lastReqMs = millis();
  }
}

// Process one complete reply (single frame or reassembled multi-frame).
// p[0] = service byte (0x41 Mode 01 reply, 0x62 Mode 22 reply, 0x7F negative).
void handlePayload(uint32_t id, const uint8_t* p, int n) {
  uint32_t now = millis();
  if (n < 2) { otherFrames++; return; }

  // ---- Mode 22 positive reply: 62 DH DL data...
  if (p[0] == 0x62 && n >= 3) {
    uint16_t did = ((uint16_t)p[1] << 8) | p[2];
    const uint8_t* d = p + 3;
    int dn = n - 3;
    bool matched = false;
    if (did == (((uint16_t)TFT_DID_HI << 8) | TFT_DID_LO) && dn >= 2) {
      tftRaw = ((uint32_t)d[0] << 8) | d[1];
      tftC = tftRaw / TFT_DIV;
      tftAtMs = now; tftFound = true; tftFails = 0;
      if (waitingPid == SLOT_TFT) matched = true;
    }
    if (did == 0x0307 && dn >= 2) {
      tcbpKpa = (((uint32_t)d[0] << 8) | d[1]) / 64.0f; tcbpAtMs = now;
      if (waitingPid == SLOT_TCBP) matched = true;
    }
    if (did == 0x0466 && dn >= 2) {
      tdsdKpa = (((uint32_t)d[0] << 8) | d[1]) / 128.0f; tdsdAtMs = now;
      if (waitingPid == SLOT_TDSD) matched = true;
    }
    if (waitingPid == SLOT_SCAN && did == scanDid) {
      scanRecord(did, d, dn > 4 ? 4 : dn, dn, n > 7);
      matched = true;
    }
    if (waitingPid == SLOT_WATCH && did == watchDid) {
      for (int i = 0; i < watchN; i++) if (watchList[i].did == did) {
        WatchEnt& w = watchList[i];
        w.n = dn > 8 ? 8 : dn;
        for (int k = 0; k < 8; k++) w.b[k] = k < dn ? d[k] : 0;
        int32_t v = dn >= 2 ? (((int32_t)d[0] << 8) | d[1]) : (dn == 1 ? d[0] : 0);
        if (w.cnt == 0 || v < w.vmin) w.vmin = v;
        if (w.cnt == 0 || v > w.vmax) w.vmax = v;
        w.cnt++; w.at = now;
      }
      matched = true;
    }
    rxReplies++; lastReplyMs = now;
    if (matched) waiting = false;
    return;
  }

  // ---- v0.7.7: Mode 09 positive reply: 49 PID data...
  if (p[0] == 0x49 && n >= 2) {
    rxReplies++; lastReplyMs = now;
    if (waitingPid == SLOT_M09) { m9Reply(p, n); waiting = false; }
    return;
  }

  // ---- Negative reply: 7F <service> <code>
  if (p[0] == 0x7F && n >= 3) {
    lastReplyMs = now;
    if (p[2] == 0x78) { reqSentMs = now; return; }   // "still working": wait longer
    if (p[1] == 0x09 && waitingPid == SLOT_M09) {       // v0.7.7: PCM refused this Mode 09 item
      char b[8]; snprintf(b, sizeof(b), "neg %02X", p[2]);
      waiting = false;
      if (m9Step < 4) m9Next(b);
      return;
    }
    if (p[1] == 0x22) {
      if (waitingPid == SLOT_TFT) { waiting = false; tftFail(p[2]); }
      else if (waitingPid == SLOT_SCAN) { waiting = false; scanNeg++; }
      else if (waitingPid == SLOT_TCBP || waitingPid == SLOT_TDSD) { waiting = false; }
      else if (waitingPid == SLOT_WATCH) {
        for (int i = 0; i < watchN; i++) if (watchList[i].did == watchDid) watchList[i].neg++;
        waiting = false;
      }
    } else if (p[1] == 0x01) {
      waiting = false;
    }
    return;
  }

  // ---- Mode 01 positive reply from the PCM: 41 PID A B C D ...
  if (p[0] != 0x41 || id != PCM_RESP_ID) { otherFrames++; return; }
  uint8_t pid = p[1];
  uint8_t A = n > 2 ? p[2] : 0, B = n > 3 ? p[3] : 0, C = n > 4 ? p[4] : 0, D = n > 5 ? p[5] : 0;

  if (waitingPid == SLOT_SUP && (pid % 0x20) == 0 && pid <= 0xC0) {
    int blk = pid / 0x20;
    supMask[blk] = ((uint32_t)A << 24) | ((uint32_t)B << 16) | ((uint32_t)C << 8) | D;
    supIdx = blk + 1;
    if (!(supMask[blk] & 1) || supIdx >= 7) supDone = true;   // bit 0 = next block exists
    rxReplies++; lastReplyMs = now; waiting = false;
    return;
  }
  switch (pid) {
    case 0x42: battV = ((A * 256.0f) + B) / 1000.0f; battAtMs = now; break;
    case 0x68:
      iat68A = A; iat68B = B; iat68C = C;
      iat68s1 = (A & 0x01) ? B - 40.0f : NAN;
      iat68s2 = (A & 0x02) ? C - 40.0f : NAN;
      iat68AtMs = now;
      break;
    case 0x0C: rpm = ((A * 256.0f) + B) / 4.0f;
      if (watchActive && (isnan(wRpmMax) || rpm > wRpmMax)) wRpmMax = rpm;
      break;
    case 0x0B: mapKpa = A; mapAtMs = now;
      if (watchActive) {
        if (isnan(wMapMin) || mapKpa < wMapMin) wMapMin = mapKpa;
        if (isnan(wMapMax) || mapKpa > wMapMax) wMapMax = mapKpa;
      }
      break;
    case 0x33: baroKpa = A; baroAtMs = now; break;
    case 0x0F: iatC = A - 40.0f; break;
    case 0x05: ectC = A - 40.0f; break;
    default: otherFrames++; return;
  }
  rxReplies++;
  lastReplyMs = now;
  if (pid == waitingPid) waiting = false;
  if (pid == 0x0B) { seq++; seqAtMs = millis(); }
}

// ISO-TP framing: single frame, first frame (+ flow control), consecutive frames.
void handleFrame(const twai_message_t& m) {
  if ((m.identifier != 0x7E8 && m.identifier != 0x7E9) || m.data_length_code < 2) { otherFrames++; return; }
  uint8_t pci = m.data[0] >> 4;
  if (pci == 0) {                                   // single frame
    int n = m.data[0] & 0x0F;
    if (n < 1 || n > 7) { otherFrames++; return; }
    handlePayload(m.identifier, &m.data[1], n);
  } else if (pci == 1) {                            // first frame
    tpLen = ((m.data[0] & 0x0F) << 8) | m.data[1];
    tpId = m.identifier;
    tpGot = 0;
    for (int i = 2; i < 8 && tpGot < (int)sizeof(tpBuf); i++) tpBuf[tpGot++] = m.data[i];
    tpNextSn = 1;
    sendFlowControl(m.identifier);
    reqSentMs = millis();                           // give the rest time to arrive
  } else if (pci == 2) {                            // consecutive frame
    if (tpLen == 0 || m.identifier != tpId) { otherFrames++; return; }
    if ((m.data[0] & 0x0F) != (tpNextSn & 0x0F)) { tpLen = 0; otherFrames++; return; }
    tpNextSn++;
    int need = tpLen - 6 - 7 * (tpNextSn - 2);     // bytes still expected before this frame
    for (int i = 1; i < 8 && need > 0; i++, need--) {
      if (tpGot < (int)sizeof(tpBuf)) tpBuf[tpGot++] = m.data[i];
    }
    int received = 6 + 7 * (tpNextSn - 1);
    if (received >= tpLen) {
      handlePayload(tpId, tpBuf, tpLen < (int)sizeof(tpBuf) ? tpLen : (int)sizeof(tpBuf));
      tpLen = 0;
    }
  } else {
    otherFrames++;                                  // flow control from someone else, ignore
  }
}

void pollCan() {
  twai_message_t m;
  while (twai_receive(&m, 0) == ESP_OK) handleFrame(m);

  // Recover from bus-off if it ever happens.
  twai_status_info_t s;
  if (twai_get_status_info(&s) == ESP_OK) {
    if (s.state == TWAI_STATE_BUS_OFF) { twai_initiate_recovery(); return; }
    if (s.state == TWAI_STATE_STOPPED) { twai_start(); return; }
  }

  uint32_t now = millis();
  uint32_t limit = (waitingPid == SLOT_TFT || waitingPid == SLOT_SCAN || waitingPid == SLOT_SUP ||
                    waitingPid == SLOT_WATCH || waitingPid == SLOT_TCBP || waitingPid == SLOT_TDSD ||
                    waitingPid == 0x68) ? 150u : (waitingPid == SLOT_M09 ? 300u : 60u);
  if (waiting && now - reqSentMs > limit) {
    waiting = false; timeouts++;
    if (waitingPid == SLOT_TFT) tftFail(0);
    else if (waitingPid == SLOT_SCAN) scanTo++;
    else if (waitingPid == SLOT_SUP && ++supTries >= 3) supDone = true;
    else if (waitingPid == SLOT_M09 && m9Step < 4 && m9Tries >= 3) m9Next("timeout");
    tpLen = 0;                                      // drop any half-received reply
  }
  if (waiting) return;

  // PCM quiet for 3 s (key off): back off to one request every 2 s.
  bool pcmAlive = lastReplyMs && (now - lastReplyMs < 3000);
  uint32_t gap = pcmAlive ? 40 : 2000;   // v0.2.1: ~20 requests/s (v0.2 ran ~95/s)
  if (now - lastReqMs < gap) return;

  // v0.7.7: a new start = the PCM answers again after 10 s+ of silence (key off); read the tune ID
  // again then. Tune requests alternate with normal polling, so the gauges keep updating and a PCM
  // that ignores Mode 09 can't make the box think it went quiet.
  if (!pcmAlive) { if (!m9QuietMs) m9QuietMs = lastReplyMs ? lastReplyMs : 1; }   // silence starts at its last answer
  else { if (m9QuietMs && now - m9QuietMs > 10000) m9Reset(); m9QuietMs = 0; }
  if (pcmAlive && m9Step < 4) { m9Turn = !m9Turn; if (m9Turn) { sendM09(); return; } }
  if (pcmAlive && !supDone) { sendSup(); return; }
  if (pcmAlive && (scanActive || watchActive)) {
    scanTurn = !scanTurn;
    if (scanTurn) { if (scanActive) sendScan(); else sendWatch(); return; }
  }
  uint8_t slot = pollOrder[pollIdx];
  pollIdx = (pollIdx + 1) % POLL_N;
  if (slot == SLOT_TFT) {
    if (pcmAlive) sendTft();        // only probe while the truck is awake
  } else if (slot == SLOT_TCBP) {
    if (pcmAlive) sendM22(0x0307, SLOT_TCBP);
  } else if (slot == SLOT_TDSD) {
    if (pcmAlive) sendM22(0x0466, SLOT_TDSD);
  } else {
    sendRequest(slot);
  }
}

// ---------------- JSON ----------------
static String num(float v, int d) { return isnan(v) ? String("null") : String(v, d); }

// v0.7: smoothed fuel temperature (exponential average, ~2 s), NAN until valid
static float fuelC = NAN;
static uint32_t fuelAtMs = 0;

String jsonData(bool slim = false, const String& sel = String()) {
  noInterrupts();
  uint32_t p = periodUs, lo = lowUs, hi = highUs, age = millis() - lastEdgeMs, edges = edgeCount;
  interrupts();
  uint32_t now = millis();

  bool flexLive = edges > 2 && age < 500 && p > 0;
  float eth = NAN, tLow = NAN, tHigh = NAN, hz = NAN;
  if (flexLive) {
    hz = 1e6f / p;
    eth = constrain(hz - 50.0f, 0.0f, 100.0f);
    tLow  = -40.0f + (lo / 1000.0f - 1.0f) * (165.0f / 4.0f);
    tHigh = -40.0f + (hi / 1000.0f - 1.0f) * (165.0f / 4.0f);
    // Continental/GM sensor: low pulse 1-5 ms maps to -40..125 C. Outside that = bad reading.
    if (lo >= 900 && lo <= 5100) {
      float tc = constrain(tLow, -40.0f, 125.0f);
      fuelC = isnan(fuelC) || now - fuelAtMs > 3000 ? tc : fuelC + 0.1f * (tc - fuelC);
      fuelAtMs = now;
    }
  }
  bool fuelFresh = !isnan(fuelC) && now - fuelAtMs < 3000;

  bool mapFresh = !isnan(mapKpa) && now - mapAtMs < 1500;
  float boostPsi = NAN;
  if (mapFresh && !isnan(baroKpa)) boostPsi = (mapKpa - baroKpa) * 0.145038f;

  String j;
  j.reserve(3200);                                  // v0.7.1: one allocation, less heap churn (v0.8: + GPS)
  j += "{";
  // SYNC status-bar fields
  j += "\"seq\":" + String(seq);
  j += ",\"boost\":" + num(boostPsi, 1);
  j += ",\"eth\":" + (flexLive ? String((int)roundf(eth)) : String("null"));
  // Native keys for the SYNC gauges mod (v0.12): boost_kpa is gauge pressure in kPa.
  if (!isnan(boostPsi)) j += ",\"boost_kpa\":" + String(mapKpa - baroKpa, 0);
  if (flexLive) j += ",\"eth_pct\":" + String((int)roundf(eth));
  if (fuelFresh) j += ",\"fuel_c\":" + String(fuelC, 0);
  if (!isnan(ectC) && now - lastReplyMs < 3000) j += ",\"ect_c\":" + String(ectC, 0);
  if (!isnan(tftC) && now - tftAtMs < 5000) j += ",\"tft_c\":" + String(tftC, 0);
  if (!isnan(battV) && now - battAtMs < 5000) j += ",\"batt_v\":" + String(battV, 1);
  if (!isnan(iat68s2) && now - iat68AtMs < 5000) j += ",\"iat2_c\":" + String(iat68s2, 0);
  j += gpsSlimJson(sel);                            // v0.8: GPS keys SYNC named in ?sel=
  if (slim) return j + "}";                         // v0.7.3: SYNC only needs the values above
  // Detail
  j += ",\"uptime_s\":" + String(now / 1000);
  j += ",\"sys\":{\"sync_reqs\":" + String(syncReqs) +
       ",\"sync_ago_s\":" + (syncAtMs ? String((now - syncAtMs) / 1000.0f, 1) : String("null")) +
       ",\"web_reqs\":" + String(webReqs) +
       ",\"stations\":" + String(WiFi.softAPgetStationNum()) +
       ",\"seq_age_s\":" + (seqAtMs ? String((now - seqAtMs) / 1000.0f, 1) : String("null")) +
       ",\"heap\":" + String(ESP.getFreeHeap()) + ",\"min_heap\":" + String(ESP.getMinFreeHeap()) +
       ",\"reset\":" + String((int)esp_reset_reason()) +
       ",\"sync_gap_max_s\":" + String(syncGapMax / 1000.0f, 1) + ",\"sync_slow\":" + String(syncSlow) +
       ",\"reply_ms_max\":" + String(replyMsMax) +
       ",\"wifi_joins\":" + String(wifiJoins) + ",\"wifi_drops\":" + String(wifiDrops) +
       ",\"wifi_log\":" + wifiLogJson(now) + ",\"wifi_now\":" + staNowJson() +
       ",\"ap_up_s\":" + (apUpMs ? String(apUpMs / 1000.0f, 1) : String("null")) +
       ",\"wifi_probes\":" + probeJson() + ",\"wifi_known\":" + knownJson() + "}";
  j += ",\"obd\":{\"pcm_alive\":" + String((lastReplyMs && now - lastReplyMs < 3000) ? "true" : "false") +
       ",\"rpm\":" + num(rpm, 0) + ",\"map_kpa\":" + num(mapKpa, 0) + ",\"baro_kpa\":" + num(baroKpa, 0) +
       ",\"iat_c\":" + num(iatC, 0) + ",\"ect_c\":" + num(ectC, 0) +
       ",\"tft_c\":" + num(tftC, 1) + ",\"tft_raw\":" + String(tftRaw) +
       ",\"tft_src\":\"" + String(tftFound ? (tftIdx == 0 ? "PCM 7E0" : "TCM 7E1") : (tftIdx >= 2 ? "none" : "probing")) + "\"" +
       ",\"tft_nrc\":" + String(tftLastNrc) + ",\"batt_v\":" + num(battV, 2) +
       ",\"iat68\":{\"sensors\":" + String(iat68A) + ",\"s1_c\":" + num(iat68s1, 0) +
       ",\"s2_c\":" + num(iat68s2, 0) + "}" +
       ",\"tcbp_kpa\":" + num((!isnan(tcbpKpa) && now - tcbpAtMs < 5000) ? tcbpKpa : NAN, 1) +
       ",\"tcbp_psi\":" + num((!isnan(tcbpKpa) && !isnan(baroKpa) && now - tcbpAtMs < 5000) ? (tcbpKpa - baroKpa) * 0.145038f : NAN, 1) +
       ",\"boost_req_kpa\":" + num((!isnan(tdsdKpa) && now - tdsdAtMs < 5000) ? tdsdKpa : NAN, 1) +
       ",\"boost_req_psi\":" + num((!isnan(tdsdKpa) && !isnan(baroKpa) && now - tdsdAtMs < 5000) ? (tdsdKpa - baroKpa) * 0.145038f : NAN, 1) + "}";
  j += ",\"pcm_id\":" + m9Json();                  // v0.7.7
  // Mode 01 PIDs the PCM says it supports
  j += ",\"supported_01\":";
  if (!supDone) j += "\"discovering\"";
  else {
    j += "[";
    bool first = true;
    for (int blk = 0; blk < 7; blk++)
      for (int bit = 0; bit < 32; bit++)
        if (supMask[blk] & (0x80000000UL >> bit)) {
          char b[8]; snprintf(b, sizeof(b), "%s\"%02X\"", first ? "" : ",", blk * 0x20 + bit + 1);
          j += b; first = false;
        }
    j += "]";
  }
  if (flexLive) {
    j += ",\"flex\":{\"live\":true,\"hz\":" + String(hz, 1) + ",\"ethanol_pct\":" + String(eth, 1) +
         ",\"fuel_c\":" + num(fuelFresh ? fuelC : NAN, 1) + ",\"fuel_c_now\":" + String(tLow, 1) +
         ",\"low_us\":" + String(lo) + ",\"high_us\":" + String(hi) + "}";
  } else {
    j += ",\"flex\":{\"live\":false}";
  }
  twai_status_info_t s = {};
  if (canOk) twai_get_status_info(&s);
  j += ",\"can\":{\"ok\":" + String(canOk ? "true" : "false") + ",\"mode\":\"normal (OBD polling)\"" +
       ",\"requests\":" + String(txCount) + ",\"replies\":" + String(rxReplies) +
       ",\"timeouts\":" + String(timeouts) + ",\"tx_fails\":" + String(txFails) +
       ",\"other_frames\":" + String(otherFrames) +
       ",\"tx_err\":" + String(s.tx_error_counter) + ",\"rx_err\":" + String(s.rx_error_counter) +
       ",\"bus_err\":" + String(s.bus_error_count) + "}";
  j += gpsDetailJson();                             // v0.8
  j += "}";
  return j;
}

String scanJson() {
  String j = "{\"active\":" + String(scanActive ? "true" : "false");
  char b[64];
  snprintf(b, sizeof(b), ",\"start\":\"%04lX\",\"end\":\"%04lX\",\"next\":\"%04lX\"",
           (unsigned long)scanStart, (unsigned long)scanEnd, (unsigned long)scanCur);
  j += b;
  j += ",\"negative\":" + String(scanNeg) + ",\"timeouts\":" + String(scanTo) + ",\"hits\":[";
  for (int i = 0; i < scanHitN; i++) {
    const ScanHit& h = scanHits[i];
    snprintf(b, sizeof(b), "%s{\"did\":\"%04X\",\"len\":%u,\"data\":\"%02X%02X%02X%02X%s\"}",
             i ? "," : "", h.did, h.len, h.b[0], h.b[1], h.b[2], h.b[3], h.multi ? "+" : "");
    j += b;
  }
  j += "]}";
  return j;
}

void handleScanStart() {
  if (!server.hasArg("start") || !server.hasArg("end")) {
    server.send(400, "text/plain", "use /scan?start=F400&end=F4FF (hex, max 1024 identifiers)");
    return;
  }
  uint32_t a = strtoul(server.arg("start").c_str(), nullptr, 16);
  uint32_t e = strtoul(server.arg("end").c_str(), nullptr, 16);
  if (e < a || e > 0xFFFF || e - a > 1023) {
    server.send(400, "text/plain", "bad range (hex, end >= start, at most 1024 identifiers)");
    return;
  }
  scanStart = scanCur = a; scanEnd = e; scanHitN = 0; scanNeg = 0; scanTo = 0; scanActive = true;
  watchActive = false;
  server.sendHeader("Location", "/scan.json");
  server.send(302, "text/plain", "scanning");
}

String watchJson() {
  uint32_t now = millis();
  char b[200];
  String j = "{\"active\":" + String(watchActive ? "true" : "false") +
             ",\"seconds\":" + String((now - watchStartMs) / 1000) +
             ",\"map_kpa_min\":" + num(wMapMin, 0) + ",\"map_kpa_max\":" + num(wMapMax, 0) +
             ",\"rpm_max\":" + num(wRpmMax, 0) + ",\"map_kpa_now\":" + num(mapKpa, 0) +
             ",\"ids\":[";
  for (int i = 0; i < watchN; i++) {
    const WatchEnt& w = watchList[i];
    snprintf(b, sizeof(b), "%s{\"did\":\"%04X\",\"n\":%u,\"hex\":\"%02X%02X%02X%02X%02X%02X%02X%02X\","
             "\"v\":%ld,\"min\":%ld,\"max\":%ld,\"count\":%lu,\"neg\":%lu}",
             i ? "," : "", w.did, w.n, w.b[0], w.b[1], w.b[2], w.b[3], w.b[4], w.b[5], w.b[6], w.b[7],
             (long)(w.n >= 2 ? (((int32_t)w.b[0] << 8) | w.b[1]) : w.b[0]), (long)w.vmin, (long)w.vmax,
             (unsigned long)w.cnt, (unsigned long)w.neg);
    j += b;
  }
  j += "]}";
  return j;
}

void handleWatchStart() {
  if (server.hasArg("stop")) { watchActive = false; server.send(200, "text/plain", "watch stopped"); return; }
  if (!server.hasArg("ids")) { server.send(400, "text/plain", "use /watch?ids=0307,0466 (hex, up to 8)"); return; }
  String ids = server.arg("ids");
  watchN = 0;
  const char* c = ids.c_str();
  while (*c && watchN < WATCH_MAX) {
    char* end;
    unsigned long v = strtoul(c, &end, 16);
    if (end == c) break;
    if (v <= 0xFFFF) { WatchEnt& w = watchList[watchN++]; memset(&w, 0, sizeof(w)); w.did = (uint16_t)v; }
    c = end;
    while (*c == ',' || *c == ' ') c++;
  }
  if (watchN == 0) { server.send(400, "text/plain", "no valid ids"); return; }
  watchIdx = 0; watchStartMs = millis(); wMapMin = wMapMax = wRpmMax = NAN;
  scanActive = false; watchActive = true;
  server.sendHeader("Location", "/watch.json");
  server.send(302, "text/plain", "watching");
}

const char PAGE[] PROGMEM = R"HTML(<!doctype html><html><head><meta name=viewport content="width=device-width,initial-scale=1">
<title>ST Gauge</title><style>body{font-family:sans-serif;background:#111;color:#eee;margin:16px}
.row{display:flex;gap:24px;flex-wrap:wrap}.big{font-size:52px;font-weight:700}.mid{font-size:28px;font-weight:700}.lbl{color:#999}
pre{background:#222;padding:8px;white-space:pre-wrap;font-size:12px}td{padding:2px 8px;border-bottom:1px solid #333}</style></head><body>
<div class=row><div><div class=lbl>Boost</div><div class=big id=b>--</div></div>
<div><div class=lbl>Ethanol</div><div class=big id=e>--</div></div>
<div><div class=lbl>RPM</div><div class=big id=r>--</div></div></div>
<div class=row><div><div class=lbl>Trans</div><div class=mid id=t>--</div></div>
<div><div class=lbl>Charge air</div><div class=mid id=i>--</div></div>
<div><div class=lbl>Coolant</div><div class=mid id=k>--</div></div>
<div><div class=lbl>Fuel</div><div class=mid id=f>--</div></div>
<div><div class=lbl>Battery</div><div class=mid id=v>--</div></div>
<div><div class=lbl>Boost before throttle / requested</div><div class=mid id=q>--</div></div></div>
<div class=lbl>PCM</div><div id=p>--</div>
<div class=row><div><div class=lbl>GPS speed</div><div class=big id=gs>--</div></div>
<div><div class=lbl>Timer</div><div class=big id=pt>--</div></div>
<div><div class=lbl>Last 0-60 / 1/4 mile (1 ft rollout)</div><div class=mid id=pl>--</div></div></div>
<div class=lbl>GPS</div><div id=gq>--</div>
<div class=lbl>Runs (<a style="color:#8cf" href=/perf>/perf</a> &middot; <a style="color:#8cf" href="#" onclick="if(confirm('Clear all saved runs?'))fetch('/perf?clear=1').then(r);return false">clear</a>)</div><div id=runs style="font-size:13px">--</div>
<div class=lbl>CAN</div><div id=c>--</div>
<div class=lbl>Link</div><div id=l>--</div><pre id=raw></pre>
<script>async function u(){try{const d=await (await fetch('/data.json')).json();
document.getElementById('b').textContent=d.boost===null?'--':(d.boost>=0?'+':'')+d.boost.toFixed(1)+' psi';
document.getElementById('e').textContent=d.eth===null?'no signal':'E'+d.eth;
document.getElementById('r').textContent=d.obd.rpm===null?'--':Math.round(d.obd.rpm);
const F=c=>c===null||c===undefined?'--':Math.round(c*9/5+32)+'\u00b0F';
const P=x=>x===null||x===undefined?'--':(x>=0?'+':'')+x.toFixed(1);
document.getElementById('t').textContent=F(d.obd.tft_c);
document.getElementById('i').textContent=F(d.obd.iat68.s2_c);
document.getElementById('k').textContent=F(d.obd.ect_c);
document.getElementById('f').textContent=F(d.fuel_c);
document.getElementById('v').textContent=d.obd.batt_v===null?'--':d.obd.batt_v.toFixed(1)+' V';
document.getElementById('q').textContent=P(d.obd.tcbp_psi)+' / '+P(d.obd.boost_req_psi)+' psi';
const m=d.pcm_id||{};document.getElementById('p').textContent=m.state!=='done'?(m.state||'--'):('VIN '+(m.vin||'?')+' - calibration '+(m.cal_ids&&m.cal_ids.length?m.cal_ids.join(', '):'?')+' - CVN '+(m.cvns&&m.cvns.length?m.cvns.join(', '):'?'));
document.getElementById('c').textContent=(d.obd.pcm_alive?'PCM answering':'PCM not answering')+' - '+d.can.replies+' replies, '+d.can.timeouts+' timeouts, '+d.can.bus_err+' bus errors';
const s=d.sys||{};document.getElementById('l').textContent='SYNC last asked '+(s.sync_ago_s===null?'never':s.sync_ago_s+' s ago')+' ('+s.sync_reqs+' requests) - '+s.stations+' Wi-Fi devices - data '+(s.seq_age_s===null?'none':s.seq_age_s+' s old')+' - heap '+s.heap+' (min '+s.min_heap+') - reset '+s.reset+' - up '+d.uptime_s+' s - SYNC longest gap '+s.sync_gap_max_s+' s, slow '+s.sync_slow+', slowest reply '+s.reply_ms_max+' ms - Wi-Fi joins '+s.wifi_joins+', drops '+s.wifi_drops+(s.wifi_log&&s.wifi_log.length?' ('+s.wifi_log.slice().reverse().join(', ')+')':'')+' - connected now: '+(s.wifi_now&&s.wifi_now.length?s.wifi_now.join(', '):'none')+' - AP up at '+s.ap_up_s+' s - searching: '+(s.wifi_probes&&s.wifi_probes.length?s.wifi_probes.join(', '):'none')+' - known (*): '+(s.wifi_known&&s.wifi_known.length?s.wifi_known.join(', '):'none');
const g=d.gps||{},pf=d.perf||{},L=pf.last,X=(v,n)=>v===null||v===undefined?'--':v.toFixed(n);
document.getElementById('gs').textContent=g.fresh&&g.mph!==undefined?g.mph.toFixed(1)+' mph':'--';
document.getElementById('pt').textContent={running:X(pf.t,2)+' s',ready:'READY',waiting:'waiting',no_gps:'no GPS',done:'done'}[pf.state]||'--';
document.getElementById('pl').textContent=L?X(L.t0_60_ro,2)+' s / '+X(L.quarter_ro,2)+' s @ '+X(L.quarter_trap,1)+' mph':'--';
document.getElementById('gq').textContent=(g.pvt?('fix '+g.fix+', '+g.sv+' sats, speed \u00b1'+X(g.sacc,2)+' m/s, '+X(g.hz,1)+' Hz, '):'no data - ')+(g.m10?'u-blox M10 ('+g.sw+')':(g.hw?'module '+g.hw+' (not M10?)':'module not answering'))+(g.bad_ck?', '+g.bad_ck+' bad frames':'');
document.getElementById('raw').textContent=JSON.stringify(d,null,1);}catch(e){}}setInterval(u,250);u();
async function r(){try{const d=await (await fetch('/perf')).json(),X=(v,n)=>v===null||v===undefined?'--':v.toFixed(n);
let h='<table style="border-collapse:collapse"><tr style="color:#999"><td>When</td><td>0-60</td><td>0-60 ro</td><td>60-130</td><td>1/8 ro</td><td>1/4 ro @ trap</td><td>Peak g</td><td>Slope</td><td>Tune</td><td>GPS</td></tr>';
for(const x of d.runs){const w=x.utc?new Date(x.utc*1000).toLocaleString([], {month:'numeric',day:'numeric',hour:'numeric',minute:'2-digit'}):'?';
h+='<tr><td>'+w+'</td><td>'+X(x.t0_60,2)+'</td><td>'+X(x.t0_60_ro,2)+'</td><td>'+X(x.t60_130,2)+'</td><td>'+X(x.eighth_ro,2)+'</td><td>'+X(x.quarter_ro,2)+' @ '+X(x.quarter_trap,1)+'</td><td>'+X(x.peak_g,2)+'</td><td>'+X(x.slope_pct,1)+'%</td><td>'+(x.tag||'')+'</td><td>'+(x.ok?'good':'check')+' ('+x.min_sv+' sats)</td></tr>';}
document.getElementById('runs').innerHTML=d.runs.length?h+'</table>':'none yet';}catch(e){}}setInterval(r,3000);r();</script></body></html>)HTML";

void setup() {
  Serial.begin(115200);
  pinMode(LED_PIN, OUTPUT);

  pinMode(FLEX_PIN, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(FLEX_PIN), flexIsr, CHANGE);

#if defined(ESP_ARDUINO_VERSION_MAJOR) && ESP_ARDUINO_VERSION_MAJOR >= 3
  ledcAttach(TEST_OUT_PIN, 100, 14);
  ledcWrite(TEST_OUT_PIN, (uint32_t)((1 << 14) * 0.70));
#else
  ledcSetup(0, 100, 14);
  ledcAttachPin(TEST_OUT_PIN, 0);
  ledcWrite(0, (uint32_t)((1 << 14) * 0.70));
#endif

  prefs.begin("stgauge", false);                    // v0.7.6: remembered devices
  knownLoad();
  WiFi.onEvent(onWifi);
  WiFi.mode(WIFI_AP);
  WiFi.softAP(AP_SSID, AP_PASS, 1, 0, 8);            // v0.7.2: channel 1, visible, up to 8 devices
  esp_wifi_set_inactive_time(WIFI_IF_AP, 30);        // v0.7.2: drop dead stations after 30 s
  esp_wifi_set_event_mask(WIFI_EVENT_MASK_NONE);     // v0.7.4: also report probe requests (masked by default)
  server.on("/", []() { server.send_P(200, "text/html", PAGE); });
  server.on("/data.json", []() {
    uint32_t t0 = millis();
    webReqs++;
    bool fromSync = server.hasArg("sel");                              // only SYNC sends sel
    if (fromSync) {
      if (syncAtMs) {
        uint32_t gap = t0 - syncAtMs;
        if (gap > syncGapMax) syncGapMax = gap;
        if (gap > 1500) syncSlow++;                                    // SYNC asks every 0.5 s
      }
      syncReqs++; syncAtMs = t0;
    }
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json", jsonData(fromSync, fromSync ? server.arg("sel") : String()));
    uint32_t took = millis() - t0;
    if (took > replyMsMax) replyMsMax = took;
  });
  server.on("/pcmid", []() {                         // v0.7.7: /pcmid?again=1 reads the tune ID again
    if (server.hasArg("again")) m9Reset();
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json", m9Json());
  });
  server.on("/perf", []() {                          // v0.8: stored runs, newest first
    if (server.hasArg("clear")) perfClear();
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json", perfListJson());
  });
  server.on("/scan", handleScanStart);
  server.on("/watch", handleWatchStart);
  server.on("/watch.json", []() {
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json", watchJson());
  });
  server.on("/scan.json", []() {
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json", scanJson());
  });
  server.begin();

  gpsBegin();                                        // v0.8
  canOk = startCan();
  Serial.printf("STGauge v0.8 up: http://%s/  CAN %s\n", WiFi.softAPIP().toString().c_str(),
                canOk ? "OK (normal mode, polling PCM 0x7E0)" : "FAILED");
}

void loop() {
  static uint32_t lastBlink = 0, lastPrint = 0;
  server.handleClient();
  if (canOk) pollCan();
  gpsLoop();                                         // v0.8: never blocks
  // v0.8: tag GPS runs with the tune (first calibration ID, else CVN) once Mode 09 is read
  static uint32_t taggedAt = 0;
  if (m9DoneMs && m9DoneMs != taggedAt) {
    taggedAt = m9DoneMs;
    char t[17] = "";
    if (m9CalN) strncpy(t, m9Cal[0], 16);
    else if (m9CvnN) snprintf(t, sizeof(t), "CVN %08lX", (unsigned long)m9Cvn[0]);
    perfSetTag(t);
  }
  uint32_t blinkMs = (lastReplyMs && millis() - lastReplyMs < 3000) ? 100 : 500;  // fast blink = PCM answering
  if (millis() - lastBlink > blinkMs) { lastBlink = millis(); digitalWrite(LED_PIN, !digitalRead(LED_PIN)); }
  // v0.7.3: only when a computer has the USB serial port open; otherwise skip (no stall)
  if (millis() - lastPrint > 2000) { lastPrint = millis(); if (Serial) Serial.println(jsonData()); }
  if (knownDirty) { knownDirty = false; knownSave(); }   // v0.7.6: only when a new device joined
}
