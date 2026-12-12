. "$(dirname "$0")/sim.sh"
CS=custom-settings-10p-v3.1-usb; G=gauges-10p-v0.15-usb; SBI=statusbar-icons-10p-v1.7.3-usb; MB=menubar-mods-10p-v1.3.1-usb; MM=mod-manager-10p-v6.7-usb
echo "### 11. backup stick v2, then wipe rwdata, then restore stick v2, then rerun installers"
new_truck s11; for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done
usb=$ROOT/usb/backup; rm -rf $usb; cp -r $RW/build/backup-mods-v2-usb $usb
sed -i "s#/fs/#$ROOT/fs/#g" $usb/SyncMyMod/autoinstall.sh; $SH $usb/SyncMyMod/autoinstall.sh >/dev/null 2>&1; echo "  backup rc=$? files=$(find $usb/mod-backup -type f | wc -l)"; tail -1 $ROOT/fs/tmpfs/status
grep -c live $usb/mod-backup/hashes.txt | sed 's/^/  live hashes: /'; grep -c backup $usb/mod-backup/hashes.txt | sed 's/^/  backup hashes: /'
rm -rf $ROOT/fs/rwdata/*
r=$ROOT/usb/restore; rm -rf $r; cp -r $RW/build/restore-mods-v2.1-usb $r; cp -r $usb/mod-backup $r/
sed -i "s#/fs/#$ROOT/fs/#g" $r/SyncMyMod/job.sh; $SH $r/SyncMyMod/job.sh >/dev/null 2>&1; echo "  restore rc=$?"; tail -1 $r/restore-report.txt; grep -E "SKIPPED|FAILED" $r/restore-report.txt | sed 's/^/  /'
for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done; state; mm_rows
run $SBI UNINSTALL; run $G UNINSTALL; run $MB UNINSTALL; run $CS UNINSTALL; state
