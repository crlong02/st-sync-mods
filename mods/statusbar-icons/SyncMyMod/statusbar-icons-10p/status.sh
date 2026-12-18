#!/bin/sh
# Mod Manager v7.1.1 status collector (v7.1.1: knows gauges v0.17.1 / Status Bar Icons v1.8.1; v7.1: knows gauges v0.17 / Status Bar Icons v1.8; v7.0.3: knows gauges v0.16.1 / Status Bar Icons v1.7.8; v7.0.2: knows gauges v0.16 / Status Bar Icons v1.7.7; v7.0.1: names the ModSync overlay; v7.0: Mods hub, knows the Mods button v1.5; v6.11: knows gauges v0.15.4; v6.10: knows gauges v0.15.3 (Gauges page with the tune line); v6.9: knows gauges v0.15.2; v6.8: knows gauges v0.15.1; v6.7: every mod of ours shows its version; v6.6: knows gauges v0.15; v6.5: Gauges and Status Bar Icons share the clock file, so the Gauges row also needs the Gauges page) (read-only). Called from the Mod Manager page
# through FMods qml2shell:  sh /fs/rwdata/modmanager/status.sh <token>
# Writes /fs/tmpfs/modmanager.txt as lines:  section|label|value|state[|switch-id|settings-file]
# (switch-id + settings-file: the page shows a live on/off toggle on that row).
# v6: third-party mods register in /fs/rwdata/modmanager/mods.d/<id>.conf
# (id=, label=, settings=, check=, optional version= shown as "Installed (<version>)");
# see the developer guide.
# state = ok | off | warn | info

TOKEN=${1:-0}
PATH=/proc/boot:/bin:/usr/bin:/fs/mp/bin:/fs/mp/usr/bin:/fs/rwdata/dev:$PATH
OUT=/fs/tmpfs/modmanager.txt
TMP=/fs/tmpfs/modmanager.tmp
QML=/fs/mp/fordhmi/qml

exec > "$TMP" 2>/dev/null
echo "token=$TOKEN"

row() { if [ -n "$5" ]; then echo "$1|$2|$3|$4|$5|$6"; else echo "$1|$2|$3|$4"; fi; }
sha() { r=$(LD_LIBRARY_PATH=/fs/mp/usr/lib openssl dgst -sha256 "$1" 2>/dev/null) || return 1; echo "${r##* }"; }
yesno() {  # yesno <section> <label> <test...>
    s=$1; l=$2; shift 2
    if "$@"; then row "$s" "$l" "Installed" ok; else row "$s" "$l" "Not installed" off; fi
}
# hash-tracked mods: each mod version given as sha:version, current one first
tracked() {  # label target stock-sha mod-sha:ver [older-mod-sha:ver...]
    cur=$(sha "$2"); lbl=$1; tgt=$2; stk=$3; shift 3
    first=1
    for m in "$@"; do
        if [ "$cur" = "${m%%:*}" ]; then
            if [ "$first" = 1 ]; then row Mods "$lbl" "Installed (${m#*:})" ok
            else row Mods "$lbl" "Installed (${m#*:}, older version)" warn; fi
            return
        fi
        first=0
    done
    if [ "$cur" = "$stk" ]; then row Mods "$lbl" "Not installed" off
    elif [ -z "$cur" ]; then row Mods "$lbl" "File missing" warn
    else row Mods "$lbl" "Changed by something else" warn; fi
}
# --- System ---------------------------------------------------------------
ver=""
while IFS='=' read -r k v; do
    case "$k" in "Version Number"*) ver=${v# } ;; esac
done < /fs/mp/Version.inf
row System "SYNC software" "${ver:-unknown}" info
row System "Mod Manager" "v7.1.1" info

pidin info 2>/dev/null | while read -r line; do
    case "$line" in
        *FreeMem:*)
            m=${line#*FreeMem:}; m=${m%% *}
            row System "Memory free / total" "$m" info
            case "$line" in *BootTime:*) row System "Running since" "${line#*BootTime:}" info ;; esac
            ;;
    esac
done

for spec in "/fs/mp:System partition" "/fs/rwdata:Data partition" "/fs/images:Maps and images"; do
    fs=${spec%%:*}; name=${spec#*:}
    df -k "$fs" 2>/dev/null | while read -r dev tot used avail pct mnt; do
        case "$avail" in ''|*[!0-9]*) continue ;; esac
        mb=$((avail / 1024))
        st=info; [ "$mb" -lt 50 ] && st=warn
        case "$dev" in
            *overlay*)  # overlay images are built to fit their contents, so always full
                case "$dev" in
                    *modsync*) oname="ModSync overlay image" ;;
                    *crack*) oname="FMods overlay image" ;;
                    *) oname="Overlay image (${dev##*/})" ;;
                esac
                row Storage "$oname" "${mb} MB free ($pct used, normal)" info ;;
            *) row Storage "$name free" "${mb} MB ($pct used)" "$st" ;;
        esac
    done
done

# --- Mods -----------------------------------------------------------------
yesno Mods "FMods jailbreak" sh -c 'mount | grep overlay_crack >/dev/null'
yesno Mods "Full-screen CarPlay / Android Auto" test -f "$QML/+10inchP/Root.qml.orig"
yesno Mods "Rear camera on demand" test -x /fs/mp/apps/fmods/camera_manager
yesno Mods "USB video playback" test -x /fs/mp/apps/fmods/VPVideoInject
yesno Mods "Movable clock" test -f "$QML/hmihome/StatusbarCenterContent.qml.orig"
yesno Mods "Traffic disclaimer remover" test -f "$QML/hmitrafficcenter/popups/Disclaimer.qml.orig"

if [ -f /fs/mp/camera-native/enable ]; then
    st=ok; val="Installed"
    if [ -f /fs/tmpfs/camera-native-health.log ]; then
        last=""; while read -r l; do last=$l; done < /fs/tmpfs/camera-native-health.log
        case "$last" in *complete*) val="Installed, healthy" ;; *incomplete*|*failed*) val="Installed, check health log"; st=warn ;; esac
    fi
    row Mods "CSbyMark full-screen camera" "$val" "$st"
else
    row Mods "CSbyMark full-screen camera" "Not installed" off
fi

tracked "Camera button (portrait)" "$QML/hmisettings/driverassistance/+10inchP/RVCSettings.qml" \
    722ec3d9c8012bbc6fcd269c6d736a7e945680ccf63667b69cc4caff0220789d \
    61c16f45a8078e52b965ac2e10901eaf8be0c9b7ecf9a3057ec66419890f8b5e:v2 \
    25fae9ae364634984a43a8773793dcb7ebc99f475016edcef4140b544f06f8db:v1
tracked "Custom Settings tile (portrait)" "$QML/hmisettings/+10inchP/Settings.qml" \
    75e01a1c3c712df82bbddb688bfffb92144f465e755063062d35071deabcf3fd \
    4f0c65d8327048ee700215e59108acaa60c9843429724a354f4375d5aa5dfaf5:v3.1 \
    f535e5ab53b726fc947321c1d6f3241ed377306f6ad876a97371a24ce717de2a:v2 \
    abf08eea1671667f37d4d5746babc3024be07520ccb65001869b097be540ad48:v1

# switchedoff <settings file>: true if the mod's own on/off switch is off
switchedoff() { [ -f "$1" ] && grep '"on" *: *false' "$1" >/dev/null 2>&1; }

# Gauges: the clock file (v0.9 adds the Status Bar Icons clock/temp switches)
cur=$(sha "$QML/hmihome/+10inchP/StatusbarCenterContent.qml")
case "$cur" in
    aa61d21dc923edbed15a5ca41acc76a19e97782d3ab85a52ede922387ac1d2f5) gv="Installed (v0.17.1)"; gs=ok ;;
    6fb07343aebf4fef9f02e97c03458a1412ee012eb3efda511ad9994be53fafe9) gv="Installed (v0.17)"; gs=ok ;;
    f5b06ad86a8a7e8a778efb102d68151ac0d9c2d3d87c360f088730b97ea73e47) gv="Installed (v0.16.1)"; gs=ok ;;
    d06e93978a59e3c39588354f3e8eec99eb1daca1873d1614f55e235b29107e15) gv="Installed (v0.16)"; gs=ok ;;
    41d489b488be107600b03c2a1910411ff26fb792f29036bc35cc623ff801b067) gv="Installed (v0.15.4)"; gs=ok ;;
    0aeb840c329302616a19130137ad3da1e2da8cc3f352a988edd39e9b7a8c3fad) gv="Installed (v0.15.2)"; gs=ok
        # v0.15.3 changed only the Gauges page (tune line)
        [ "$(sha "$QML/hmisettings/customsettings/Gauges.qml")" = 680d234cb671c4a1de29b678b165d23eb99bf2e8afbe990b1726243f83774a54 ] && gv="Installed (v0.15.3)" ;;
    04705ce5ffce4d692b68762c552504d44061e808c3da37b9bcab1d52210adfb0) gv="Installed (v0.15.1)"; gs=ok ;;
    28807a38495a48a47af1fd5580f2556e598066b1bdbc29f8c6bae5c4841c14c5) gv="Installed (v0.15, Wi-Fi bug: update)"; gs=warn ;;
    de51ffe1faae26e66ae7a6e8ff37d4530c825925d9398d9db6c22d12530d36f3) gv="Installed (v0.14)"; gs=ok ;;
    319a79d4952fedcf848085040a5db10a5f7234288fb360c3904475f7645017ff) gv="Installed (v0.13)"; gs=ok ;;
    e51f0d93fe4cb7fb8ad6367511c3985780de0936405077fbba8ba18979d9285e) gv="Installed (v0.12)"; gs=ok ;;
    38c8d688b61c2919055741ceb2778834a31107a9d913cc0d780689ff19b518fe) gv="Installed (v0.11)"; gs=ok ;;
    a4a27388cad71f24681abaa1c3b2bef6aa8f9fa23acc0d08a87f0bb0b2aac362) gv="Installed (v0.10)"; gs=ok ;;
    124a0e08edac77cf4008c8228fa8894ef157af20299db782dc5b42996a27002e) gv="Installed (v0.9)"; gs=ok ;;
    8583f34c7628b88b59b9540f1f325cb0f45b6513a0968014c198894945955123) gv="Installed (v0.8)"; gs=ok ;;
    14b683d43681016ca9fa7c13bb9ae74c21a25e5f22cfa9ff013abdd8e98594c4|2644c6030e77dd684ebcedb0ef15521e87b22dfa23a6f4e6fc9459be49057f1d|089f0a8c8a5988c40b33beb6a9acd69b1235b7b6c3dd48dececbdfc74b0e49ec|5d71db639bec07f5c7a4a09c191f3c35b5ddd50be8b9b8e806901d6249b8c3c0|be1f8db4c892705c1f1c36ef18899b3ea3bcbe0bab2ae6d7ce85da964c043069|2ebc0cf9d4497d5387f833458a5ab26ce3467968e439585022e21f4b648e2b4b)
        gv="Installed (older version)"; gs=warn ;;
    af530c1368962f5c436cf32fa7102f811b258f2d82e93018b90c6495ac61ffc6) gv="Not installed"; gs=off ;;
    '') gv="File missing"; gs=warn ;;
    *) gv="Changed by something else"; gs=warn ;;
esac
# v6.5: the clock file is shared with Status Bar Icons; without the Gauges page, gauges are not installed
if [ "$gs" = ok ] && [ ! -f "$QML/hmisettings/customsettings/Gauges.qml" ]; then gv="Not installed"; gs=off; fi
if [ "$gs" = ok ] && switchedoff /fs/rwdata/gauge/config.json; then gv="$gv, switched off"; gs=info; fi
case "$gs" in ok|info) row Mods "Gauges (portrait)" "$gv" "$gs" gauges /fs/rwdata/gauge/config.json ;; *) row Mods "Gauges (portrait)" "$gv" "$gs" ;; esac

# Status Bar Icons: right side + title bar must both be the mod version
sp=$(sha "$QML/hmihome/+10inchP/StatusbarPassengerContent.qml")
st=$(sha /fs/mp/fordhmi/imports/Hmi/Ford/PhoneStatusIcons.qml)
SP_MOD=f8a10be74dfac20df7b65e50805d7412e49784927d697d5878b9ac0e90c32b3d
ST_MOD=ee83e4fbc8589b0fc727c740792f790d8559f6b79df7b119cd92654c6a7702f5
SP_V12=113e0d6fc91d9bf8ba46971cd9a2a1a8af93a8ccaa1b923cf26adca3d2a4e98f
ST_V12=3d37eb163b17c610aed67ed96c079f30286714b6041a22e55e0090032fd7a242
SP_STOCK=8126871bf51a5b52860f31c3e7def0df37ce5f42067739edb92d8ae208dd3d52
ST_STOCK=26146158292219735bc217677a86c941ceee2ae4940dbb5b0e9d4c32926b7290
# v6.7: the version comes from its page, plus the shared clock file for the v1.7 point releases
sv="Installed"
case "$(sha "$QML/hmisettings/customsettings/StatusBarIcons.qml")" in
    9a6d49e019b17c5eb9fae5528c72fb12a063d787278b68866663055ebb2a736f)
        case "$cur" in
            aa61d21dc923edbed15a5ca41acc76a19e97782d3ab85a52ede922387ac1d2f5) sv="Installed (v1.8.1)" ;;
            6fb07343aebf4fef9f02e97c03458a1412ee012eb3efda511ad9994be53fafe9) sv="Installed (v1.8)" ;;
            f5b06ad86a8a7e8a778efb102d68151ac0d9c2d3d87c360f088730b97ea73e47) sv="Installed (v1.7.8)" ;;
            d06e93978a59e3c39588354f3e8eec99eb1daca1873d1614f55e235b29107e15) sv="Installed (v1.7.7)" ;;
            41d489b488be107600b03c2a1910411ff26fb792f29036bc35cc623ff801b067) sv="Installed (v1.7.6)" ;;
            0aeb840c329302616a19130137ad3da1e2da8cc3f352a988edd39e9b7a8c3fad) sv="Installed (v1.7.5)" ;;
            04705ce5ffce4d692b68762c552504d44061e808c3da37b9bcab1d52210adfb0) sv="Installed (v1.7.4)" ;;
            28807a38495a48a47af1fd5580f2556e598066b1bdbc29f8c6bae5c4841c14c5) sv="Installed (v1.7.3)" ;;
            de51ffe1faae26e66ae7a6e8ff37d4530c825925d9398d9db6c22d12530d36f3) sv="Installed (v1.7.2)" ;;
            319a79d4952fedcf848085040a5db10a5f7234288fb360c3904475f7645017ff) sv="Installed (v1.7)" ;;
            *) sv="Installed (v1.7.x)" ;;
        esac ;;
    eb539041c2d0a6859e229889ddc401b8230a77fac25bbc1b0742fad2c2c2c351) sv="Installed (v1.6)" ;;
esac
if [ "$sp" = "$SP_MOD" ] && [ "$st" = "$ST_MOD" ]; then
    if switchedoff /fs/rwdata/statusbar-icons/config.json; then row Mods "Status Bar Icons" "$sv, switched off" info sbi /fs/rwdata/statusbar-icons/config.json
    else row Mods "Status Bar Icons" "$sv" ok sbi /fs/rwdata/statusbar-icons/config.json; fi
elif [ "$sp" = "$SP_V12" ] && [ "$st" = "$ST_V12" ]; then
    if switchedoff /fs/rwdata/statusbar-icons/config.json; then row Mods "Status Bar Icons" "Installed (older version), switched off" info sbi /fs/rwdata/statusbar-icons/config.json
    else row Mods "Status Bar Icons" "Installed (older version)" ok sbi /fs/rwdata/statusbar-icons/config.json; fi
elif [ "$sp" = 29ddc8f79c55b18fd0486183ac014ef1f0fa17a7aa4b46282513f75e92830528 ] && [ "$st" = 6183ec6a957b2b3caaf0af776426c7227af973d0af8cf8ada1d2cc5664cc2872 ]; then
    row Mods "Status Bar Icons" "Installed (older version, no on/off switch)" warn
elif [ "$sp" = "$SP_STOCK" ] && [ "$st" = "$ST_STOCK" ]; then
    row Mods "Status Bar Icons" "Not installed" off
else
    row Mods "Status Bar Icons" "Partly installed or changed; rerun its stick" warn
fi

# --- third-party mods that registered for a toggle (developer guide) -----
CR=$(printf '\r')
for conf in /fs/rwdata/modmanager/mods.d/*.conf; do
    [ -f "$conf" ] || continue
    id=; label=; settings=; check=; version=
    while IFS='=' read -r k v; do
        v=${v%"$CR"}
        case "$k" in
            id) id=$v ;; label) label=$v ;; settings) settings=$v ;; check) check=$v ;; version) version=$v ;;
        esac
    done < "$conf"
    case "$version" in *'|'*) version= ;; esac
    [ ${#version} -le 20 ] || version=
    # our own Mods button: the version comes from its menu bar file, whatever the registration says
    if [ "$id" = menubar-mods ]; then
        case "$(sha /fs/mp/fordhmi/imports/Hmi/Ford/+10inchP/MenuBar.qml)" in
            7998ea4572d85f134e500222d0b7453a6dd07a9715a3979366f6fe79a9d02da8) version=v1.5 ;;
            c35a7d6ec59942f739dcec8c15047eb3decb6b4d556d16cf7e5d90a76c8699c5) version="v1.4.3, older" ;;
            0e2a702a8dc0581cf38df86b117de30f53dade2463adae61e143e371e09fda8a) version="v1.4.2, older" ;;
            29c3537124d0f75a327a2b88bcb9bb1b0561aca5b502689f0d48749ecc84aff9) version="v1.4.1, older" ;;
            d715161788a599aadc0cf6408189a6ff93bceaa954b41a00695398f016c44053) version=v1.3.1 ;;
            c430ccc725e7048396001ab85ba8b96709100e54c8e334b2352d114be6f3d4b1) version="v1.2, older" ;;
            8beea6c65012b235931bba11a6872feee1c5a55e6d69b24a736b80a580188858) version="v1.1, older" ;;
            9d27e3682ccf729030ab64ce0d499342bc67f27d31c63e5d72efccac0570f456) version="v1, older" ;;
        esac
    fi
    inst="Installed"; [ -n "$version" ] && inst="Installed ($version)"
    base=${conf##*/}; base=${base%.conf}
    ok=1
    case "$id" in ''|*[!a-z0-9-]*|gauges|sbi) ok=0 ;; esac
    [ ${#id} -le 32 ] || ok=0
    [ "$id" = "$base" ] || ok=0
    [ -n "$label" ] || ok=0
    case "$label" in *'|'*) ok=0 ;; esac
    case "$settings" in /fs/rwdata/*.json) ;; *) ok=0 ;; esac
    case "$settings" in *..*|*'|'*) ok=0 ;; esac
    if [ "$ok" = 0 ]; then
        row Mods "${label:-$base}" "Invalid registration ($base.conf)" warn
        continue
    fi
    if [ -n "$check" ] && [ ! -e "$check" ]; then
        row Mods "$label" "Registered, files missing" warn
    elif switchedoff "$settings"; then
        row Mods "$label" "$inst, switched off" info "$id" "$settings"
    else
        row Mods "$label" "$inst" ok "$id" "$settings"
    fi
done

n=0
for f in /fs/images/fmods_mods_data/customerBackgrounds/day/* /fs/images/fmods_mods_data/customerBackgrounds/night/*; do
    [ -f "$f" ] && n=$((n + 1))
done
if [ "$n" -gt 0 ]; then row Mods "Custom backgrounds" "$n image(s) loaded" ok
else row Mods "Custom backgrounds" "Supported, no images loaded" off; fi

# --- Helpers --------------------------------------------------------------
bp=""; [ -f /fs/tmpfs/mod-bridge.pid ] && read -r bp < /fs/tmpfs/mod-bridge.pid
if [ -n "$bp" ] && kill -0 "$bp" 2>/dev/null; then row Helpers "mod-bridge (page actions)" "Running" ok
else row Helpers "mod-bridge (page actions)" "Not running" warn; fi
if pidin ar 2>/dev/null | grep qml2shell >/dev/null; then row Helpers "qml2shell (FMods)" "Running" info
else row Helpers "qml2shell (FMods)" "Not running" off; fi
pages=0
for f in "$QML"/hmisettings/customsettings/*.qml; do [ -f "$f" ] && pages=$((pages + 1)); done
row Helpers "Custom Settings pages" "$pages" info

echo "end"
exec >&-
mv -f "$TMP" "$OUT"
