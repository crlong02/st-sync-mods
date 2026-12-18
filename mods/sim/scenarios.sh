. "$(dirname "$0")/sim.sh"
CS=custom-settings-10p-v3.1-usb; G=gauges-10p-v0.17.1-usb; SBI=statusbar-icons-10p-v1.8.1-usb; MB=menubar-mods-10p-v1.5-usb; MM=mod-manager-10p-v7.1.1-usb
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
echo "### 7. upgrade: truck on Gauges v0.14 + Status Bar Icons v1.7.2 + Mod Manager v6.6, then Gauges v0.15.2, then Status Bar Icons v1.7.5"
new_truck s7
for p in $CS gauges-10p-v0.14-usb statusbar-icons-10p-v1.7.2-usb mod-manager-10p-v6.6-usb $MB; do run $p INSTALL; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $SBI INSTALL; run $MM INSTALL; state
echo "  wifi-debug.txt: $(wc -c < $ROOT/fs/rwdata/gauge/wifi-debug.txt 2>/dev/null) bytes"
echo "### 8. upgrade, other order: v0.14 truck, Status Bar Icons v1.7.5 first, then Gauges v0.15.2; then uninstall both"
new_truck s8
for p in $CS mod-manager-10p-v6.6-usb gauges-10p-v0.14-usb statusbar-icons-10p-v1.7.2-usb; do run $p INSTALL; done
run $SBI INSTALL; state; mm_rows; run $G INSTALL; state; mm_rows
run $G UNINSTALL; run $SBI UNINSTALL; state
echo "### 9. Cory's truck (Dec 16): v0.14 era sticks, then Gauges v0.15, Mods button v1.4.1, Mod Manager v6.8; then the new sticks"
new_truck s9
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb; do run $p INSTALL; done; state; mm_rows
echo "  -> Gauges v0.15.2, Mods button v1.4.2, Mod Manager v6.10"
for p in $G $MB $MM; do run $p INSTALL; done; state; mm_rows
echo "  -> rerun all + Status Bar Icons v1.7.5"
for p in $G $MB $MM $SBI; do run $p INSTALL; done; state; mm_rows
echo "### 10. same truck, other order: Mod Manager v6.10 first, then Status Bar Icons v1.7.5 (updates the clock), then Gauges v0.15.3"
new_truck s10
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb; do run $p INSTALL; done
for p in $MM $SBI; do run $p INSTALL; done; state; mm_rows; run $G INSTALL; state; mm_rows
echo "### 11. uninstall everything from 9"
ROOT=$SIM/s9; for p in $G $SBI $MB $MM $CS; do run $p UNINSTALL; done; state
echo "  leftovers on rwdata: $(cd $ROOT/fs/rwdata && find . -type f | grep -v -E 'factory-|before-|/Settings.qml$' | tr '\n' ' ')"
echo "### 14. Cory's truck now (Dec 16 pm): Gauges v0.15.1 + Mods button v1.4.2 + status 6.8; then Gauges v0.15.3"
new_truck s14
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $G INSTALL; run $SBI INSTALL; run $MM INSTALL
echo "### 15. truck after v0.15.2 (expected Dec 17): then Gauges v0.15.3, Status Bar Icons v1.7.5 rerun"
new_truck s15
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.2-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $G INSTALL; run $SBI INSTALL; run $MM INSTALL; state; mm_rows
echo "  uninstall Gauges v0.15.3:"; run $G UNINSTALL; state
echo "### 16. truck now (Dec 17): Gauges v0.15.3; then Gauges v0.15.4, rerun, Status Bar Icons v1.7.6, Mod Manager v6.12"
new_truck s16
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.3-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $G INSTALL; run $SBI INSTALL; run $MM INSTALL; state; mm_rows
echo "### 17. truck now (Dec 17 pm): Gauges v0.15.4 + Mods button v1.4.2; then Mods button v1.4.3, rerun, uninstall, reinstall"
new_truck s17
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.3-usb $G; do run $p INSTALL >/dev/null; done; state; mm_rows
run $MB INSTALL; state; mm_rows; run $MB INSTALL; run $MB UNINSTALL; state; mm_rows; run $MB INSTALL; state; mm_rows
echo "### 18. truck after today (Gauges v0.15.4, Mods button v1.4.2, Mod Manager v6.12): Mod Manager v7.0, Mods button v1.5, reruns, uninstall MM, reinstall"
new_truck s18
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.3-usb $G; do run $p INSTALL >/dev/null; done; state; mm_rows
run $MM INSTALL; run $MB INSTALL; state; mm_rows; ls $ROOT/fs/mp/fordhmi/qml/hmisettings/ModsHub.qml >/dev/null 2>&1 && echo "  hub present"
run $MM INSTALL; run $MB INSTALL; run $G INSTALL; run $SBI INSTALL; state; mm_rows
run $MM UNINSTALL; [ -e $ROOT/fs/mp/fordhmi/qml/hmisettings/ModsHub.qml ] && echo "  hub still there!" || echo "  hub removed"
run $MM INSTALL; state; mm_rows
echo "### 19. truck now (Mod Manager v7.0, Mods button v1.5) -> Mod Manager v7.0.1, rerun, uninstall"
new_truck s19
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.3-usb $G mod-manager-10p-v7.0-usb $MB; do run $p INSTALL >/dev/null; done; state; mm_rows
run $MM INSTALL; run $MM INSTALL; state; mm_rows; run $MM UNINSTALL; [ -e $ROOT/fs/mp/fordhmi/qml/hmisettings/ModsHub.qml ] && echo "  hub still there!" || echo "  hub removed"; run $MM INSTALL
echo "### 20. truck tonight (Gauges v0.15.4, Mod Manager v7.0.1, Mods button v1.5) -> Gauges v0.16, then SBI v1.7.7 and Mod Manager v7.0.2, reruns"
new_truck s20
for p in $CS mod-manager-10p-v6.6-usb statusbar-icons-10p-v1.7.2-usb gauges-10p-v0.14-usb menubar-mods-10p-v1.3.1-usb gauges-10p-v0.15-usb menubar-mods-10p-v1.4.1-usb mod-manager-10p-v6.8-usb gauges-10p-v0.15.1-usb menubar-mods-10p-v1.4.2-usb gauges-10p-v0.15.3-usb gauges-10p-v0.15.4-usb mod-manager-10p-v7.0-usb $MB mod-manager-10p-v7.0.1-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $SBI INSTALL; run $MM INSTALL; run $G INSTALL; state; mm_rows
run $G UNINSTALL; state; mm_rows; run $G INSTALL; state
echo "### 21. truck this morning (Gauges v0.16, SBI v1.7.7, Mod Manager v7.0.2) -> Gauges v0.16.1, then SBI v1.7.8 and Mod Manager v7.0.3, reruns"
new_truck s21
for p in $CS mod-manager-10p-v6.6-usb gauges-10p-v0.15.4-usb mod-manager-10p-v7.0.1-usb $MB gauges-10p-v0.16-usb statusbar-icons-10p-v1.7.7-usb mod-manager-10p-v7.0.2-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $SBI INSTALL; run $MM INSTALL; run $G INSTALL; state; mm_rows
run $G UNINSTALL; state; mm_rows; run $G INSTALL; state; mm_rows
echo "### 22. truck now (Gauges v0.16.1, SBI v1.7.8, Mod Manager v7.0.3) -> Gauges v0.17, Mod Manager v7.1, SBI v1.8, reruns, uninstall"
new_truck s22
for p in $CS mod-manager-10p-v6.6-usb gauges-10p-v0.15.4-usb mod-manager-10p-v7.0.1-usb $MB gauges-10p-v0.16-usb statusbar-icons-10p-v1.7.7-usb mod-manager-10p-v7.0.2-usb gauges-10p-v0.16.1-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; ls -l "$ROOT/fs/rwdata/gauge/lag.txt" 2>/dev/null | awk '{print "  lag.txt", $5}'
run $MM INSTALL; run $SBI INSTALL; run $G INSTALL; run $MM INSTALL; state; mm_rows
run $G UNINSTALL; state; mm_rows
echo "### 23. truck now (Gauges v0.17, Mod Manager v7.1) -> Gauges v0.17.1, Mod Manager v7.1.1, reruns"
new_truck s23
for p in $CS mod-manager-10p-v6.6-usb gauges-10p-v0.15.4-usb mod-manager-10p-v7.0.1-usb $MB gauges-10p-v0.16-usb statusbar-icons-10p-v1.7.7-usb mod-manager-10p-v7.0.2-usb gauges-10p-v0.16.1-usb gauges-10p-v0.17-usb mod-manager-10p-v7.1-usb; do run $p INSTALL >/dev/null; done; state; mm_rows
run $G INSTALL; state; mm_rows; run $MM INSTALL; run $SBI INSTALL; run $G INSTALL; state; mm_rows
