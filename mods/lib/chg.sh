# --- change lists (shared by every installer in this set) -------------------
# apply_chg <stock file> <change list> <output file>
# Rebuilds a modded file from the stock file on SYNC and a change list that holds
# only this mod's own lines (format: see tools/make_chg.py). Shell builtins only,
# so it runs on SYNC's ksh. The caller must check the output's SHA-256.
# NOTE: never use | in ${var%%pat} - QNX's ksh reads it as "or".
apply_chg() {
    [ -f "$1" ] && [ -f "$2" ] || return 1
    exec 3<"$1" 4<"$2"
    IFS= read -r _h <&4
    case "$_h" in "CHG1 "*) ;; *) exec 3<&- 4<&-; return 1 ;; esac
    _ok=1 _end="" _have=0 _pend=""
    {
        while IFS=' ' read -r _op _n <&4; do
            case "$_op" in
                K|S|A) ;;
                E|Z) _end=$_op; break ;;
                *) _ok=0; break ;;
            esac
            _i=0
            while [ "$_i" -lt "$_n" ]; do
                if [ "$_op" = A ]; then
                    IFS= read -r _l <&4 || { _ok=0; break; }
                else
                    _l=""
                    IFS= read -r _l <&3 || [ -n "$_l" ] || { _ok=0; break; }
                fi
                if [ "$_op" != S ]; then
                    [ "$_have" = 1 ] && printf '%s\n' "$_pend"
                    _pend=$_l; _have=1
                fi
                _i=$((_i + 1))
            done
            [ "$_ok" = 1 ] || break
        done
        if [ "$_ok" = 1 ] && [ "$_have" = 1 ]; then
            if [ "$_end" = Z ]; then printf '%s' "$_pend"; else printf '%s\n' "$_pend"; fi
        fi
    } > "$3"
    exec 3<&- 4<&-
    [ "$_ok" = 1 ] && [ -n "$_end" ]
}
# build <stock file> <change list> <output> <expected sha>: rebuild and verify
build() {
    rm -f "$3"
    apply_chg "$1" "$2" "$3" || { rm -f "$3"; return 1; }
    [ "$(sha "$3")" = "$4" ] || { echo "rebuilt $(basename "$3") has the wrong hash"; rm -f "$3"; return 1; }
    echo "rebuilt $(basename "$3") from $(basename "$1")"
}
