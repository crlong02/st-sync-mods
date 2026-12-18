#!/bin/sh
# restore-mods v2: puts mod settings and factory backups back on /fs/rwdata
# from a mod-backup/ folder (made by the backup-mods stick) at the root of
# this USB. Never touches /fs/mp (Ford's files and the mods themselves) and
# never restarts SYNC. Reinstall mods with their own sticks.
#
# SyncMyMod/restore-mode.txt:
#   MISSING (default)  only put back files that are missing on the truck
#   ALL                also overwrite settings that exist (never factory backups)
# v2.1: also knows Mod Manager status.sh v6.6.
# v2.2: knows status.sh v6.7 and v6.8.
# v2.3: also knows status.sh v6.9.
# v2.4: also knows status.sh v6.10.
# v2.5: also knows status.sh v6.11.
# v2.6: also knows status.sh v7.0 and v7.0.1.
# v2.10: also knows status.sh v7.1.1.
# v2.9: also knows status.sh v7.1.
# v2.8: also knows status.sh v7.0.3.
# v2.7: also knows status.sh v7.0.2.
# v2: knows the Mods button (menu bar) backup and config, the wireless-charging icon
#     backup, and Mod Manager status.sh v6.2-sbifix to v6.5.

ST=/fs/tmpfs/status
say() { echo "$1" >> $ST; }

USB=""
D=$(dirname "$0" 2>/dev/null)
if [ -n "$D" ] && [ -f "$D/restoremods.marker" ]; then
  USB=$(cd "$D/.." && pwd)
fi
if [ -z "$USB" ]; then
  for u in /fs/usb0 /fs/usb1 /fs/usb2 /fs/usb3; do
    if [ -f "$u/SyncMyMod/restoremods.marker" ]; then USB=$u; break; fi
  done
fi
if [ -z "$USB" ]; then
  say "ERROR restore-mods: could not find the USB stick"
  exit 1
fi

B=$USB/mod-backup
REP=$USB/restore-report.txt
: > $REP
note() { echo "$*" >> $REP; }
sha() { r=$(LD_LIBRARY_PATH=/fs/mp/usr/lib openssl dgst -sha256 "$1" 2>/dev/null) || return 1; echo "${r##* }"; }

say "DEV restore-mods v2.10"
say "PROGRESS 10"

if [ ! -d "$B/rwdata" ]; then
  note "No mod-backup/rwdata folder on this stick. Copy the mod-backup folder from your PC to the root of the stick."
  say "ERROR No mod-backup folder on this stick (see restore-report.txt)"
  say "PROGRESS 100"
  exit 1
fi
command -v openssl >/dev/null 2>&1 || { note "openssl missing"; say "ERROR openssl missing"; exit 1; }

MODE=MISSING
[ -f "$USB/SyncMyMod/restore-mode.txt" ] && MODE=$(tr -d '\r\n ' < "$USB/SyncMyMod/restore-mode.txt")
case "$MODE" in MISSING|ALL) ;; *) MODE=MISSING ;; esac
note "restore-mods v2.1, mode $MODE"
note "backup hash list: $(ls -l "$B/hashes.txt" 2>/dev/null)"

# stock Ford hashes a factory backup must match to be restored (47755494 = the FMods "Media" menu bar the Mods button is built on)
STOCKS="4e83f7d82b34dea13cf0cc085bf17666bb123b9bcf73461a1359160b7d83c920 47755494bacb02c32c80bce30f06bc5da24fef6e72d847f76a142219f999e978 2996baf082ab0c0f0536f71d89f88f0665eb5f1a019717857c06477e2ccdea0c 8126871bf51a5b52860f31c3e7def0df37ce5f42067739edb92d8ae208dd3d52 26146158292219735bc217677a86c941ceee2ae4940dbb5b0e9d4c32926b7290 af530c1368962f5c436cf32fa7102f811b258f2d82e93018b90c6495ac61ffc6 75e01a1c3c712df82bbddb688bfffb92144f465e755063062d35071deabcf3fd 722ec3d9c8012bbc6fcd269c6d736a7e945680ccf63667b69cc4caff0220789d"
# Mod Manager status.sh versions this stick will put back
MMSCRIPTS="b6d9ae5a2a8da515be36cad7efd9d3431f507b1fd6e5e13353b4e376919357ad 336f18bcf1c42f37277d8c09d102146868b013ecea18549a05341b5c60a7002c 9de5894dfadbe6b50eb59bdad584b4ae7cd7b269487e98f9a208c38070520b62 a09bc89c0c94bf9be6edec69f690fa91bab3538a8ea713d7691a41d6a0dae9e8 e2f6dfba15b73586658e6a251630de8a38891e5c0f67db088b1c7071610db8af a3c9608a07a4a5fe706e82585cd876cde98a2272cee916bcddc9981f02f29b04 0f08e8da9600cd9271a8acee09166f6c5368cf42633d48c88701de5303edcc8c c6b7f4db590b8b2d0aa135dd4bf25be5536d098896e5770bbec7495c68278049 c53536efa2ce0779dccfcddbcd5c204a38d5830c3b3435306355aebfc7c4d834 17a14c42b3246d95c758f3cfdf9bcf1dea3d56721535133a979585f7065cde1c 08d17a0332003aeca0ea1db221bec11aac808d280fa5698c4efa4889ce146637 5721137243566795f02cc594ed3a3a1743d152ef6b1c5b6413a00f9237dfeb3d 22c94c138823abb917eca7fb91fbcdd4bb4e8fa5873f8c46d03af648869d459c 9ff49ffb89e7709dbf6f7b86cef1f9fe26fc961b5ab974bfbee6cb97e1324172 09a19ebca18c41dcbfc968c47cda6f70b9ccf8aef4775d51978127218685efbd dcce910affaff590cb9dc2670dfaa5b4be7becac6918c0478e79c7236bd11c7f 9ece0dab05b5ddaf3ce3316d7174e573789b366f409fac8ff3c53cab40c3ca86 073748f55a899342fd9b0e692a7e58f50a197073e0335eb5c1d9b108d611b541 e33d2560e4c3b0bd6ba8d8c7e5c560fae5cd7f1582c25047ddf4a0b1611c29b4 f37f9c1b5669fcf1bc12aa6fe3469b315e567eef0e576997322c5e0dd92a7e34 5a394bf1e78dc8d644290d9702a3bfe563bfce59e9d30cc33ac42e64d6fb3454 cd0c946b118c0861517691424cd209c0f1023602df0981cda3b1e5c0f4d59eaa"
inlist() { x=$1; shift; for o in $*; do [ "$x" = "$o" ] && return 0; done; return 1; }

# hash recorded at backup time, if any ("<sha>  backup  <path>" lines)
recorded() {
  [ -f "$B/hashes.txt" ] || return 1
  while read -r h kind p; do
    [ "$kind" = backup ] && [ "$p" = "$1" ] && { echo "$h"; return 0; }
  done < "$B/hashes.txt"
  return 1
}

R=0; S=0; K=0
put() {  # put <source> <target> <mode 644/666/755>
  t=$2
  mkdir -p "$(dirname "$t")" || { note "FAILED  $t (cannot create folder)"; return 1; }
  cp "$1" "$t.tmp" && mv -f "$t.tmp" "$t" || { rm -f "$t.tmp"; note "FAILED  $t"; return 1; }
  [ "$(sha "$t")" = "$(sha "$1")" ] || { note "FAILED  $t (verify)"; return 1; }
  chmod "$3" "$t"
  note "RESTORED $t"
  R=$((R + 1))
}

say "Restoring settings and backups..."
say "PROGRESS 30"
P=30
for d in gauge gauge-statusbar-10p statusbar-icons statusbar-icons-10p custom-settings-10p modmanager menubar-mods-10p rvc-button-10p; do
  P=$((P + 6)); say "PROGRESS $P"
  [ -d "$B/rwdata/$d" ] || continue
  for f in "$B/rwdata/$d"/*; do
    [ -f "$f" ] || continue
    name=${f##*/}
    t=/fs/rwdata/$d/$name
    h=$(sha "$f")
    # the copy on the stick must match what the backup stick recorded (when it recorded it)
    rec=$(recorded "$t")
    if [ -n "$rec" ] && [ "$rec" != "$h" ]; then note "SKIPPED $t (stick copy damaged)"; S=$((S + 1)); continue; fi
    case "$name" in
      factory-*|before-*|Settings.qml)
        if ! inlist "$h" $STOCKS; then note "SKIPPED $t (not a known stock Ford file)"; S=$((S + 1)); continue; fi
        if [ -f "$t" ]; then
          if [ "$(sha "$t")" = "$h" ]; then note "OK      $t (already there)"; K=$((K + 1)); continue; fi
          if inlist "$(sha "$t")" $STOCKS; then note "KEPT    $t (truck has a valid one)"; K=$((K + 1)); continue; fi
        fi
        put "$f" "$t" 644 ;;
      status.sh)
        if ! inlist "$h" $MMSCRIPTS; then note "SKIPPED $t (unknown Mod Manager script)"; S=$((S + 1)); continue; fi
        if [ -f "$t" ]; then note "KEPT    $t"; K=$((K + 1)); continue; fi
        put "$f" "$t" 755 ;;
      *.json)
        read -r first < "$f"
        case "$first" in "{"*) ;; *) note "SKIPPED $t (not JSON)"; S=$((S + 1)); continue ;; esac
        if [ -f "$t" ] && [ "$MODE" != ALL ]; then note "KEPT    $t (exists; mode MISSING)"; K=$((K + 1)); continue; fi
        if [ -f "$t" ] && [ "$(sha "$t")" = "$h" ]; then note "OK      $t (same)"; K=$((K + 1)); continue; fi
        put "$f" "$t" 666 ;;
      *)
        note "SKIPPED $t (not a settings or backup file)"; S=$((S + 1)) ;;
    esac
  done
done
say "PROGRESS 80"

# SSH keys: only if the truck has none (never replaces or merges)
if [ -f "$B/rwdata/ssh/authorized_keys" ]; then
  if [ -f /fs/rwdata/.ssh/authorized_keys ]; then note "KEPT    /fs/rwdata/.ssh/authorized_keys"; K=$((K + 1))
  else put "$B/rwdata/ssh/authorized_keys" /fs/rwdata/.ssh/authorized_keys 600; fi
fi

note ""
note "restored $R, kept $K, skipped $S"
sync 2>/dev/null
say "PROGRESS 100"
say "Done: restored $R, kept $K, skipped $S. Report: restore-report.txt."
echo "Restore done: restored $R, kept $K, skipped $S." > /fs/tmpfs/ro-last.txt
exit 0
