#!/bin/sh
# mod-manager-10p v7.1.1 (v7.1.1: status.sh knows gauges v0.17.1. v7.1: page and hub colors follow the theme; status.sh knows gauges v0.17. v7.0.3: status.sh knows gauges v0.16.1. v7.0.2: status.sh knows gauges v0.16. v7.0.1: hub tabs sit right under the title; System names the ModSync overlay.
#   v7.0: Mods hub: ModsHub.qml, a tabbed page the Mods button v1.5 opens; ModManager.qml
#   v7 draws the hub's Installed and System tabs; status.sh 7.0. 6.12/status.sh 6.11: knows gauges v0.15.4; 6.10: knows gauges v0.15.3; 6.9: knows gauges v0.15.2; 6.8: knows gauges v0.15.1, every mod of ours shows its version; 6.6: knows gauges v0.15; 6.5: the clock file is shared with Status Bar Icons): adds a "Mod Manager" page to the FMods Custom Settings menu.
#   ModManager.qml -> /fs/mp/fordhmi/qml/hmisettings/customsettings/
#   ModsHub.qml    -> /fs/mp/fordhmi/qml/hmisettings/ (v7: the Mods hub; not a Custom Settings page itself)
#   status.sh      -> /fs/rwdata/modmanager/
#   icon_mod_wrench_*.png -> themes/ford-10P-MY20/icons/{day,night}/50x50/settings/ (new files)
# Both are NEW files (no factory file is replaced). action.txt = INSTALL or UNINSTALL.

HOME_DIR=${1:?usage: install.sh <SyncMyMod dir on USB>}
USB=$(dirname "$HOME_DIR")
PKG="$HOME_DIR/mod-manager-10p"
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export PATH

PAGE_DIR=/fs/mp/fordhmi/qml/hmisettings/customsettings
PAGE="$PAGE_DIR/ModManager.qml"
HUB=/fs/mp/fordhmi/qml/hmisettings/ModsHub.qml
HUB_SHA=d6c79bad8d8797156c30a325d81006c488cd285b7ca6585cbf1f59ddd4e5a13b
OLD_HUB_SHAS="e32df853c6e142ae7b7a462cc7813609e37a53e62f31551253293a87f943809a 3a9a7b31ae9fad669ebad7a6c5f65e504fa1c3be53ad3ff97a05354c92c0e7f2"   # v7.0
SCRIPT_DIR=/fs/rwdata/modmanager
SCRIPT="$SCRIPT_DIR/status.sh"
PAGE_SHA=b97b3552dc913c5dc6fad20c51b8c10de5779f26b04635cbdac19a7ec54daaed
OLD_PAGE_SHAS="96f3ab4d35dc8a31189f6a2406040116d13d9b17a59fca255d5b1760cab48284 bb28a6148eb3db3d707d3e8a28f06fe82f881b9672246765331e06e28faf5ef6 6c86fcddbb617e1ef79b7459d69539a3295a697e38cc605f101f977ba8f5236b 9c8dbb8ce8b1454df0f9e3a27f0c7b93a6380f6e057fd7f20523231fcc7587eb a01d8a5bdd7de31cfbfbc84125bae9f396a7cf404d87c20ec8a190e11f275e0e 592deef57faf87d9dd214cc06c28531afee6fa32d80466113ef6c66cc54b64df 24f63b6c360e4c8e6010da2d49466a6909442a65a8a06503e5a64f69bf87bbbc 4f9ccd14e0316edb3de44ef8c2709932d134c34f5b732dd930fab7c1a8405b9c 6f0d0bede863db7c9eadd051adf2d32360a3a57e91c45bd56505648e93afda76 8a9639a242ba8613ceac27e2cd027e1b03a2d8ffc4bc8dd2297a26a152652ad1 f13513c17bdfbdb73d26e2d23eeb7810cf86c4311dfb860e1943fddf57723278"
SCRIPT_SHA=b6d9ae5a2a8da515be36cad7efd9d3431f507b1fd6e5e13353b4e376919357ad
OLD_SCRIPT_SHAS="336f18bcf1c42f37277d8c09d102146868b013ecea18549a05341b5c60a7002c 9de5894dfadbe6b50eb59bdad584b4ae7cd7b269487e98f9a208c38070520b62 a09bc89c0c94bf9be6edec69f690fa91bab3538a8ea713d7691a41d6a0dae9e8 e2f6dfba15b73586658e6a251630de8a38891e5c0f67db088b1c7071610db8af a3c9608a07a4a5fe706e82585cd876cde98a2272cee916bcddc9981f02f29b04 0f08e8da9600cd9271a8acee09166f6c5368cf42633d48c88701de5303edcc8c c6b7f4db590b8b2d0aa135dd4bf25be5536d098896e5770bbec7495c68278049 c53536efa2ce0779dccfcddbcd5c204a38d5830c3b3435306355aebfc7c4d834 17a14c42b3246d95c758f3cfdf9bcf1dea3d56721535133a979585f7065cde1c 08d17a0332003aeca0ea1db221bec11aac808d280fa5698c4efa4889ce146637 5721137243566795f02cc594ed3a3a1743d152ef6b1c5b6413a00f9237dfeb3d 22c94c138823abb917eca7fb91fbcdd4bb4e8fa5873f8c46d03af648869d459c 9ff49ffb89e7709dbf6f7b86cef1f9fe26fc961b5ab974bfbee6cb97e1324172 09a19ebca18c41dcbfc968c47cda6f70b9ccf8aef4775d51978127218685efbd dcce910affaff590cb9dc2670dfaa5b4be7becac6918c0478e79c7236bd11c7f 9ece0dab05b5ddaf3ce3316d7174e573789b366f409fac8ff3c53cab40c3ca86 073748f55a899342fd9b0e692a7e58f50a197073e0335eb5c1d9b108d611b541 e33d2560e4c3b0bd6ba8d8c7e5c560fae5cd7f1582c25047ddf4a0b1611c29b4 f37f9c1b5669fcf1bc12aa6fe3469b315e567eef0e576997322c5e0dd92a7e34 5a394bf1e78dc8d644290d9702a3bfe563bfce59e9d30cc33ac42e64d6fb3454 cd0c946b118c0861517691424cd209c0f1023602df0981cda3b1e5c0f4d59eaa 537bfd074a675ec32f168c2e7d6c9bb02e9e939fa71b3075acaa0f7341eb0486 41fca9d33a751c75c4380de407587b7654d099ad5ed47f2a465969d3ee2f8d34 a8fde94e67b9a83abae91f6011ec52297eda788de2e374e4c1bb52f1e5d8e3a6"

LOG="$USB/mod-manager-10p.log"
RUNLOG=/fs/tmpfs/mod-manager-10p.log
exec >> "$RUNLOG" 2>&1
echo "=== mod-manager-10p v7.1.1 $(date) ==="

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
finish() {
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
fail() { echo "ERROR: $*"; say "ERROR $*"; finish "FAILED: $*" 1; }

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


ACTION=$(tr -d '\r\n ' < "$PKG/action.txt")
case "$ACTION" in INSTALL|UNINSTALL) ;; *) fail "action.txt must say INSTALL or UNINSTALL" ;; esac
say "DEV Mod Manager page v7.1.1 - $ACTION"
say "$ACTION in progress. Keep USB connected."
say "PROGRESS 10"

command -v openssl >/dev/null 2>&1 || fail "openssl missing"

# --- preflight -------------------------------------------------------------
if [ "$ACTION" = INSTALL ]; then
    [ -d "$PAGE_DIR" ] || fail "Custom Settings folder not found (FMods Custom Settings mod missing)"
    [ "$(sha "$PKG/ModManager.qml")" = "$PAGE_SHA" ] || fail "package copy of ModManager.qml damaged"
    [ "$(sha "$PKG/status.sh")" = "$SCRIPT_SHA" ] || fail "package copy of status.sh damaged"
    [ "$(sha "$PKG/ModsHub.qml")" = "$HUB_SHA" ] || fail "package copy of ModsHub.qml damaged"
    if [ -e "$HUB" ]; then
        got=$(sha "$HUB"); ok=0
        for w in $HUB_SHA $OLD_HUB_SHAS; do [ "$got" = "$w" ] && ok=1; done
        [ "$ok" = 1 ] || fail "a different ModsHub.qml is already there - not overwriting"
    fi
    icons_pkg_ok || fail "package icons damaged"
    icons_state; [ $? = 2 ] && fail "an icon file with our name but other content exists - not overwriting"
    if [ -e "$PAGE" ]; then
        got=$(sha "$PAGE"); ok=0
        for w in $PAGE_SHA $OLD_PAGE_SHAS; do [ "$got" = "$w" ] && ok=1; done
        [ "$ok" = 1 ] || fail "a different ModManager.qml is already there - not overwriting"
    fi
    if [ "$(sha "$PAGE")" = "$PAGE_SHA" ] && [ "$(sha "$SCRIPT")" = "$SCRIPT_SHA" ] && [ "$(sha "$HUB")" = "$HUB_SHA" ] && icons_state; then
        finish "Already installed." 0
    fi
else
    for f in "$PAGE" "$SCRIPT"; do
        if [ -e "$f" ]; then
            got=$(sha "$f"); ok=0
            if [ "$f" = "$SCRIPT" ]; then for w in $SCRIPT_SHA $OLD_SCRIPT_SHAS; do [ "$got" = "$w" ] && ok=1; done
            else for w in $PAGE_SHA $OLD_PAGE_SHAS; do [ "$got" = "$w" ] && ok=1; done; fi
            [ "$ok" = 1 ] || fail "$f was changed by something else - not deleting it"
        fi
    done
    if [ -e "$HUB" ]; then
        got=$(sha "$HUB"); ok=0
        for w in $HUB_SHA $OLD_HUB_SHAS; do [ "$got" = "$w" ] && ok=1; done
        [ "$ok" = 1 ] || fail "$HUB was changed by something else - not deleting it"
    fi
    icons_state; IST=$?
    [ -e "$PAGE" ] || [ -e "$SCRIPT" ] || [ -e "$HUB" ] || [ "$IST" = 0 ] || finish "Already uninstalled." 0
fi

say "PROGRESS 40"
# status.sh lives on /fs/rwdata (normally writable)
if [ "$ACTION" = INSTALL ]; then
    mkdir -p "$SCRIPT_DIR" && cp "$PKG/status.sh" "$SCRIPT" && chmod 755 "$SCRIPT" &&
        [ "$(sha "$SCRIPT")" = "$SCRIPT_SHA" ] || fail "could not install status.sh"
else
    rm -f "$SCRIPT" || fail "could not remove status.sh"
fi

# --- the page lives on /fs/mp: make it writable (same method as FMods) ------
say "PROGRESS 60"
/bin/mount | while read dev on mp rest; do
    case "$dev" in /fs/images/overlay*) /bin/umount /fs/mp 2>/dev/null || { echo "overlay $dev busy (ModSync?): forcing it off; SYNC restarts at the end"; /bin/umount -f /fs/mp; } || exit 1 ;; esac
done || fail "cannot remove overlay mount"
RW=1
/bin/mount -uw /fs/mp || fail "cannot make /fs/mp writable"

if [ "$ACTION" = INSTALL ]; then
    [ -d "$PAGE_DIR" ] || fail "Custom Settings folder missing after remount"
    cp "$PKG/ModManager.qml" "$PAGE.tmp" && mv -f "$PAGE.tmp" "$PAGE" &&
        [ "$(sha "$PAGE")" = "$PAGE_SHA" ] || { rm -f "$PAGE.tmp" "$PAGE"; fail "could not install ModManager.qml"; }
    cp "$PKG/ModsHub.qml" "$HUB.tmp" && mv -f "$HUB.tmp" "$HUB" &&
        [ "$(sha "$HUB")" = "$HUB_SHA" ] || { rm -f "$HUB.tmp" "$HUB"; fail "could not install ModsHub.qml"; }
    say "PROGRESS 80"
    icons_put || { icons_remove; fail "could not install the tile icon"; }
else
    rm -f "$PAGE" || fail "could not remove ModManager.qml"
    rm -f "$HUB" || fail "could not remove ModsHub.qml"
    icons_remove
fi

finish "$ACTION complete." 0
