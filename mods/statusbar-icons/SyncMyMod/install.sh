#!/bin/sh
# statusbar-icons-10p v1.8.1: show/hide status bar icons on the 10" portrait screen.
# v1.7: "Wireless charging" switch (Ford's left-slot StatusBarAlert.qml) and gauges v0.13
#       (gauges keep clear of icons left of the clock). Mod Manager status.sh -> v6.3.
# v1.7.1: clock file = gauges v0.14 (rides out data dropouts up to 5 s instead of
#       hiding on the first slow reply). Mod Manager status.sh -> v6.4.
# v1.7.2: same mod as v1.7.1. The stick no longer carries any Ford file: it carries
#       only this mod's changes (*.chg) and rebuilds each file from the stock copy on
#       SYNC (the factory backups), then checks it against the v1.7.1 hash. A missing
#       factory backup can no longer be rebuilt from the stick (no stock copies).
#       The clock file is shared with the Gauges mod (same version on both sticks).
#       Mod Manager status.sh -> v6.5.
# v1.7.3: clock file = gauges v0.15 (Wi-Fi wake-up after a cold start, large font comes
#       back when it fits). Mod Manager status.sh -> v6.6.
# v1.7.4: clock file = gauges v0.15.1 (Wi-Fi off/on step removed). Mod Manager status.sh -> v6.8.
# v1.7.5: clock file = gauges v0.15.2 (network search when SYNC hasn't scanned). status.sh -> v6.9.
# v1.7.6: clock file = gauges v0.15.4 (search left to finish). status.sh -> v6.11.
# v1.8.1: clock file = gauges v0.17.1 (Wi-Fi join fix, menu names in the lag meter). status.sh -> v7.1.1.
# v1.8: clock file = gauges v0.17 (one shared timer, quiet after screen changes, lag meter). status.sh -> v7.1.
# v1.7.8: clock file = gauges v0.16.1 (prefer gauge box Wi-Fi on by default). status.sh -> v7.0.3.
# v1.7.7: clock file = gauges v0.16 ("Prefer gauge box Wi-Fi"). status.sh -> v7.0.2.
#   Right side  hmihome/+10inchP/StatusbarPassengerContent.qml   (location, Wi-Fi, 911)
#   Title bar   imports/Hmi/Ford/PhoneStatusIcons.qml             (911 next to phone icons)
#   Center      hmihome/+10inchP/StatusbarCenterContent.qml       (clock, outside temp)
#               -> this is the gauges mod's file; it is upgraded to gauges v0.9,
#                  which is v0.8 plus the clock/temp switches.
#   Seats       hmihome/components/+10inchP/TemperatureHeatedSeat.qml (both sides:
#               set temperature, heated/cooled seat, heated wheel)
#   Left slot   hmitravellink/+10inchP/StatusBarAlert.qml          (wireless charging; weather alerts untouched)
#   Page        hmisettings/customsettings/StatusBarIcons.qml
#   Settings    /fs/rwdata/statusbar-icons/config.json
# action.txt = INSTALL or UNINSTALL.

HOME_DIR=${1:?usage: install.sh <SyncMyMod dir on USB>}
USB=$(dirname "$HOME_DIR")
PKG="$HOME_DIR/statusbar-icons-10p"
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export PATH

H=/fs/mp/fordhmi
PASS=$H/qml/hmihome/+10inchP/StatusbarPassengerContent.qml
PHONE=$H/imports/Hmi/Ford/PhoneStatusIcons.qml
CENTER=$H/qml/hmihome/+10inchP/StatusbarCenterContent.qml
SEAT=$H/qml/hmihome/components/+10inchP/TemperatureHeatedSeat.qml
ALERT=$H/qml/hmitravellink/+10inchP/StatusBarAlert.qml
PAGE_DIR=$H/qml/hmisettings/customsettings
PAGE=$PAGE_DIR/StatusBarIcons.qml
GAUGE_PAGE=$PAGE_DIR/Gauges.qml

BK=/fs/rwdata/statusbar-icons-10p
GBK=/fs/rwdata/gauge-statusbar-10p
GBACKUP=$GBK/factory-StatusbarCenterContent.qml
CFG_DIR=/fs/rwdata/statusbar-icons
CFG=$CFG_DIR/config.json

PASS_STOCK=8126871bf51a5b52860f31c3e7def0df37ce5f42067739edb92d8ae208dd3d52
PASS_MOD=f8a10be74dfac20df7b65e50805d7412e49784927d697d5878b9ac0e90c32b3d
PHONE_STOCK=26146158292219735bc217677a86c941ceee2ae4940dbb5b0e9d4c32926b7290
PHONE_MOD=ee83e4fbc8589b0fc727c740792f790d8559f6b79df7b119cd92654c6a7702f5
SEAT_STOCK=2996baf082ab0c0f0536f71d89f88f0665eb5f1a019717857c06477e2ccdea0c
SEAT_MOD=217910edcc5fb2c049c9dd8f4dc035c57bba873d8ac3447f03a2399965ca101a
SEAT_OLDS="f98f743848f5c1fe5f778be26b94ec532c6950aba312f35b7ddde4c6f0ba968a"
ALERT_STOCK=4e83f7d82b34dea13cf0cc085bf17666bb123b9bcf73461a1359160b7d83c920
ALERT_MOD=c28fa71bacd77e6a0427f47f729f0f9964a58023c9a8f37ddc71f3ea5350e257
CENTER_STOCK=af530c1368962f5c436cf32fa7102f811b258f2d82e93018b90c6495ac61ffc6
CENTER_V08=8583f34c7628b88b59b9540f1f325cb0f45b6513a0968014c198894945955123
CENTER_MOD=aa61d21dc923edbed15a5ca41acc76a19e97782d3ab85a52ede922387ac1d2f5      # gauges v0.17.1 (Wi-Fi join fix)
# newer gauges versions that already include this mod's clock switches: left as they are
CENTER_NEWER=""
PAGE_SHA=9a6d49e019b17c5eb9fae5528c72fb12a063d787278b68866663055ebb2a736f
# older versions this stick upgrades or uninstalls: v1, then v1.1/v1.2
PASS_OLDS="c9ce9249599bb9b585b556fe291a7f4e2d986683bba3af71c0ecb2cd6bb6d553 29ddc8f79c55b18fd0486183ac014ef1f0fa17a7aa4b46282513f75e92830528 113e0d6fc91d9bf8ba46971cd9a2a1a8af93a8ccaa1b923cf26adca3d2a4e98f"
PHONE_OLDS="e0670ce9d846b325592cb7038368657164ca424cd4611353d3dcecb834f1772b 6183ec6a957b2b3caaf0af776426c7227af973d0af8cf8ada1d2cc5664cc2872 3d37eb163b17c610aed67ed96c079f30286714b6041a22e55e0090032fd7a242"
# gauges v0.9-early, v0.9: upgradable
CENTER_OLDS="6fb07343aebf4fef9f02e97c03458a1412ee012eb3efda511ad9994be53fafe9 f5b06ad86a8a7e8a778efb102d68151ac0d9c2d3d87c360f088730b97ea73e47 d06e93978a59e3c39588354f3e8eec99eb1daca1873d1614f55e235b29107e15 41d489b488be107600b03c2a1910411ff26fb792f29036bc35cc623ff801b067 0aeb840c329302616a19130137ad3da1e2da8cc3f352a988edd39e9b7a8c3fad 04705ce5ffce4d692b68762c552504d44061e808c3da37b9bcab1d52210adfb0 28807a38495a48a47af1fd5580f2556e598066b1bdbc29f8c6bae5c4841c14c5 de51ffe1faae26e66ae7a6e8ff37d4530c825925d9398d9db6c22d12530d36f3 319a79d4952fedcf848085040a5db10a5f7234288fb360c3904475f7645017ff e51f0d93fe4cb7fb8ad6367511c3985780de0936405077fbba8ba18979d9285e 38c8d688b61c2919055741ceb2778834a31107a9d913cc0d780689ff19b518fe a4a27388cad71f24681abaa1c3b2bef6aa8f9fa23acc0d08a87f0bb0b2aac362 14b683d43681016ca9fa7c13bb9ae74c21a25e5f22cfa9ff013abdd8e98594c4 124a0e08edac77cf4008c8228fa8894ef157af20299db782dc5b42996a27002e"
PAGE_OLDS="eb539041c2d0a6859e229889ddc401b8230a77fac25bbc1b0742fad2c2c2c351 86f48e30e74b04bd15df44406e7d59a53d24f8750cf84ead66bc0fb8062b0613 b4c923463d9e6a9ac93af8968dd4f7d3acb0ad0352ef6a752378f91c103cbfee b136e7e384a4256e270a0badb5cb3b6f648fd6df8b1bb4c0d91edaaafaeaf66e 8cb89e7e6093930c7105066c2f3932ac8a8137ed23c0040e9d17357387c4ddcd 5bc7f9299c05cf416593efdb0bfc1b4e3fa958609f801c62743c0ca3d29841ad 9e73b9c9d58673f2deb86e3d2c6d61ceffeb868c37d34cf1cf5626ede4cfa5b1 e9e64411d8745bd1cbd2454255171452f9de9cba1e8831f280f74edc3ff8f1af"

LOG="$USB/statusbar-icons-10p.log"
RUNLOG=/fs/tmpfs/statusbar-icons-10p.log
exec >> "$RUNLOG" 2>&1
echo "=== statusbar-icons-10p v1.8.1 $(date) ==="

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
@CHGLIB@
inlist() { x=$1; shift; for o in $*; do [ "$x" = "$o" ] && return 0; done; return 1; }
sha() { r=$(LD_LIBRARY_PATH=/fs/mp/usr/lib openssl dgst -sha256 "$1" 2>/dev/null) || return 1; echo "${r##* }"; }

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

# --- custom tile icons (new PNG files next to Ford's; never replaces one) ---
# $PKG/icons/icons.sha lines: "<sha256> <mode>/50x50/settings/<file>.png"
ICON_ROOT=/fs/mp/fordhmi/qml/themes/ford-10P-MY20/icons
icons_pkg_ok() {
    [ -f "$PKG/icons/icons.sha" ] || return 1
    while read -r s rel; do
        [ -n "$rel" ] || continue
        [ "$(sha "$PKG/icons/$(echo "$rel" | sed 's#/#_#g')")" = "$s" ] || return 1
    done < "$PKG/icons/icons.sha"
}
# 0 = all ours and present; 1 = some missing; 2 = a file with our name but other content
icons_state() {
    st=0
    while read -r s rel; do
        [ -n "$rel" ] || continue
        f="$ICON_ROOT/$rel"
        if [ -e "$f" ]; then [ "$(sha "$f")" = "$s" ] || return 2
        else st=1; fi
    done < "$PKG/icons/icons.sha"
    return $st
}
icons_put() {
    while read -r s rel; do
        [ -n "$rel" ] || continue
        f="$ICON_ROOT/$rel"
        [ -d "$(dirname "$f")" ] || { echo "icon folder missing: $(dirname "$f")"; return 1; }
        cp "$PKG/icons/$(echo "$rel" | sed 's#/#_#g')" "$f.tmp" && mv -f "$f.tmp" "$f" &&
            [ "$(sha "$f")" = "$s" ] || { rm -f "$f.tmp"; echo "icon copy failed: $f"; return 1; }
        echo "icon $f"
    done < "$PKG/icons/icons.sha"
}
icons_remove() {
    while read -r s rel; do
        [ -n "$rel" ] || continue
        f="$ICON_ROOT/$rel"
        [ -e "$f" ] && [ "$(sha "$f")" = "$s" ] && rm -f "$f"
    done < "$PKG/icons/icons.sha"
    return 0
}


# Files written so far, for rollback: "target:copy-of-previous" words.
# NOTE: never use | in ${var%%pat} - QNX's ksh reads it as "or" (matches all).
DONE=""
rollback() {
    echo "rolling back: $DONE"
    for e in $DONE; do
        t=${e%%:*}; p=${e#*:}
        if [ "$p" = "-" ]; then rm -f "$t"; else cp -p "$p" "$t.tmp" && mv -f "$t.tmp" "$t"; fi
    done
}
die() { rollback; fail "$*"; }

# put <package file> <target> <expected sha>: replace target, verify, remember for rollback
put() {
    name=$(basename "$2")
    if [ -e "$2" ]; then
        cp -p "$2" "$BK/prev-$name" || die "cannot save copy of $name"
        DONE="$DONE $2:$BK/prev-$name"
    else
        DONE="$DONE $2:-"
    fi
    cp "$1" "$2.tmp" && mv -f "$2.tmp" "$2" || { rm -f "$2.tmp"; die "copy failed for $name"; }
    [ "$(sha "$2")" = "$3" ] || die "verify failed for $name"
    echo "wrote $2"
}
# backup <target> <stock sha> <backup file> <verified stock copy on the stick or "">
# Keeps a factory backup. If the target is stock, it is copied. (v1.7.2: the stick
# carries no stock copies, so the 4th argument is always "" and a missing backup of
# an already-modded file stops the install.)
backup() {
    [ "$(sha "$3" 2>/dev/null)" = "$2" ] && return 0
    if [ "$(sha "$1")" = "$2" ]; then
        cp -p "$1" "$3" && [ "$(sha "$3")" = "$2" ] || fail "backup failed for $(basename "$1")"
        echo "backed up $1"
    elif [ -n "$4" ] && [ "$(sha "$4")" = "$2" ]; then
        cp "$4" "$3" && [ "$(sha "$3")" = "$2" ] || fail "could not rebuild backup for $(basename "$1")"
        echo "rebuilt factory backup for $1 from the verified stock copy on the stick"
    fi
}
# restore <backup> <target> <expected sha>
restore() {
    name=$(basename "$2")
    cp -p "$2" "$BK/prev-$name" && DONE="$DONE $2:$BK/prev-$name" || die "cannot save copy of $name"
    cp -p "$1" "$2.tmp" && mv -f "$2.tmp" "$2" || { rm -f "$2.tmp"; die "restore failed for $name"; }
    [ "$(sha "$2")" = "$3" ] || die "restore verify failed for $name"
    echo "restored $2"
}

ACTION=$(tr -d '\r\n ' < "$PKG/action.txt")
case "$ACTION" in INSTALL|UNINSTALL) ;; *) fail "action.txt must say INSTALL or UNINSTALL" ;; esac
say "DEV Status Bar Icons (portrait) v1.8.1 - $ACTION"
say "$ACTION in progress. Keep USB connected."
say "PROGRESS 10"

command -v openssl >/dev/null 2>&1 || fail "openssl missing"
for f in "$PASS" "$PHONE" "$CENTER" "$SEAT" "$ALERT"; do
    [ -f "$f" ] && [ ! -L "$f" ] || fail "$(basename "$f") not found"
done
[ -d "$PAGE_DIR" ] || fail "Custom Settings folder not found (install custom-settings-10p first)"
CPASS=$(sha "$PASS") || fail "cannot read status bar file"
CPHONE=$(sha "$PHONE") || fail "cannot read title bar file"
CCENTER=$(sha "$CENTER") || fail "cannot read clock file"
CSEAT=$(sha "$SEAT") || fail "cannot read seat file"
CALERT=$(sha "$ALERT") || fail "cannot read wireless-charging icon file"
CPAGE=$(sha "$PAGE" 2>/dev/null)
echo "seats:      $CSEAT"
echo "left slot:  $CALERT"
echo "right side: $CPASS"
echo "title bar:  $CPHONE"
echo "center:     $CCENTER"
echo "page:       $CPAGE"
GAUGES=0; [ -e "$GAUGE_PAGE" ] && GAUGES=1
echo "gauges page present: $GAUGES"

if [ "$ACTION" = INSTALL ]; then
    [ "$(sha "$PKG/StatusbarPassengerContent.chg")" = "@SHA:statusbar-icons-10p/StatusbarPassengerContent.chg@" ] || fail "package file damaged (right side)"
    [ "$(sha "$PKG/PhoneStatusIcons.chg")" = "@SHA:statusbar-icons-10p/PhoneStatusIcons.chg@" ] || fail "package file damaged (title bar)"
    [ "$(sha "$PKG/StatusbarCenterContent.chg")" = "@SHA:statusbar-icons-10p/StatusbarCenterContent.chg@" ] || fail "package file damaged (clock)"
    [ "$(sha "$PKG/StatusBarIcons.qml")" = "$PAGE_SHA" ] || fail "package file damaged (page)"
    icons_pkg_ok || fail "package icons damaged"
    icons_state; [ $? = 2 ] && fail "an icon file with our name but other content exists"
    [ "$(sha "$PKG/TemperatureHeatedSeat.chg")" = "@SHA:statusbar-icons-10p/TemperatureHeatedSeat.chg@" ] || fail "package file damaged (seats)"
    [ "$CSEAT" = "$SEAT_STOCK" ] || [ "$CSEAT" = "$SEAT_MOD" ] || inlist "$CSEAT" $SEAT_OLDS || fail "seat file is not stock (another mod changed it?)"
    [ "$(sha "$PKG/StatusBarAlert.chg")" = "@SHA:statusbar-icons-10p/StatusBarAlert.chg@" ] || fail "package file damaged (wireless charging)"
    [ "$CALERT" = "$ALERT_STOCK" ] || [ "$CALERT" = "$ALERT_MOD" ] || fail "wireless-charging icon file is not stock (another mod changed it?)"
    [ "$CPASS" = "$PASS_STOCK" ] || [ "$CPASS" = "$PASS_MOD" ] || inlist "$CPASS" $PASS_OLDS || fail "status bar file is not stock (another mod changed it?)"
    [ "$CPHONE" = "$PHONE_STOCK" ] || [ "$CPHONE" = "$PHONE_MOD" ] || inlist "$CPHONE" $PHONE_OLDS || fail "title bar file is not stock (another mod changed it?)"
    if [ "$CCENTER" = "$CENTER_STOCK" ] || [ "$CCENTER" = "$CENTER_MOD" ] || inlist "$CCENTER" $CENTER_OLDS || inlist "$CCENTER" $CENTER_NEWER; then
        :
    elif [ "$CCENTER" = "$CENTER_V08" ]; then
        [ "$(sha "$GBACKUP")" = "$CENTER_STOCK" ] || fail "gauges factory backup missing; cannot upgrade gauges safely"
    else
        fail "clock file is an unknown version (update the gauges mod first)"
    fi
    if [ -e "$PAGE" ] && [ "$CPAGE" != "$PAGE_SHA" ] && ! inlist "$CPAGE" $PAGE_OLDS; then
        fail "a different StatusBarIcons.qml is already in Custom Settings; not touching it"
    fi
    if [ "$CPASS" = "$PASS_MOD" ] && [ "$CSEAT" = "$SEAT_MOD" ] && [ "$CALERT" = "$ALERT_MOD" ] && [ "$CPHONE" = "$PHONE_MOD" ] && { [ "$CCENTER" = "$CENTER_MOD" ] || inlist "$CCENTER" $CENTER_NEWER; } &&
       [ "$CPAGE" = "$PAGE_SHA" ] && [ -f "$CFG" ] && icons_state; then
        finish "Already installed." 0
    fi
else
    if [ "$CPASS" != "$PASS_MOD" ] && inlist "$CPASS" $PASS_OLDS; then CPASS_K=mod; else CPASS_K=$CPASS; fi
    [ "$CPASS" = "$PASS_MOD" ] && CPASS_K=mod
    case "$CPASS_K" in
        "$PASS_STOCK") ;;
        mod) mkdir -p "$BK"; backup "$PASS" "$PASS_STOCK" "$BK/factory-StatusbarPassengerContent.qml" ""
            [ "$(sha "$BK/factory-StatusbarPassengerContent.qml")" = "$PASS_STOCK" ] || fail "factory backup missing (right side)" ;;
        *) fail "status bar file changed by something else; not touching it" ;;
    esac
    if inlist "$CPHONE" $PHONE_OLDS || [ "$CPHONE" = "$PHONE_MOD" ]; then CPHONE_K=mod; else CPHONE_K=$CPHONE; fi
    case "$CPHONE_K" in
        "$PHONE_STOCK") ;;
        mod) mkdir -p "$BK"; backup "$PHONE" "$PHONE_STOCK" "$BK/factory-PhoneStatusIcons.qml" ""
            [ "$(sha "$BK/factory-PhoneStatusIcons.qml")" = "$PHONE_STOCK" ] || fail "factory backup missing (title bar)" ;;
        *) fail "title bar file changed by something else; not touching it" ;;
    esac
    if inlist "$CSEAT" $SEAT_OLDS; then CSEAT_K=$SEAT_MOD; else CSEAT_K=$CSEAT; fi
    case "$CSEAT_K" in
        "$SEAT_STOCK") ;;
        "$SEAT_MOD") mkdir -p "$BK"; backup "$SEAT" "$SEAT_STOCK" "$BK/factory-TemperatureHeatedSeat.qml" ""
            [ "$(sha "$BK/factory-TemperatureHeatedSeat.qml")" = "$SEAT_STOCK" ] || fail "factory backup missing (seats)" ;;
        *) fail "seat file changed by something else; not touching it" ;;
    esac
    case "$CALERT" in
        "$ALERT_STOCK") ;;
        "$ALERT_MOD") mkdir -p "$BK"; backup "$ALERT" "$ALERT_STOCK" "$BK/factory-StatusBarAlert.qml" ""
            [ "$(sha "$BK/factory-StatusBarAlert.qml")" = "$ALERT_STOCK" ] || fail "factory backup missing (wireless charging)" ;;
        *) fail "wireless-charging icon file changed by something else; not touching it" ;;
    esac
    if [ -e "$PAGE" ] && [ "$CPAGE" != "$PAGE_SHA" ] && ! inlist "$CPAGE" $PAGE_OLDS; then
        fail "StatusBarIcons.qml was changed by something else; not touching it"
    fi
    # The clock file belongs to the gauges mod. Leave gauges v0.9 in place if the
    # gauges mod is installed (with no settings file it behaves exactly like v0.8).
    # Only put stock back if gauges is not installed.
    CENTER_RESTORE=0
    if { [ "$CCENTER" = "$CENTER_MOD" ] || inlist "$CCENTER" $CENTER_OLDS || inlist "$CCENTER" $CENTER_NEWER; } && [ "$GAUGES" = 0 ]; then
        [ "$(sha "$GBACKUP")" = "$CENTER_STOCK" ] || fail "factory backup missing (clock)"
        CENTER_RESTORE=1
    fi
    if [ "$CPASS" = "$PASS_STOCK" ] && [ "$CPHONE" = "$PHONE_STOCK" ] && [ "$CSEAT" = "$SEAT_STOCK" ] && [ "$CALERT" = "$ALERT_STOCK" ] && [ ! -e "$PAGE" ] && [ "$CENTER_RESTORE" = 0 ]; then
        rm -rf "$CFG_DIR"
        finish "Already stock. Nothing to do." 0
    fi
fi

# --- backups and settings on /fs/rwdata (normally writable) ---------------
say "PROGRESS 20"
mkdir -p "$BK" || fail "cannot create backup folder on rwdata"
if [ "$ACTION" = INSTALL ]; then
    mkdir -p "$CFG_DIR" "$GBK" || fail "cannot create folders on rwdata"
    backup "$PASS"   "$PASS_STOCK"   "$BK/factory-StatusbarPassengerContent.qml" ""
    backup "$PHONE"  "$PHONE_STOCK"  "$BK/factory-PhoneStatusIcons.qml"          ""
    backup "$CENTER" "$CENTER_STOCK" "$GBACKUP"                                   ""
    backup "$SEAT"   "$SEAT_STOCK"   "$BK/factory-TemperatureHeatedSeat.qml"     ""
    [ "$(sha "$BK/factory-TemperatureHeatedSeat.qml")" = "$SEAT_STOCK" ] || fail "factory backup missing (seats)"
    backup "$ALERT"  "$ALERT_STOCK"  "$BK/factory-StatusBarAlert.qml"            ""
    [ "$(sha "$BK/factory-StatusBarAlert.qml")" = "$ALERT_STOCK" ] || fail "factory backup missing (wireless charging)"
    [ "$(sha "$BK/factory-StatusbarPassengerContent.qml")" = "$PASS_STOCK" ] || fail "factory backup missing (right side)"
    [ "$(sha "$BK/factory-PhoneStatusIcons.qml")" = "$PHONE_STOCK" ] || fail "factory backup missing (title bar)"
    [ -f "$CFG" ] || cp "$PKG/config-default.json" "$CFG" || fail "cannot create settings file"
    chmod 666 "$CFG"
    # rebuild the modded files in RAM from the factory backups (only the ones to be written)
    STAGE=/fs/tmpfs/statusbar-icons-10p-new
    rm -rf "$STAGE"; mkdir -p "$STAGE" || fail "cannot create a work folder in RAM"
    [ "$CPASS" = "$PASS_MOD" ] || build "$BK/factory-StatusbarPassengerContent.qml" "$PKG/StatusbarPassengerContent.chg" "$STAGE/StatusbarPassengerContent.qml" "$PASS_MOD" || fail "could not rebuild the status bar file"
    [ "$CPHONE" = "$PHONE_MOD" ] || build "$BK/factory-PhoneStatusIcons.qml" "$PKG/PhoneStatusIcons.chg" "$STAGE/PhoneStatusIcons.qml" "$PHONE_MOD" || fail "could not rebuild the title bar file"
    [ "$CSEAT" = "$SEAT_MOD" ] || build "$BK/factory-TemperatureHeatedSeat.qml" "$PKG/TemperatureHeatedSeat.chg" "$STAGE/TemperatureHeatedSeat.qml" "$SEAT_MOD" || fail "could not rebuild the seat file"
    [ "$CALERT" = "$ALERT_MOD" ] || build "$BK/factory-StatusBarAlert.qml" "$PKG/StatusBarAlert.chg" "$STAGE/StatusBarAlert.qml" "$ALERT_MOD" || fail "could not rebuild the wireless-charging icon file"
    if [ "$CCENTER" != "$CENTER_MOD" ] && ! inlist "$CCENTER" $CENTER_NEWER; then
        [ "$(sha "$GBACKUP")" = "$CENTER_STOCK" ] || fail "factory backup missing (clock)"
        build "$GBACKUP" "$PKG/StatusbarCenterContent.chg" "$STAGE/StatusbarCenterContent.qml" "$CENTER_MOD" || fail "could not rebuild the clock file"
    fi
fi

# --- make /fs/mp writable (same method as the FMods installers) -----------
say "PROGRESS 30"
/bin/mount | while read dev on mp rest; do
    case "$dev" in /fs/images/overlay*) /bin/umount /fs/mp 2>/dev/null || { echo "overlay $dev busy (ModSync?): forcing it off; SYNC restarts at the end"; /bin/umount -f /fs/mp; } || exit 1 ;; esac
done || fail "cannot remove overlay mount"
RW=1
/bin/mount -uw /fs/mp || fail "cannot make /fs/mp writable"
[ "$(sha "$PASS")" = "$CPASS" ] || fail "underlying status bar file differs after remount"
[ "$(sha "$PHONE")" = "$CPHONE" ] || fail "underlying title bar file differs after remount"
[ "$(sha "$CENTER")" = "$CCENTER" ] || fail "underlying clock file differs after remount"
[ "$(sha "$SEAT")" = "$CSEAT" ] || fail "underlying seat file differs after remount"
[ "$(sha "$ALERT")" = "$CALERT" ] || fail "underlying wireless-charging icon file differs after remount"
[ -d "$PAGE_DIR" ] || fail "Custom Settings folder missing after remount"

say "PROGRESS 50"
if [ "$ACTION" = INSTALL ]; then
    # Mod Manager's status script: v6 to v7.1 -> v7.1.1
    # so it recognises the new clock file
    MMS=/fs/rwdata/modmanager/status.sh
    MCUR=$(sha "$MMS" 2>/dev/null)
    case "$MCUR" in
        e33d2560e4c3b0bd6ba8d8c7e5c560fae5cd7f1582c25047ddf4a0b1611c29b4|073748f55a899342fd9b0e692a7e58f50a197073e0335eb5c1d9b108d611b541|9ece0dab05b5ddaf3ce3316d7174e573789b366f409fac8ff3c53cab40c3ca86|dcce910affaff590cb9dc2670dfaa5b4be7becac6918c0478e79c7236bd11c7f|09a19ebca18c41dcbfc968c47cda6f70b9ccf8aef4775d51978127218685efbd|9ff49ffb89e7709dbf6f7b86cef1f9fe26fc961b5ab974bfbee6cb97e1324172|22c94c138823abb917eca7fb91fbcdd4bb4e8fa5873f8c46d03af648869d459c|5721137243566795f02cc594ed3a3a1743d152ef6b1c5b6413a00f9237dfeb3d|08d17a0332003aeca0ea1db221bec11aac808d280fa5698c4efa4889ce146637|17a14c42b3246d95c758f3cfdf9bcf1dea3d56721535133a979585f7065cde1c|c53536efa2ce0779dccfcddbcd5c204a38d5830c3b3435306355aebfc7c4d834|c6b7f4db590b8b2d0aa135dd4bf25be5536d098896e5770bbec7495c68278049|0f08e8da9600cd9271a8acee09166f6c5368cf42633d48c88701de5303edcc8c|a3c9608a07a4a5fe706e82585cd876cde98a2272cee916bcddc9981f02f29b04|e2f6dfba15b73586658e6a251630de8a38891e5c0f67db088b1c7071610db8af|a09bc89c0c94bf9be6edec69f690fa91bab3538a8ea713d7691a41d6a0dae9e8|9de5894dfadbe6b50eb59bdad584b4ae7cd7b269487e98f9a208c38070520b62|336f18bcf1c42f37277d8c09d102146868b013ecea18549a05341b5c60a7002c)
            cp "$MMS" "$MMS.old" && cp "$PKG/status.sh" "$MMS.tmp" && chmod 755 "$MMS.tmp" && mv -f "$MMS.tmp" "$MMS" &&
                [ "$(sha "$MMS")" = "b6d9ae5a2a8da515be36cad7efd9d3431f507b1fd6e5e13353b4e376919357ad" ] && rm -f "$MMS.old" && echo "updated Mod Manager status.sh to v7.1.1" ||
                { [ -f "$MMS.old" ] && mv -f "$MMS.old" "$MMS"; rm -f "$MMS.tmp"; echo "WARNING: Mod Manager status.sh not updated"; } ;;
        b6d9ae5a2a8da515be36cad7efd9d3431f507b1fd6e5e13353b4e376919357ad) echo "Mod Manager status.sh already v7.1.1" ;;
        *) echo "Mod Manager status.sh left alone (${MCUR:-missing})" ;;
    esac
    [ "$CPAGE" = "$PAGE_SHA" ] || put "$PKG/StatusBarIcons.qml" "$PAGE" "$PAGE_SHA"
    say "PROGRESS 60"
    [ "$CPASS" = "$PASS_MOD" ] || put "$STAGE/StatusbarPassengerContent.qml" "$PASS" "$PASS_MOD"
    say "PROGRESS 70"
    if [ "$CCENTER" = "$CENTER_MOD" ] || inlist "$CCENTER" $CENTER_NEWER; then
        echo "clock file already has the switches ($CCENTER); left as is"
    else
        put "$STAGE/StatusbarCenterContent.qml" "$CENTER" "$CENTER_MOD"
    fi
    say "PROGRESS 80"
    [ "$CPHONE" = "$PHONE_MOD" ] || put "$STAGE/PhoneStatusIcons.qml" "$PHONE" "$PHONE_MOD"
    say "PROGRESS 90"
    [ "$CSEAT" = "$SEAT_MOD" ] || put "$STAGE/TemperatureHeatedSeat.qml" "$SEAT" "$SEAT_MOD"
    [ "$CALERT" = "$ALERT_MOD" ] || put "$STAGE/StatusBarAlert.qml" "$ALERT" "$ALERT_MOD"
    icons_put || { icons_remove; die "could not install the tile icon"; }
else
    [ "$CSEAT" != "$SEAT_STOCK" ] && restore "$BK/factory-TemperatureHeatedSeat.qml" "$SEAT" "$SEAT_STOCK"
    [ "$CALERT" != "$ALERT_STOCK" ] && restore "$BK/factory-StatusBarAlert.qml" "$ALERT" "$ALERT_STOCK"
    [ "$CPHONE" != "$PHONE_STOCK" ] && restore "$BK/factory-PhoneStatusIcons.qml" "$PHONE" "$PHONE_STOCK"
    say "PROGRESS 60"
    [ "$CPASS" != "$PASS_STOCK" ] && restore "$BK/factory-StatusbarPassengerContent.qml" "$PASS" "$PASS_STOCK"
    say "PROGRESS 70"
    [ "$CENTER_RESTORE" = 1 ] && restore "$GBACKUP" "$CENTER" "$CENTER_STOCK"
    say "PROGRESS 80"
    if [ -e "$PAGE" ]; then
        cp -p "$PAGE" "$BK/prev-StatusBarIcons.qml" && DONE="$DONE $PAGE:$BK/prev-StatusBarIcons.qml"
        rm -f "$PAGE" || die "could not remove page"
    fi
    rm -rf "$CFG_DIR"
    rm -f "$BK"/prev-*
    icons_remove
fi
rm -f "$BK"/prev-*
[ -n "$STAGE" ] && rm -rf "$STAGE"

finish "$ACTION complete." 0
