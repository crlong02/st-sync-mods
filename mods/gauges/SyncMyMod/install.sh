#!/bin/sh
# gauge-statusbar-10p v0.17.1: configurable gauge readout left of the clock
# (hmihome/+10inchP/StatusbarCenterContent.qml), a "Gauges" page and a
# "Gauge Dash" page (round dials, full page) in Custom Settings
# (hmisettings/customsettings/). Tapping the status-bar gauges opens the dash.
# Settings live in /fs/rwdata/gauge/config.json. action.txt = INSTALL or UNINSTALL.
# v0.14: clock file = the one Status Bar Icons v1.7.1 installed (v0.13: gauges keep clear
#       of icons left of the clock; v0.14: readings ride out data dropouts up to 5 s).
#       The stick carries only this mod's changes to Ford's clock file
#       (StatusbarCenterContent.chg) and rebuilds the file from the stock copy on SYNC.
#       The clock file is shared with Status Bar Icons (both mods carry the same
#       version): installing either one installs it; uninstalling this mod leaves it
#       in place while Status Bar Icons is installed.
# v0.15: after a cold start, wakes SYNC's Wi-Fi when it gave up on the gauge box (log in
#       /fs/rwdata/gauge/wifi-debug.txt; config "wifiFix": "quiet" or "off"), and the
#       readout goes back to the large font when it fits again.
# v0.15.1: the Wi-Fi off/on step is removed (it switched SYNC's Wi-Fi off and could not switch
#       it back on). Only the join-STGauge-from-SYNC's-list step runs by default; the search
#       step needs config "wifiFix": "search". Nothing touches the Wi-Fi switch.
# v0.15.2: when SYNC hasn't scanned (STGauge not in its list at 28 s), Ford's network search
#       runs for 2 s by default ("wifiFix": "join" turns it off); then STGauge is joined once
#       it shows. If the search opens Ford's Wi-Fi screen it steps back.
# v0.15.3: Gauges page shows a "Tune" line from the gauge box (firmware v0.7.7+, /pcmid).
#       Status bar file unchanged from v0.15.2.
# v0.15.4: the Wi-Fi search is left to finish (12 s) instead of being cancelled after 2 s;
#       joins follow 8 s later if SYNC still isn't connected.
# v0.17.1: Wi-Fi joins a saved STGauge the way Ford's Connect button does (finalize), alternating
#       with Ford's list-tap call; "connecting" waited out 30 s at most; a second search-and-join
#       round a minute after giving up. Gauge Dash: volume/temperature popups no longer push the
#       full-screen dash aside (own readout instead); day mode draws light. Lag meter names menus.
# v0.17: lag meter (/fs/rwdata/gauge/lag.txt), nothing of ours runs for 1.5 s after a screen
#       change, one shared timer; Gauges page and Gauge Dash colors follow the theme.
# v0.16.1: "Prefer gauge box Wi-Fi" is on by default (config "wifiPreferBox"), so home Wi-Fi
#       no longer keeps SYNC off the box.
# v0.16: "Prefer gauge box Wi-Fi" switch on the Gauges page (config "wifiPrefer"). If SYNC is on
#       another network at a cold start: off = leave it there (no search, no popup); on = switch
#       to STGauge. US spellings on the Gauges page.
# Updates Mod Manager's status.sh (v6 to v7.1) to v7.1.1, which knows v0.17.1.

HOME_DIR=${1:?usage: install.sh <SyncMyMod dir on USB>}
USB=$(dirname "$HOME_DIR")
PKG="$HOME_DIR/gauge-statusbar-10p"
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export PATH

TARGET=/fs/mp/fordhmi/qml/hmihome/+10inchP/StatusbarCenterContent.qml
PAGE_DIR=/fs/mp/fordhmi/qml/hmisettings/customsettings
PAGE="$PAGE_DIR/Gauges.qml"
DASH="$PAGE_DIR/GaugeDash.qml"
DASH_SHA=fa93a8fda7248d6511503df6294d96bfb558f9d90e23d6775e374789900ee1f1
# older Gauge Dash pages this stick may replace or remove: v0.11.2, v0.11.1, v0.11
OLD_DASH_SHAS="004fcde1b1f6b796b70392b097bcaa25654a956eda5e0871e511810a08dffc51 ff301142cd646b88c1c97571ca1e5dacb396e8728637df314588039369b456de dba061cf3dada2ae0bed39395e75612a45c28266b48bcd7bc39a10b4e08a011a 3c3c72291cb6d1a2c443070a9f439bd5dc242fd77d2d8dbd4be5e63db4033a55 812c102dd2521e62d8e5e1544ec3fb3cf056c5993d72977446e388c42a5763b9"
MMS=/fs/rwdata/modmanager/status.sh
MMS_NEW=b6d9ae5a2a8da515be36cad7efd9d3431f507b1fd6e5e13353b4e376919357ad   # v7.1.1
# v6 to v7.1: replaced by v7.1.1
MMS_OLDS="336f18bcf1c42f37277d8c09d102146868b013ecea18549a05341b5c60a7002c 9de5894dfadbe6b50eb59bdad584b4ae7cd7b269487e98f9a208c38070520b62 a09bc89c0c94bf9be6edec69f690fa91bab3538a8ea713d7691a41d6a0dae9e8 e2f6dfba15b73586658e6a251630de8a38891e5c0f67db088b1c7071610db8af a3c9608a07a4a5fe706e82585cd876cde98a2272cee916bcddc9981f02f29b04 0f08e8da9600cd9271a8acee09166f6c5368cf42633d48c88701de5303edcc8c c6b7f4db590b8b2d0aa135dd4bf25be5536d098896e5770bbec7495c68278049 c53536efa2ce0779dccfcddbcd5c204a38d5830c3b3435306355aebfc7c4d834 17a14c42b3246d95c758f3cfdf9bcf1dea3d56721535133a979585f7065cde1c 08d17a0332003aeca0ea1db221bec11aac808d280fa5698c4efa4889ce146637 5721137243566795f02cc594ed3a3a1743d152ef6b1c5b6413a00f9237dfeb3d 22c94c138823abb917eca7fb91fbcdd4bb4e8fa5873f8c46d03af648869d459c e33d2560e4c3b0bd6ba8d8c7e5c560fae5cd7f1582c25047ddf4a0b1611c29b4 073748f55a899342fd9b0e692a7e58f50a197073e0335eb5c1d9b108d611b541 9ece0dab05b5ddaf3ce3316d7174e573789b366f409fac8ff3c53cab40c3ca86 dcce910affaff590cb9dc2670dfaa5b4be7becac6918c0478e79c7236bd11c7f 09a19ebca18c41dcbfc968c47cda6f70b9ccf8aef4775d51978127218685efbd 9ff49ffb89e7709dbf6f7b86cef1f9fe26fc961b5ab974bfbee6cb97e1324172"
SBI_PAGE="$PAGE_DIR/StatusBarIcons.qml"
BACKUP_DIR=/fs/rwdata/gauge-statusbar-10p
BACKUP="$BACKUP_DIR/factory-StatusbarCenterContent.qml"
CFG_DIR=/fs/rwdata/gauge
CFG="$CFG_DIR/config.json"
STOCK_SHA=af530c1368962f5c436cf32fa7102f811b258f2d82e93018b90c6495ac61ffc6
MOD_SHA=aa61d21dc923edbed15a5ca41acc76a19e97782d3ab85a52ede922387ac1d2f5   # v0.17.1
PAGE_SHA=f4f8e6d6034e72a032ab4532980ca688586dc47597d82c0971f456f38fb873fb
# older Gauges pages this stick may replace or remove: v0.10, v0.5-v0.9 page
OLD_PAGE_SHAS="6324af6992e50bbd10f5bc906e9bcd958e307c0471c2c8bb886636d531c19efe 0e5bf745626c39543e4dcccb0beb64d905975604b1cc8ffe27666ae934359aef 680d234cb671c4a1de29b678b165d23eb99bf2e8afbe990b1726243f83774a54 c466d8e8a4370d7dac5ec535f49f84e9a3074580144eba148e1b6b524df62f97 7477dc8b0c1088371aa328ce972ca5eeae42ad53ddb057b0220e1dc9fc2c66a5 00c4eeeda2bde0bd116c982e7d481f457726cf907cb4f1458ae75ef05f7a2a0c 08bcd72a73720f3b18d41035336dfa348b8dae2feda4c57fc557b30ba4f97a0d"
PEAKS="$CFG_DIR/peaks.json"
DBG="$CFG_DIR/dash-debug.txt"
WDBG="$CFG_DIR/wifi-debug.txt"   # v0.15: what the Wi-Fi wake-up did (a QML PUT cannot create files)
LDBG="$CFG_DIR/lag.txt"          # v0.17.1: Wi-Fi joins a saved STGauge the way Ford's Connect button does (finalize), alternating
#       with Ford's list-tap call; "connecting" waited out 30 s at most; a second search-and-join
#       round a minute after giving up. Gauge Dash: volume/temperature popups no longer push the
#       full-screen dash aside (own readout instead); day mode draws light. Lag meter names menus.
# v0.17: lag meter, 8 KB, rewritten in place
# earlier status-bar versions this stick may replace or remove: v0.14, v0.13, v0.12, v0.11, v0.10, v0.9, v0.9-early, v0.8, v0.7, v0.6, v0.5, v0.3-debug, v0.4
OLD_SHAS="6fb07343aebf4fef9f02e97c03458a1412ee012eb3efda511ad9994be53fafe9 f5b06ad86a8a7e8a778efb102d68151ac0d9c2d3d87c360f088730b97ea73e47 d06e93978a59e3c39588354f3e8eec99eb1daca1873d1614f55e235b29107e15 41d489b488be107600b03c2a1910411ff26fb792f29036bc35cc623ff801b067 0aeb840c329302616a19130137ad3da1e2da8cc3f352a988edd39e9b7a8c3fad 04705ce5ffce4d692b68762c552504d44061e808c3da37b9bcab1d52210adfb0 28807a38495a48a47af1fd5580f2556e598066b1bdbc29f8c6bae5c4841c14c5 de51ffe1faae26e66ae7a6e8ff37d4530c825925d9398d9db6c22d12530d36f3 319a79d4952fedcf848085040a5db10a5f7234288fb360c3904475f7645017ff e51f0d93fe4cb7fb8ad6367511c3985780de0936405077fbba8ba18979d9285e 38c8d688b61c2919055741ceb2778834a31107a9d913cc0d780689ff19b518fe a4a27388cad71f24681abaa1c3b2bef6aa8f9fa23acc0d08a87f0bb0b2aac362 124a0e08edac77cf4008c8228fa8894ef157af20299db782dc5b42996a27002e 14b683d43681016ca9fa7c13bb9ae74c21a25e5f22cfa9ff013abdd8e98594c4 8583f34c7628b88b59b9540f1f325cb0f45b6513a0968014c198894945955123 2644c6030e77dd684ebcedb0ef15521e87b22dfa23a6f4e6fc9459be49057f1d 089f0a8c8a5988c40b33beb6a9acd69b1235b7b6c3dd48dececbdfc74b0e49ec 5d71db639bec07f5c7a4a09c191f3c35b5ddd50be8b9b8e806901d6249b8c3c0 2ebc0cf9d4497d5387f833458a5ab26ce3467968e439585022e21f4b648e2b4b be1f8db4c892705c1f1c36ef18899b3ea3bcbe0bab2ae6d7ce85da964c043069"

LOG="$USB/gauge-statusbar-10p.log"
RUNLOG=/fs/tmpfs/gauge-statusbar-10p.log
exec >> "$RUNLOG" 2>&1
echo "=== gauge-statusbar-10p v0.17.1 $(date) ==="

FIFO=/fs/tmpfs/status
UI=0
UIPID=
if command -v instutility >/dev/null 2>&1; then
    instutility &
    UIPID=$!
    n=0
    while [ ! -p "$FIFO" ] && [ "$n" -lt 10 ]; do sleep 1; n=$((n + 1)); done
    [ -p "$FIFO" ] && kill -0 "$UIPID" 2>/dev/null && UI=1
fi
say() {
    echo "$(date) $*"
    if [ "$UI" = 1 ] && kill -0 "$UIPID" 2>/dev/null; then
        printf '%s\n' "$*" > "$FIFO"
    fi
}
sha() { r=$(LD_LIBRARY_PATH=/fs/mp/usr/lib openssl dgst -sha256 "$1" 2>/dev/null) || return 1; echo "${r##* }"; }
@CHGLIB@
inlist() { x=$1; shift; for o in $*; do [ "$x" = "$o" ] && return 0; done; return 1; }
is_old() { for o in $OLD_SHAS; do [ "$1" = "$o" ] && return 0; done; return 1; }
dash_ok() { [ "$1" = "$DASH_SHA" ] && return 0; for o in $OLD_DASH_SHAS; do [ "$1" = "$o" ] && return 0; done; return 1; }
page_ok() { [ "$1" = "$PAGE_SHA" ] && return 0; for o in $OLD_PAGE_SHAS; do [ "$1" = "$o" ] && return 0; done; return 1; }

RW=0
finish() {  # finish <message> <exitcode>
    if [ "$RW" = 1 ]; then remount_ro.sh || echo "WARNING: read-only remount failed"; fi
    sync; sync
    say "PROGRESS 100"
    say "$1"
    cp "$RUNLOG" "$LOG" 2>/dev/null; sync
    say "Remove USB to restart SYNC."
    while [ -e "$USB" ]; do sleep 1; done
    if [ "$UI" = 1 ] && kill -0 "$UIPID" 2>/dev/null; then
        printf 'REBOOT\n' > "$FIFO" &
        sleep 8
    fi
    shutdown -S reboot
    exit "$2"
}
fail() { echo "ERROR: $*"; say "ERROR $*"; finish "FAILED: $*. Nothing changed." 1; }

ACTION=$(tr -d '\r\n ' < "$PKG/action.txt")
case "$ACTION" in INSTALL|UNINSTALL) ;; *) fail "action.txt must say INSTALL or UNINSTALL" ;; esac
say "DEV Gauges (portrait) v0.17.1 - $ACTION"
say "$ACTION in progress. Keep USB connected."
say "PROGRESS 10"

command -v openssl >/dev/null 2>&1 || fail "openssl missing"
[ -f "$TARGET" ] && [ ! -L "$TARGET" ] || fail "status bar file not found"
[ -d "$PAGE_DIR" ] || fail "Custom Settings folder not found (install custom-settings-10p first)"
CUR=$(sha "$TARGET") || fail "cannot read status bar file"
CURPAGE=$(sha "$PAGE" 2>/dev/null)
CURDASH=$(sha "$DASH" 2>/dev/null)
echo "current status bar sha: $CUR"
echo "current page sha: $CURPAGE"
echo "current dash sha: $CURDASH"

if [ "$ACTION" = INSTALL ]; then
    [ "$(sha "$PKG/StatusbarCenterContent.chg")" = "@SHA:gauge-statusbar-10p/StatusbarCenterContent.chg@" ] || fail "package file damaged (clock changes)"
    [ "$(sha "$PKG/Gauges.qml")" = "$PAGE_SHA" ] || fail "package Gauges page damaged"
    [ "$(sha "$PKG/GaugeDash.qml")" = "$DASH_SHA" ] || fail "package Gauge Dash page damaged"
    [ "$(sha "$PKG/status.sh")" = "$MMS_NEW" ] || fail "package status.sh damaged"
    if [ -e "$DASH" ] && ! dash_ok "$CURDASH"; then
        fail "a different GaugeDash.qml is already in Custom Settings; not touching it"
    fi
    if [ -e "$PAGE" ] && ! page_ok "$CURPAGE"; then
        fail "a different Gauges.qml is already in Custom Settings; not touching it"
    fi
    case "$CUR" in
        "$MOD_SHA")  [ "$CURPAGE" = "$PAGE_SHA" ] && [ "$CURDASH" = "$DASH_SHA" ] && [ -f "$CFG" ] && [ -f "$PEAKS" ] && [ -f "$DBG" ] && [ -f "$WDBG" ] && [ -f "$LDBG" ] && finish "Already installed." 0 ;;
        "$STOCK_SHA") ;;
        *) is_old "$CUR" || fail "status bar file is not stock (another mod changed it?)" ;;
    esac
    if [ "$CUR" != "$STOCK_SHA" ] && [ "$(sha "$BACKUP")" != "$STOCK_SHA" ]; then
        fail "factory backup missing; cannot upgrade safely"
    fi
else
    # the clock file stays while Status Bar Icons is installed (it carries that mod's switches too)
    KEEP_CENTER=0; [ -e "$SBI_PAGE" ] && KEEP_CENTER=1
    echo "Status Bar Icons installed: $KEEP_CENTER"
    case "$CUR" in
        "$STOCK_SHA") ;;
        "$MOD_SHA")  [ "$KEEP_CENTER" = 1 ] || [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "factory backup missing" ;;
        *) is_old "$CUR" && [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "status bar file changed by something else; not touching it" ;;
    esac
    if [ -e "$PAGE" ] && ! page_ok "$CURPAGE"; then
        fail "Gauges.qml was changed by something else; not touching it"
    fi
    if [ -e "$DASH" ] && ! dash_ok "$CURDASH"; then
        fail "GaugeDash.qml was changed by something else; not touching it"
    fi
    { [ "$CUR" = "$STOCK_SHA" ] || [ "$KEEP_CENTER" = 1 ]; } && [ ! -e "$PAGE" ] && [ ! -e "$DASH" ] && { rm -rf "$CFG_DIR"; finish "Not installed. Nothing to do." 0; }
fi

# settings file lives on /fs/rwdata (normally writable); keep an existing one
say "PROGRESS 20"
if [ "$ACTION" = INSTALL ]; then
    mkdir -p "$CFG_DIR" "$BACKUP_DIR" || fail "cannot create folders on rwdata"
    [ -f "$CFG" ] || cp "$PKG/config-default.json" "$CFG" || fail "cannot create settings file"
    chmod 666 "$CFG"
    # session peaks, written by the status bar (a QML PUT can't create files)
    if [ ! -f "$PEAKS" ]; then
        cp "$PKG/peaks-default.json" "$PEAKS" || fail "cannot create peaks file"
    fi
    chmod 666 "$PEAKS"
    # where the status bar notes what happened when the dash was opened
    if [ ! -f "$DBG" ]; then
        printf '%-256s' '{}' > "$DBG" || fail "cannot create dash-debug file"
    fi
    chmod 666 "$DBG"
    if [ ! -f "$WDBG" ]; then
        printf '%-2048s' '' > "$WDBG" || fail "cannot create wifi-debug file"
    fi
    chmod 666 "$WDBG"
    if [ ! -f "$LDBG" ]; then
        printf '%-8192s' '' > "$LDBG" || fail "cannot create lag file"
    fi
    chmod 666 "$LDBG"
    # Mod Manager: older status.sh -> v7.1.1 so it recognizes this version
    MCUR=$(sha "$MMS" 2>/dev/null)
    if inlist "$MCUR" $MMS_OLDS; then
        cp "$MMS" "$MMS.old" && cp "$PKG/status.sh" "$MMS.tmp" && chmod 755 "$MMS.tmp" && mv -f "$MMS.tmp" "$MMS" &&
            [ "$(sha "$MMS")" = "$MMS_NEW" ] && rm -f "$MMS.old" && echo "updated Mod Manager status.sh to v7.1.1" ||
            { [ -f "$MMS.old" ] && mv -f "$MMS.old" "$MMS"; rm -f "$MMS.tmp"; echo "WARNING: Mod Manager status.sh not updated"; }
    elif [ "$MCUR" = "$MMS_NEW" ]; then echo "Mod Manager status.sh already v7.1.1"
    else echo "Mod Manager status.sh left alone (${MCUR:-missing})"; fi
    if [ "$CUR" = "$STOCK_SHA" ] && [ "$(sha "$BACKUP" 2>/dev/null)" != "$STOCK_SHA" ]; then
        cp -p "$TARGET" "$BACKUP" && [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "backup failed"
    fi
    # rebuild the clock file in RAM from the factory backup (skipped if it is already current)
    STAGE=/fs/tmpfs/gauge-statusbar-10p-center.qml
    if [ "$CUR" != "$MOD_SHA" ]; then
        build "$BACKUP" "$PKG/StatusbarCenterContent.chg" "$STAGE" "$MOD_SHA" || fail "could not rebuild the clock file from the stock file"
    fi
fi

# --- make /fs/mp writable (same method as the FMods installers) -----------
say "PROGRESS 30"
/bin/mount | while read dev on mp rest; do
    case "$dev" in /fs/images/overlay*) /bin/umount /fs/mp 2>/dev/null || { echo "overlay $dev busy (ModSync?): forcing it off; SYNC restarts at the end"; /bin/umount -f /fs/mp; } || exit 1 ;; esac
done || fail "cannot remove overlay mount"
RW=1
/bin/mount -uw /fs/mp || fail "cannot make /fs/mp writable"
[ "$(sha "$TARGET")" = "$CUR" ] || fail "underlying status bar file differs after remount"
[ -d "$PAGE_DIR" ] || fail "Custom Settings folder missing after remount"

say "PROGRESS 60"
if [ "$ACTION" = INSTALL ]; then
    cp "$PKG/GaugeDash.qml" "$DASH.tmp" && mv -f "$DASH.tmp" "$DASH" &&
        [ "$(sha "$DASH")" = "$DASH_SHA" ] || { rm -f "$DASH.tmp" "$DASH"; fail "could not install Gauge Dash page"; }
    cp "$PKG/Gauges.qml" "$PAGE.tmp" && mv -f "$PAGE.tmp" "$PAGE" &&
        [ "$(sha "$PAGE")" = "$PAGE_SHA" ] || { rm -f "$PAGE.tmp" "$PAGE" "$DASH"; fail "could not install Gauges page"; }
    if [ "$CUR" != "$MOD_SHA" ]; then
        cp "$STAGE" "$TARGET.tmp" && mv -f "$TARGET.tmp" "$TARGET" || {
            rm -f "$TARGET.tmp" "$PAGE" "$DASH"; cp -p "$BACKUP" "$TARGET"; fail "copy failed (restored stock)"; }
        if [ "$(sha "$TARGET")" != "$MOD_SHA" ]; then
            rm -f "$PAGE" "$DASH"; cp -p "$BACKUP" "$TARGET"; fail "verify failed (restored stock)"
        fi
    else
        echo "clock file already current (shared with Status Bar Icons)"
    fi
else
    if [ "$CUR" != "$STOCK_SHA" ] && [ "$KEEP_CENTER" = 1 ]; then
        echo "clock file left in place: Status Bar Icons still uses it"
    elif [ "$CUR" != "$STOCK_SHA" ]; then
        cp -p "$BACKUP" "$TARGET.tmp" && mv -f "$TARGET.tmp" "$TARGET" || fail "restore failed"
        [ "$(sha "$TARGET")" = "$STOCK_SHA" ] || fail "restore verify failed"
    fi
    rm -f "$PAGE" || fail "could not remove Gauges page"
    rm -f "$DASH" || fail "could not remove Gauge Dash page"
    rm -rf "$CFG_DIR"
fi

finish "$ACTION complete." 0
