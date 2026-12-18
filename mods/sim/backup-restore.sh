. "$(dirname "$0")/sim.sh"
CS=custom-settings-10p-v3.1-usb; G=gauges-10p-v0.17.1-usb; SBI=statusbar-icons-10p-v1.8.1-usb; MB=menubar-mods-10p-v1.4.2-usb; MM=mod-manager-10p-v7.1.1-usb
echo "### 12. backup stick v3, then wipe rwdata, then restore stick v2.4, then rerun installers"
new_truck s11; for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done
usb=$ROOT/usb/backup; rm -rf $usb; cp -r $RW/build/backup-mods-v3-usb $usb
sed -i "s#/fs/#$ROOT/fs/#g" $usb/SyncMyMod/job.sh; $SH $usb/SyncMyMod/job.sh >/dev/null 2>&1; echo "  backup rc=$? files=$(find $usb/mod-backup -type f | wc -l)"; tail -1 $ROOT/fs/tmpfs/status
grep -c live $usb/mod-backup/hashes.txt | sed 's/^/  live hashes: /'; grep -c backup $usb/mod-backup/hashes.txt | sed 's/^/  backup hashes: /'
rm -rf $ROOT/fs/rwdata/*
r=$ROOT/usb/restore; rm -rf $r; cp -r $RW/build/restore-mods-v2.10-usb $r; cp -r $usb/mod-backup $r/
sed -i "s#/fs/#$ROOT/fs/#g" $r/SyncMyMod/job.sh; $SH $r/SyncMyMod/job.sh >/dev/null 2>&1; echo "  restore rc=$?"; tail -1 $r/restore-report.txt; grep -E "SKIPPED|FAILED" $r/restore-report.txt | sed 's/^/  /'
for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done; state; mm_rows
run $SBI UNINSTALL; run $G UNINSTALL; run $MB UNINSTALL; run $CS UNINSTALL; state

echo "### 13. backup v3 and restore v2.4 through their launchers, with a stand-in FMods progress screen"
for stick in backup-mods-v3-usb restore-mods-v2.10-usb; do
  new_truck s13; for p in $CS $MM $SBI $G $MB; do run $p INSTALL >/dev/null; done
  mkdir -p $ROOT/fs/rwdata/dev
  printf '#!/bin/sh\nmkfifo %s\nwhile :; do while read -r l; do echo "$l" >> %s; [ "$l" = REBOOT ] && exit 0; done < %s; done\n' $ROOT/fs/tmpfs/status $ROOT/screen.txt $ROOT/fs/tmpfs/status > $ROOT/fs/rwdata/dev/instutility
  chmod +x $ROOT/fs/rwdata/dev/instutility
  u=$ROOT/usb/stick; rm -rf $u; cp -r $RW/build/$stick $u
  [ "$stick" = restore-mods-v2.10-usb ] && cp -r $SIM/s11/usb/backup/mod-backup $u/
  for f in $u/SyncMyMod/*.sh; do sed -i -e "s#/fs/#$ROOT/fs/#g" -e 's#while \[ -e "\$USBROOT/SyncMyMod" \]; do sleep 1; done#:#' -e 's#shutdown -S reboot#echo REBOOTED >> '$ROOT'/screen.txt#' -e 's#sleep 8#sleep 1#' $f; done
  timeout 60 $SH $u/SyncMyMod/autoinstall.sh >/dev/null 2>&1; echo "  $stick rc=$?"
  echo "  screen: $(grep -v '^PROGRESS' $ROOT/screen.txt | tr '\n' '|')"
  echo "  progress: $(grep '^PROGRESS' $ROOT/screen.txt | cut -d' ' -f2 | tr '\n' ' ')"
  [ -d $u/mod-backup ] && echo "  backup files: $(find $u/mod-backup -type f | wc -l)"
done
