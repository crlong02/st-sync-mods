#!/bin/sh
# custom-settings-10p v3.1: adds the FMods "Custom Settings" tile to the
# 10" portrait Settings screen (Connectivity tab) -> +10inchP/Settings.qml
# v2 fixes the page location (SYNC loads +10inchP files under the base URL).
# action.txt = INSTALL or UNINSTALL. INSTALL also upgrades v1 in place.
# v3.1: same mod as v3. The stick no longer carries Ford's Settings.qml: it carries
#       only this mod's changes (Settings.chg) and rebuilds the file from the stock
#       copy on SYNC, then checks it against the v3 hash.

HOME_DIR=${1:?usage: install.sh <SyncMyMod dir on USB>}
USB=$(dirname "$HOME_DIR")
PKG="$HOME_DIR/custom-settings-10p"
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export PATH

TARGET=/fs/mp/fordhmi/qml/hmisettings/+10inchP/Settings.qml
BACKUP_DIR=/fs/rwdata/custom-settings-10p
BACKUP="$BACKUP_DIR/Settings.qml"
STOCK_SHA=75e01a1c3c712df82bbddb688bfffb92144f465e755063062d35071deabcf3fd
MOD_SHA=4f0c65d8327048ee700215e59108acaa60c9843429724a354f4375d5aa5dfaf5
OLD_MOD_SHAS="f535e5ab53b726fc947321c1d6f3241ed377306f6ad876a97371a24ce717de2a abf08eea1671667f37d4d5746babc3024be07520ccb65001869b097be540ad48"

LOG="$USB/custom-settings-10p.log"
RUNLOG=/fs/tmpfs/custom-settings-10p.log
exec >> "$RUNLOG" 2>&1
echo "=== custom-settings-10p v3.1 $(date) ==="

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
is_old() { for s in $OLD_MOD_SHAS; do [ "$1" = "$s" ] && return 0; done; return 1; }

RW=0
finish() {
    if [ "$RW" = 1 ]; then remount_ro.sh || echo "WARNING: read-only remount failed"; fi
    sync; sync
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
fail() { echo "ERROR: $*"; say "ERROR $*"; finish "FAILED: $*" 1; }

ACTION=$(tr -d '\r\n ' < "$PKG/action.txt")
case "$ACTION" in INSTALL|UNINSTALL) ;; *) fail "action.txt must say INSTALL or UNINSTALL" ;; esac
say "DEV Custom Settings tile v3.1 - $ACTION"
say "$ACTION in progress. Keep USB connected."
say "PROGRESS 10"
command -v openssl >/dev/null 2>&1 || fail "openssl missing"

[ -f "$TARGET" ] && [ ! -L "$TARGET" ] || fail "Settings.qml not found on SYNC"
CUR=$(sha "$TARGET") || fail "cannot read Settings.qml"
echo "current=$CUR"

if [ "$ACTION" = INSTALL ]; then
    [ "$(sha "$PKG/Settings.chg")" = "@SHA:custom-settings-10p/Settings.chg@" ] || fail "package file damaged (Settings.chg)"
    if [ "$CUR" = "$MOD_SHA" ]; then finish "Already installed (v3)." 0
    elif [ "$CUR" = "$STOCK_SHA" ]; then echo "fresh install"
    elif is_old "$CUR"; then
        [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "upgrade needs the factory backup, which is missing"
        echo "upgrading to v3"
    else fail "Settings.qml changed by another mod - nothing changed"; fi
    # factory backup on /fs/rwdata, then rebuild the modded file in RAM from it
    mkdir -p "$BACKUP_DIR" || fail "cannot create backup folder"
    if [ "$(sha "$BACKUP")" != "$STOCK_SHA" ]; then
        cp -p "$TARGET" "$BACKUP" && [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "backup failed"
    fi
    STAGE=/fs/tmpfs/custom-settings-10p-Settings.qml
    build "$BACKUP" "$PKG/Settings.chg" "$STAGE" "$MOD_SHA" || fail "could not rebuild Settings.qml from the stock file"
else
    if [ "$CUR" = "$STOCK_SHA" ]; then finish "Already stock. Nothing to do." 0
    elif [ "$CUR" = "$MOD_SHA" ] || is_old "$CUR"; then
        [ "$(sha "$BACKUP")" = "$STOCK_SHA" ] || fail "factory backup missing"
    else fail "Settings.qml changed by something else - not touching it"; fi
fi

say "PROGRESS 30"
/bin/mount | while read dev on mp rest; do
    case "$dev" in /fs/images/overlay*) /bin/umount /fs/mp 2>/dev/null || { echo "overlay $dev busy (ModSync?): forcing it off; SYNC restarts at the end"; /bin/umount -f /fs/mp; } || exit 1 ;; esac
done || fail "cannot remove overlay mount"
RW=1
/bin/mount -uw /fs/mp || fail "cannot make /fs/mp writable"
[ "$(sha "$TARGET")" = "$CUR" ] || fail "file differs after remount"

say "PROGRESS 60"
if [ "$ACTION" = INSTALL ]; then
    cp "$STAGE" "$TARGET.tmp" && mv -f "$TARGET.tmp" "$TARGET" &&
        [ "$(sha "$TARGET")" = "$MOD_SHA" ] ||
        { rm -f "$TARGET.tmp"; cp -p "$BACKUP" "$TARGET"; fail "write failed (restored stock)"; }
else
    cp -p "$BACKUP" "$TARGET.tmp" && mv -f "$TARGET.tmp" "$TARGET" &&
        [ "$(sha "$TARGET")" = "$STOCK_SHA" ] || fail "restore failed"
fi
echo "$ACTION ok"

say "PROGRESS 100"
finish "$ACTION complete." 0
