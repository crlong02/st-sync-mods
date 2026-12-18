gauges-10p v0.17.1 - Gauges for the 10" portrait SYNC 3

v0.17.1: Wi-Fi: a saved STGauge is now joined the way Ford's own Connect button does it (the
2026-12-18 truck log showed three joins doing nothing); SYNC saying "connecting" is waited out
for 30 s at most; a second search-and-join round a minute after giving up. Gauge Dash: the
volume and climate-temperature popups no longer push the full-screen dash aside, it shows its
own short readout instead; in day mode the page and dials draw light. Lag meter lists menus
by name. Mod Manager status v7.1.1.

v0.17: lag work. A lag meter writes /fs/rwdata/gauge/lag.txt: every stall of 150 ms or more,
every screen change, and how long the new screen took to show ("lagMeter": false turns it off).
Nothing of ours runs for 1.5 s after a screen change, and the status bar runs from one timer
instead of two. The Gauges page and Gauge Dash use the theme accent and neutral grays.
Mod Manager status v7.1.

v0.16.1: "Prefer gauge box Wi-Fi" is ON by default. With it off, v0.16 left SYNC on home
Wi-Fi when parked at home, so the box never connected. A switch saved off by v0.16 starts
on again (new config key "wifiPreferBox"). Mod Manager status v7.0.3.

v0.16: "Prefer gauge box Wi-Fi" switch on the Gauges page. At a cold start, if SYNC joined
another network (like home Wi-Fi): off = SYNC stays there and the gauges wait (no search,
no popup); on = SYNC is switched to STGauge. Mod Manager status v7.0.2. US spellings.

v0.15.4: the cold-start network search is left to finish (12 s) instead of
being cancelled after 2 s. On 12-17 the cancelled search filled SYNC's list but
SYNC never connected; a scan opened by hand that ran to the end always did. If
SYNC still isn't connected 8 s after the search, STGauge is joined. Mod Manager
status v6.11. Same clock file as Status Bar Icons v1.7.6.

v0.15.3: the Gauges page shows a "Tune" line at the top, read from the gauge
box (firmware v0.7.7 or newer): the tune's saved name if the box has one, else
its CVN and calibration ID. It updates every 5 s until the box has read the
PCM. Hidden if the box isn't reachable or has older firmware. The VIN is not
shown. The status bar is the same as v0.15.2. Mod Manager status v6.10.

v0.15.2: after a cold start, if SYNC hasn't scanned for networks (STGauge not
in its own list at 28 s), Ford's network search runs for 2 s and is cancelled -
the same as opening Settings > Wi-Fi > View Available Networks by hand. SYNC
usually joins on its own once the list fills; if not, STGauge is joined. If
the search opens Ford's Wi-Fi screen, it steps back to where you were. Runs
once per start, only while no box data has come in; never touches the Wi-Fi
switch. "wifiFix":"join" in /fs/rwdata/gauge/config.json turns the search off
(v0.15.1 behaviour), "off" turns all of it off. Mod Manager status v6.9.

v0.15.1: fixes v0.15 switching SYNC's Wi-Fi off. Its "Wi-Fi off and back on"
step switched Wi-Fi off but could not switch it back on, and did it again
whenever Wi-Fi was turned on before the gauge box connected. That step is gone;
nothing in the gauges touches the Wi-Fi switch now. What still runs after a
cold start (gauges from the box, no data yet): at 20 s, if STGauge is in SYNC's
own network list, it is joined (no screen change; tried twice). The search step
(Ford's network search at 100 s, which can open Ford's Wi-Fi screen) only runs
with "wifiFix":"search" in /fs/rwdata/gauge/config.json. Updates Mod Manager to
status v6.8. Same clock file as Status Bar Icons v1.7.4.

v0.15: after a cold start SYNC sometimes gives up on the gauge box (it wakes
before the box has power) and doesn't retry for minutes. While the gauges use
the box and no data has come in since the engine started, the status bar now:
  20 s  joins STGauge if it's in SYNC's own network list (nothing on screen)
  60 s  switches Wi-Fi off and back on
 100 s  runs Ford's network search for 2 s and cancels it; if that opened
        Ford's Wi-Fi screen, it steps back to where you were
It stops as soon as data arrives, never runs while Wi-Fi is switched off or
SYNC is connecting, and runs once per engine start. What it did is written to
/fs/rwdata/gauge/wifi-debug.txt. To skip the search step add "wifiFix":"quiet"
to /fs/rwdata/gauge/config.json; "wifiFix":"off" turns it off.
Also: the readout goes back to the large font when it fits again (v0.14 could
stay small after being shown on a crowded screen). Updates Mod Manager to
status v6.6. Same clock file as Status Bar Icons v1.7.3.

v0.14: the clock file is now the same one Status Bar Icons v1.7.1 installs
(gauges keep clear of icons left of the clock; readings ride out data dropouts
of up to 5 s). It is shared with Status Bar Icons: install either mod and you
get it; uninstalling Gauges leaves it in place while Status Bar Icons is
installed. The stick carries no Ford files, only this mod's changes, and builds
the clock file from the stock copy on SYNC. Updates Mod Manager to status v6.5.

Needs the ST Gauge Box for readings.

v0.12: the clock and outside temperature follow Status Bar Icons' new
"Only during CarPlay / AA" switch. Status Bar Icons v1.6 installs this same
clock file, so you only need this stick to reinstall gauges.

v0.11.3: full-screen Gauge Dash now hides while the reverse camera, a popup or
a 911 screen is up and comes back full screen afterwards (gives up after 5
minutes hidden). New tile icons: dial for Gauge Dash, gear for Gauges.

v0.11.2 SAFETY FIX: full-screen Gauge Dash closes itself (and will not open)
while the reverse camera, any Ford popup (calls, warnings) or a 911 screen is
up. v0.11.1 could stay drawn over the camera - replace it with this.

New in v0.11.1: opening Gauge Dash from Custom Settings goes straight to
full screen (status bar kept, dials fill the rest). Close returns to the
smaller in-page view; its "Full screen" button reopens it. Only the
GaugeDash.qml page changes; Mod Manager still says "Installed (v0.11)".


New in v0.11: Gauge Dash - round dials, full page.
- Open it by tapping the gauge readout in the status bar, or from
  Custom Settings > Gauge Dash.
- Choose which dials show and their order on the Gauges page
  (section "Gauge Dash"). All eight show until you change it.
- Dials show warning zones (when warning colours are on) and an orange
  peak marker for this drive (lowest voltage for the battery).
- Opened from the status bar, it closes with its Close button or
  whenever SYNC switches screens.

Upgrades v0.3-v0.10 in place and keeps your settings. Also updates
Mod Manager's status script from v6 to v6.1 so it shows "Installed (v0.11)".

Install
1. MBR stick, FAT32. Copy SyncMyMod and DONTINDX.MSA to the root.
2. SYNC fully booted, plug in, wait for "INSTALL complete", remove the USB.
   SYNC restarts. The log is saved to the stick as gauge-statusbar-10p.log.

Needs custom-settings-10p. Install Status Bar Icons v1.5 before or after;
either order works.

Uninstall: change SyncMyMod/gauge-statusbar-10p/action.txt to UNINSTALL and
run the stick again.
