#!/bin/sh
# menubar-mods-10p v1.5 (2026-12-17): "Mods" button on the 10" portrait bottom menu bar,
# between Media and Settings. Short press: Custom Settings. Long press: Gauge Dash.
#
# Changes one Ford file:
#   imports/Hmi/Ford/+10inchP/MenuBar.qml   (FMods "Media" version -> this mod)
# The FMods video mod already edited this file ("Audio" -> "Media"); this mod is built on
# that exact version and refuses anything else. Uninstall puts the FMods version back.
# Backup: /fs/rwdata/menubar-mods-10p/before-MenuBar.qml.
# v1.3.1: same mod as v1.3. The stick no longer carries any Ford file: it carries only
#   this mod's changes (MenuBar.chg) and rebuilds the file from the backup of the FMods
#   version on SYNC, then checks it against the v1.3 hash. A missing backup can no
#   longer be rebuilt from the stick.
# v1.1: on/off switch in Mod Manager (v6+ third-party registration):
#   settings /fs/rwdata/menubar-mods-10p/config.json  {"on":true|false}, padded to 128 bytes
#   registration /fs/rwdata/modmanager/mods.d/menubar-mods.conf (only if Mod Manager is installed)
# v1.2: wrench icon from the night-mode PNGs; long press from Home/projection goes via Settings.
# v1.3: long press also goes via Settings from Navigation or any see-through screen (Home is see-through with or without Android Auto).
# v1.4: Android Auto return test. Long press the Android Auto button to pick how a tap from a
#   Ford screen goes back to Android Auto: 0 = Ford (opens AA's launcher), 1 = back route,
#   2 = Android Auto domain. Saved in $BK/aa.json; log in $BK/aa-debug.txt (both rwdata,
#   pre-created here because QML can only write to a file that already exists).
# v1.4.2: the Android Auto log keeps its last 30 lines across restarts, with dates.
#   If the backup of the FMods file is missing (wiped from rwdata) and v1.3 is installed, it is
#   rebuilt from v1.3 with v13-to-original.chg (10 of Ford's lines) and checked against the
#   FMods hash before anything is written.
# v1.4.3: Mods from a Settings sub-page (e.g. the Wi-Fi list) returns to the Settings grid
#   first, then opens Custom Settings. The Mod Manager row gets its version from the
#   registration (version=v1.4.3), so Mod Manager's status script needs no update.
# v1.5: v1.4.3 plus the Mods hub: if Mod Manager v7 (ModsHub.qml) is installed, the Mods
#   button and the Settings "Custom Settings" tile open the hub; otherwise FMods' list.
# action.txt = INSTALL or UNINSTALL. Log: menubar-mods-10p.log on the stick.
# NOTE: never use | in ${var%%pat} - QNX's ksh reads it as "or".

HOME_DIR=${1:?usage: install.sh <SyncMyMod dir>}
USB=$(dirname "$HOME_DIR")
PKG="$HOME_DIR/menubar-mods-10p"
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:/fs/mp/scripts:$PATH
export PATH

H=/fs/mp/fordhmi
MB=$H/imports/Hmi/Ford/+10inchP/MenuBar.qml
BK=/fs/rwdata/menubar-mods-10p
SETTINGS=$H/qml/hmisettings/+10inchP/Settings.qml
WRENCH=$H/qml/themes/ford-10P-MY20/icons/night/50x50/settings/icon_mod_wrench_active.png
DASH=$H/qml/hmisettings/customsettings/GaugeDash.qml

MB_FMODS=47755494bacb02c32c80bce30f06bc5da24fef6e72d847f76a142219f999e978   # FMods "Media" version
MB_MOD=7998ea4572d85f134e500222d0b7453a6dd07a9715a3979366f6fe79a9d02da8     # this mod, v1.5
MB_V13=d715161788a599aadc0cf6408189a6ff93bceaa954b41a00695398f016c44053
MB_OLDS="9d27e3682ccf729030ab64ce0d499342bc67f27d31c63e5d72efccac0570f456 8beea6c65012b235931bba11a6872feee1c5a55e6d69b24a736b80a580188858 c430ccc725e7048396001ab85ba8b96709100e54c8e334b2352d114be6f3d4b1 d715161788a599aadc0cf6408189a6ff93bceaa954b41a00695398f016c44053 29c3537124d0f75a327a2b88bcb9bb1b0561aca5b502689f0d48749ecc84aff9 0e2a702a8dc0581cf38df86b117de30f53dade2463adae61e143e371e09fda8a c35a7d6ec59942f739dcec8c15047eb3decb6b4d556d16cf7e5d90a76c8699c5"   # v1, v1.1, v1.2, v1.3, v1.4/v1.4.1, v1.4.2 (on the truck), v1.4.3
CFG=$BK/config.json
AA_CFG=$BK/aa.json
AA_LOG=$BK/aa-debug.txt
MM_DIR=/fs/rwdata/modmanager
MM_CONF=$MM_DIR/mods.d/menubar-mods.conf
SETTINGS_CS3=4f0c65d8327048ee700215e59108acaa60c9843429724a354f4375d5aa5dfaf5 # custom-settings-10p v3

LOG="$USB/menubar-mods-10p.log"
RUNLOG=/fs/tmpfs/menubar-mods-10p.log
exec >> "$RUNLOG" 2>&1
echo "=== menubar-mods-10p v1.5 $(date) ==="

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

# write <source> <expected sha>: replace the menu bar file, verify, roll back on failure
write_mb() {
    cp -p "$MB" "$BK/prev-MenuBar.qml" || fail "cannot save a copy of the menu bar file"
    cp "$1" "$MB.tmp" && mv -f "$MB.tmp" "$MB" || {
        rm -f "$MB.tmp"; cp -p "$BK/prev-MenuBar.qml" "$MB"; fail "copy failed for MenuBar.qml"; }
    if [ "$(sha "$MB")" != "$2" ]; then
        cp -p "$BK/prev-MenuBar.qml" "$MB.tmp" && mv -f "$MB.tmp" "$MB"
        fail "verify failed for MenuBar.qml (previous file put back)"
    fi
    echo "wrote $MB"
}

@CHGLIB@
inlist() { x=$1; shift; for o in $*; do [ "$x" = "$o" ] && return 0; done; return 1; }

# settings file + Mod Manager registration (rwdata only, no remount needed)
rw_setup() {
    mkdir -p "$BK" || fail "cannot create $BK"
    if [ ! -f "$CFG" ]; then
        printf '%-128s' '{"on":true}' > "$CFG" || fail "cannot create settings file"
        echo "created $CFG"
    fi
    chmod 666 "$CFG"
    if [ ! -f "$AA_CFG" ]; then
        printf '%-128s' '{"aa":0}' > "$AA_CFG" || fail "cannot create Android Auto return setting"
        echo "created $AA_CFG"
    fi
    [ -f "$AA_LOG" ] || : > "$AA_LOG"
    chmod 666 "$AA_CFG" "$AA_LOG"
    if [ -d "$MM_DIR" ]; then
        mkdir -p "$MM_DIR/mods.d" && {
            echo "# Registered by menubar-mods-10p (Mods button on the bottom menu bar)"
            echo "id=menubar-mods"
            echo "label=Mods menu button"
            echo "version=v1.5"
            echo "settings=$CFG"
            echo "check=$CFG"
        } > "$MM_CONF.tmp" && mv -f "$MM_CONF.tmp" "$MM_CONF" && echo "registered with Mod Manager" ||
            echo "WARNING: could not register with Mod Manager"
    else
        echo "NOTE: Mod Manager not installed; no on/off row"
    fi
}
rw_remove() {
    rm -f "$MM_CONF" "$MM_CONF.tmp" && echo "unregistered from Mod Manager"
    rm -f "$CFG" "$AA_CFG" "$AA_LOG"
}

ACTION=$(tr -d '\r\n ' < "$PKG/action.txt")
case "$ACTION" in INSTALL|UNINSTALL) ;; *) fail "action.txt must say INSTALL or UNINSTALL" ;; esac
say "DEV Mods menu button (portrait) v1.5 - $ACTION"
say "Keep the USB in until it says complete."
say "PROGRESS 5"

# --- preflight (nothing written yet) ----------------------------------------
[ -f "$MB" ] || fail "menu bar file not found"
CMB=$(sha "$MB") || fail "cannot read the menu bar file"
echo "menu bar: $CMB"
[ "$(sha "$PKG/MenuBar.chg")" = "@SHA:menubar-mods-10p/MenuBar.chg@" ] || fail "package file damaged (MenuBar.chg)"
[ "$(sha "$PKG/v13-to-original.chg")" = "@SHA:menubar-mods-10p/v13-to-original.chg@" ] || fail "package file damaged (v13-to-original.chg)"

if [ "$ACTION" = INSTALL ]; then
    case "$CMB" in
        "$MB_MOD") rw_setup; finish "Already installed." 0 ;;
        "$MB_FMODS") ;;
        *) inlist "$CMB" $MB_OLDS || fail "menu bar file is not the expected FMods version (another mod changed it?)" ;;
    esac
    [ "$(sha "$SETTINGS")" = "$SETTINGS_CS3" ] || { echo "NOTE: Settings.qml is not custom-settings v3; a short press will only open Settings"; say "Note: Custom Settings v3 not found."; }
    [ -f "$WRENCH" ] || { echo "NOTE: wrench icon not found; the button will show its label only"; say "Note: wrench icon not found."; }
    [ -f "$DASH" ] || echo "NOTE: Gauge Dash not installed; long press does nothing"
    mkdir -p "$BK" || fail "cannot create $BK"
    if [ "$(sha "$BK/before-MenuBar.qml" 2>/dev/null)" != "$MB_FMODS" ]; then
        if [ "$CMB" = "$MB_V13" ]; then
            build "$MB" "$PKG/v13-to-original.chg" "$BK/before-MenuBar.qml.tmp" "$MB_FMODS" &&
                mv -f "$BK/before-MenuBar.qml.tmp" "$BK/before-MenuBar.qml" ||
                { rm -f "$BK/before-MenuBar.qml.tmp"; fail "the backup is missing and could not be rebuilt from v1.3"; }
            echo "rebuilt the missing backup of the FMods menu bar from v1.3"
            say "Rebuilt the missing backup."
        else
            cp -p "$MB" "$BK/before-MenuBar.qml" && [ "$(sha "$BK/before-MenuBar.qml")" = "$MB_FMODS" ] || fail "backup failed (an older version is installed and the backup is missing?)"
            echo "backed up $MB"
        fi
    fi
    STAGE=/fs/tmpfs/menubar-mods-10p-MenuBar.qml
    build "$BK/before-MenuBar.qml" "$PKG/MenuBar.chg" "$STAGE" "$MB_MOD" || fail "could not rebuild the menu bar file"
else
    case "$CMB" in
        "$MB_FMODS") rw_remove; finish "Not installed. Nothing to do." 0 ;;
        "$MB_MOD") ;;
        *) inlist "$CMB" $MB_OLDS || fail "menu bar file was changed by something else; not touching it" ;;
    esac
    mkdir -p "$BK" || fail "cannot create $BK"
    if [ "$(sha "$BK/before-MenuBar.qml" 2>/dev/null)" != "$MB_FMODS" ]; then
        fail "the backup of the original menu bar file is missing; cannot uninstall safely"
    fi
fi

# --- make /fs/mp writable (same method as the FMods installers) -------------
say "PROGRESS 30"
/bin/mount | while read dev on mp rest; do
    case "$dev" in /fs/images/overlay*) /bin/umount /fs/mp 2>/dev/null || { echo "overlay $dev busy (ModSync?): forcing it off; SYNC restarts at the end"; /bin/umount -f /fs/mp; } || exit 1 ;; esac
done || fail "cannot remove overlay mount"
RW=1
/bin/mount -uw /fs/mp || fail "cannot make /fs/mp writable"
[ "$(sha "$MB")" = "$CMB" ] || fail "underlying menu bar file differs after remount"
say "PROGRESS 60"

if [ "$ACTION" = INSTALL ]; then
    write_mb "$STAGE" "$MB_MOD"
    rm -f "$STAGE"
    rw_setup
else
    write_mb "$BK/before-MenuBar.qml" "$MB_FMODS"
    rw_remove
fi
rm -f "$BK/prev-MenuBar.qml"
say "PROGRESS 90"
finish "$ACTION complete." 0
