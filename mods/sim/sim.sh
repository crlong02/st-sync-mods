#!/bin/bash
# Simulated SYNC for the stick installers. Each run gets a fake /fs tree; the
# installers are rewritten to use it and run under $SH (ksh or mksh).
set -u
# RW   = the mods/ folder (with build/ made by tools/build.py)
# BK   = a mod-backup folder made by the backup-mods v2 stick on YOUR truck. It holds
#        the stock Ford files the simulator starts from; they are not in this repo.
RW=${RW:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
BK=${BK:?set BK to a mod-backup folder from the backup-mods v2 stick}
SH=${SH:-ksh}
SIM=/tmp/sim
STUB=$SIM/stub
mkdir -p $STUB
printf '#!/bin/sh\nexit 0\n' > $STUB/remount_ro.sh; chmod +x $STUB/remount_ro.sh
printf '#!/bin/sh\n[ "$1" = "-uw" ] && exit 0\nexit 0\n' > $STUB/mount; chmod +x $STUB/mount
printf '#!/bin/sh\n[ "$SIM_BUSY" = 1 ] && [ "$1" != -f ] && { echo "umount: Resource busy" >&2; exit 1; }\nexit 0\n' > $STUB/umount; chmod +x $STUB/umount

H() { echo "$ROOT/fs/mp/fordhmi"; }
sha() { sha256sum "$1" 2>/dev/null | cut -c1-8; }

new_truck() {   # new_truck <name>: stock SYNC with the FMods jailbreak (custom settings folder, Media menu bar)
    ROOT=$SIM/$1; rm -rf $ROOT
    local h=$ROOT/fs/mp/fordhmi
    mkdir -p $h/qml/hmisettings/+10inchP $h/qml/hmisettings/customsettings $h/qml/hmihome/+10inchP \
             $h/qml/hmihome/components/+10inchP $h/qml/hmitravellink/+10inchP $h/imports/Hmi/Ford/+10inchP \
             $ROOT/fs/rwdata $ROOT/fs/tmpfs $ROOT/usb
    for m in day night; do mkdir -p $h/qml/themes/ford-10P-MY20/icons/$m/50x50/settings; done
    cp $BK/rwdata/custom-settings-10p/Settings.qml $h/qml/hmisettings/+10inchP/Settings.qml
    cp $BK/rwdata/gauge-statusbar-10p/factory-StatusbarCenterContent.qml $h/qml/hmihome/+10inchP/StatusbarCenterContent.qml
    cp $BK/rwdata/statusbar-icons-10p/factory-StatusbarPassengerContent.qml $h/qml/hmihome/+10inchP/StatusbarPassengerContent.qml
    cp $BK/rwdata/statusbar-icons-10p/factory-PhoneStatusIcons.qml $h/imports/Hmi/Ford/PhoneStatusIcons.qml
    cp $BK/rwdata/statusbar-icons-10p/factory-TemperatureHeatedSeat.qml $h/qml/hmihome/components/+10inchP/TemperatureHeatedSeat.qml
    cp $BK/rwdata/statusbar-icons-10p/factory-StatusBarAlert.qml $h/qml/hmitravellink/+10inchP/StatusBarAlert.qml
    cp $BK/rwdata/menubar-mods-10p/before-MenuBar.qml $h/imports/Hmi/Ford/+10inchP/MenuBar.qml
}

# run <stick dir under build/> <INSTALL|UNINSTALL>; prints the installer's last message
run() {
    local pkg=$1 act=$2 usb=$ROOT/usb/$1
    rm -rf $usb; cp -r $RW/build/$pkg $usb
    for a in $usb/SyncMyMod/*/action.txt; do printf '%s\r\n' "$act" > $a; done
    local inst=$usb/SyncMyMod/install.sh
    sed -i -e "s#/fs/#$ROOT/fs/#g" -e "s#/bin/mount#$STUB/mount#g" -e "s#/bin/umount#$STUB/umount#g" \
        -e 's#while \[ -e "\$USB" \]; do sleep 1; done#:#' -e 's#shutdown -S reboot#:#' -e 's#sleep 8#:#' $inst
    PATH=$STUB:$PATH $SH $inst $usb/SyncMyMod >/dev/null 2>&1
    local rc=$?
    local log=$(ls $usb/*.log 2>/dev/null | head -1)
    local msg=$(grep -v -E "PROGRESS|Remove USB" "$log" 2>/dev/null | tail -1 | sed 's/^.*20[0-9][0-9] //')
    echo "  [$act $pkg] rc=$rc  $msg"
}

state() {   # one line of short hashes for the files the mods touch
    local h=$(H)
    echo "  settings=$(sha $h/qml/hmisettings/+10inchP/Settings.qml) center=$(sha $h/qml/hmihome/+10inchP/StatusbarCenterContent.qml)" \
         "pass=$(sha $h/qml/hmihome/+10inchP/StatusbarPassengerContent.qml) phone=$(sha $h/imports/Hmi/Ford/PhoneStatusIcons.qml)" \
         "seat=$(sha $h/qml/hmihome/components/+10inchP/TemperatureHeatedSeat.qml) alert=$(sha $h/qml/hmitravellink/+10inchP/StatusBarAlert.qml)" \
         "menubar=$(sha $h/imports/Hmi/Ford/+10inchP/MenuBar.qml) status=$(sha $ROOT/fs/rwdata/modmanager/status.sh)"
    echo "  pages: $(ls $h/qml/hmisettings/customsettings | tr '\n' ' ')  icons: $(ls $h/qml/themes/ford-10P-MY20/icons/*/50x50/settings 2>/dev/null | grep -c png)"
}

# Mod Manager rows as the page would show them
mm_rows() {
    local s=$ROOT/mm-status.sh
    sed -e "s#/fs/#$ROOT/fs/#g" $ROOT/fs/rwdata/modmanager/status.sh > $s 2>/dev/null || { echo "  (no status.sh)"; return; }
    $SH $s 1 >/dev/null 2>&1
    grep -E "^Mods\|(Gauges|Status Bar|Custom Settings|Mods menu)" $ROOT/fs/tmpfs/modmanager.txt 2>/dev/null | cut -d'|' -f2-4 | sed 's/^/  row: /'
}
