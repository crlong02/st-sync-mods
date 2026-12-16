#!/bin/sh
# Runs from /fs/tmpfs. $1 = SyncMyMod folder on the USB stick.
D=$1
USBROOT=$(dirname "$D")
PATH=/fs/rwdata/dev:/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export PATH
FIFO=/fs/tmpfs/status
UI=0
if command -v instutility >/dev/null 2>&1; then
    instutility &
    UIPID=$!
    n=0
    while [ ! -p "$FIFO" ] && [ "$n" -lt 10 ]; do sleep 1; n=$((n + 1)); done
    [ -p "$FIFO" ] && kill -0 "$UIPID" 2>/dev/null && UI=1
fi
say() { [ "$UI" = 1 ] && kill -0 "$UIPID" 2>/dev/null && printf '%s\n' "$*" > "$FIFO"; }
rm -f /fs/tmpfs/ro-last.txt
sh "$D/job.sh"   # the job runs from the stick (it finds the stick by its own folder)
sync; sync
if [ "$UI" = 1 ]; then
    say "PROGRESS 100"
    M="Finished."
    [ -f /fs/tmpfs/ro-last.txt ] && read -r M < /fs/tmpfs/ro-last.txt
    say "$M Remove the USB to restart SYNC."
    while [ -e "$USBROOT/SyncMyMod" ]; do sleep 1; done
    if kill -0 "$UIPID" 2>/dev/null; then printf 'REBOOT\n' > "$FIFO" & sleep 8; fi
    shutdown -S reboot
fi
exit 0
