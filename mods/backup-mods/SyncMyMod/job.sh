#!/bin/sh
# backup-mods v3: READ-ONLY backup stick.
# v3: runs with the FMods progress screen (ui.sh starts it, like the restore stick); SYNC
#     restarts when you remove the USB.
# v2: also backs up the Mods button (menu bar) and the wireless-charging icon file.
# Copies every mod setting, the factory backups of Ford files our mods replace,
# and the currently installed mod files to this USB, with a hash list.
# Changes nothing on SYNC and does not restart it.

ST=/fs/tmpfs/status
say() { echo "$1" >> $ST; }

USB=""
D=$(dirname "$0" 2>/dev/null)
if [ -n "$D" ] && [ -f "$D/backupmods.marker" ]; then
  USB=$(cd "$D/.." && pwd)
fi
if [ -z "$USB" ]; then
  for u in /fs/usb0 /fs/usb1 /fs/usb2 /fs/usb3; do
    if [ -f "$u/SyncMyMod/backupmods.marker" ]; then USB=$u; break; fi
  done
fi
if [ -z "$USB" ]; then
  say "ERROR backup-mods: could not find the USB stick"
  exit 1
fi

OUT=$USB/mod-backup
mkdir -p $OUT/rwdata $OUT/installed
LOG=$OUT/log.txt
: > $LOG
H=/fs/mp/fordhmi
sha() { r=$(LD_LIBRARY_PATH=/fs/mp/usr/lib openssl dgst -sha256 "$1" 2>/dev/null) || return 1; echo "${r##* }"; }

say "DEV backup-mods v3 (read-only)"
say "Copying mod settings and backups to USB..."
say "PROGRESS 10"

# 1. settings + factory backups on /fs/rwdata (whole folders, small)
P=10
for d in gauge gauge-statusbar-10p statusbar-icons statusbar-icons-10p custom-settings-10p modmanager menubar-mods-10p rvc-button-10p; do
  P=$((P + 3)); say "PROGRESS $P"
  if [ -d "/fs/rwdata/$d" ]; then
    mkdir -p "$OUT/rwdata/$d"
    for f in "/fs/rwdata/$d"/*; do
      [ -f "$f" ] && cp "$f" "$OUT/rwdata/$d/" >> $LOG 2>&1 && echo "copied $f" >> $LOG
    done
  else
    echo "absent /fs/rwdata/$d" >> $LOG
  fi
done
[ -f /fs/rwdata/.ssh/authorized_keys ] && mkdir -p $OUT/rwdata/ssh && cp /fs/rwdata/.ssh/authorized_keys $OUT/rwdata/ssh/ >> $LOG 2>&1
say "PROGRESS 40"
say "Copying installed mod files..."
P=40

# 2. the files our mods install, as they are on the truck now
for f in $H/qml/hmihome/+10inchP/StatusbarCenterContent.qml \
         $H/qml/hmihome/+10inchP/StatusbarPassengerContent.qml \
         $H/imports/Hmi/Ford/PhoneStatusIcons.qml \
         $H/qml/hmisettings/+10inchP/Settings.qml \
         $H/qml/hmisettings/customsettings/Gauges.qml \
         $H/qml/hmisettings/customsettings/StatusBarIcons.qml \
         $H/qml/hmisettings/customsettings/ModManager.qml \
         $H/qml/hmisettings/customsettings/GaugeDash.qml \
         $H/qml/hmihome/components/+10inchP/TemperatureHeatedSeat.qml \
         $H/qml/hmitravellink/+10inchP/StatusBarAlert.qml \
         $H/imports/Hmi/Ford/+10inchP/MenuBar.qml \
         /fs/mp/scripts/fmods/mod-bridge.sh \
         /fs/mp/etc/installed_mods.txt /fs/mp/Version.inf; do
  P=$((P + 2)); [ "$P" -le 68 ] && say "PROGRESS $P"
  if [ -f "$f" ]; then
    n=$(echo "$f" | sed 's#^/fs/##; s#/#_#g')
    cp "$f" "$OUT/installed/$n" >> $LOG 2>&1
  else
    echo "absent $f" >> $LOG
  fi
done
ls -l $H/qml/hmisettings/customsettings > $OUT/installed/customsettings-ls.txt 2>&1
say "PROGRESS 70"
say "Checking files (hash list)..."

# 3. hash list of everything copied, plus the live files, to check a restore against
{
  echo "backup-mods v2 hash list"
  for f in $H/qml/hmihome/+10inchP/StatusbarCenterContent.qml $H/qml/hmihome/+10inchP/StatusbarPassengerContent.qml \
           $H/imports/Hmi/Ford/PhoneStatusIcons.qml $H/qml/hmisettings/+10inchP/Settings.qml \
           $H/qml/hmisettings/customsettings/Gauges.qml $H/qml/hmisettings/customsettings/StatusBarIcons.qml \
           $H/qml/hmisettings/customsettings/ModManager.qml $H/qml/hmisettings/customsettings/GaugeDash.qml \
           $H/qml/hmihome/components/+10inchP/TemperatureHeatedSeat.qml $H/qml/hmitravellink/+10inchP/StatusBarAlert.qml \
           $H/imports/Hmi/Ford/+10inchP/MenuBar.qml /fs/rwdata/modmanager/status.sh /fs/mp/scripts/fmods/mod-bridge.sh; do
    [ -f "$f" ] && echo "$(sha "$f")  live  $f"
  done
  for f in /fs/rwdata/gauge-statusbar-10p/* /fs/rwdata/statusbar-icons-10p/* /fs/rwdata/custom-settings-10p/* /fs/rwdata/menubar-mods-10p/* /fs/rwdata/rvc-button-10p/*; do
    [ -f "$f" ] && echo "$(sha "$f")  backup  $f"
  done
} > $OUT/hashes.txt 2>> $LOG
say "PROGRESS 95"

sync 2>/dev/null
echo "done" >> $LOG
sync 2>/dev/null
say "PROGRESS 100"
say "Done. Nothing on SYNC was changed."
echo "Backup done. Nothing on SYNC was changed." > /fs/tmpfs/ro-last.txt
exit 0
