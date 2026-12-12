. "$(dirname "$0")/sim.sh"
CS=custom-settings-10p-v3.1-usb; G=gauges-10p-v0.15-usb; SBI=statusbar-icons-10p-v1.7.3-usb; MB=menubar-mods-10p-v1.3.1-usb; MM=mod-manager-10p-v6.7-usb
echo "### 1. fresh truck: Custom Settings, Mod Manager, Status Bar Icons, Gauges, Mods button"
new_truck s1
for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done; state; mm_rows
echo "### 1b. rerun every stick"
for p in $CS $MM $SBI $G $MB; do run $p INSTALL; done
echo "### 2. fresh truck, other order: Custom Settings, Gauges, Mods button, Status Bar Icons, Mod Manager"
new_truck s2
for p in $CS $G $MB $SBI $MM; do run $p INSTALL; done; state; mm_rows
echo "### 3. Gauges alone (with Custom Settings + Mod Manager)"
new_truck s3; for p in $CS $MM $G; do run $p INSTALL; done; state; mm_rows
echo "### 4. Status Bar Icons alone (with Custom Settings + Mod Manager)"
new_truck s4; for p in $CS $MM $SBI; do run $p INSTALL; done; state; mm_rows
echo "### 5. from 1: uninstall Gauges (clock file must stay), then Status Bar Icons (clock file back to stock)"
ROOT=$SIM/s1; run $G UNINSTALL; state; mm_rows; run $SBI UNINSTALL; state
echo "### 6. from 2: uninstall Status Bar Icons first (clock stays for Gauges), then Gauges, Mods button, Mod Manager, Custom Settings"
ROOT=$SIM/s2; run $SBI UNINSTALL; state; run $G UNINSTALL; run $MB UNINSTALL; run $MM UNINSTALL; run $CS UNINSTALL; state
echo "  leftovers on rwdata: $(cd $ROOT/fs/rwdata && find . -type f | grep -v -E 'factory-|before-|/Settings.qml$' | tr '\n' ' ')"
echo "### 7. upgrade: truck on Gauges v0.14 + Status Bar Icons v1.7.2 + Mod Manager v6.6, then Gauges v0.15, then Status Bar Icons v1.7.3"
new_truck s7
for p in $CS gauges-10p-v0.14-usb statusbar-icons-10p-v1.7.2-usb mod-manager-10p-v6.6-usb $MB; do run $p INSTALL; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $SBI INSTALL; run $MM INSTALL; state
echo "  wifi-debug.txt: $(wc -c < $ROOT/fs/rwdata/gauge/wifi-debug.txt 2>/dev/null) bytes"
echo "### 8. upgrade, other order: v0.14 truck, Status Bar Icons v1.7.3 first, then Gauges v0.15; then uninstall both"
new_truck s8
for p in $CS mod-manager-10p-v6.6-usb gauges-10p-v0.14-usb statusbar-icons-10p-v1.7.2-usb; do run $p INSTALL; done
run $SBI INSTALL; state; mm_rows; run $G INSTALL; state; mm_rows
run $G UNINSTALL; run $SBI UNINSTALL; state
