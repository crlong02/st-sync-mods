# Adding a Mod Manager on/off toggle to your SYNC 3 mod

Works with Mod Manager v6 and later.

Mod Manager shows the status of installed mods and can give your mod a live on/off toggle. You need two things: a JSON settings file your mod reads, and a small registration file.

## 1. Settings file
Keep your settings in a JSON object under `/fs/rwdata/`, with an `"on"` key your mod honours:

```json
{"on": true, "myOption": 3}
```

Pre-create it in your installer, padded with trailing spaces to at least 128 bytes. A QML PUT may not truncate an existing file, so Mod Manager pads every write to at least the old length.

Rules your mod should follow: a missing `on` key, a missing file or an unreadable file all mean **on**. Only `"on": false` means off.

QML (poll every 3 s):
```qml
modOn = !(c && typeof c === "object" && c.on === false)
```

Shell:
```sh
mod_on() { ! grep '"on" *: *false' "$1"; }
```

## 2. Registration
Write `/fs/rwdata/modmanager/mods.d/<id>.conf`:

```
# My mod
id=my-mod
label=My Mod
settings=/fs/rwdata/my-mod/config.json
check=/fs/mp/fordhmi/qml/path/to/MyFile.qml
```

| Key | Rule |
|---|---|
| `id` | 1–32 characters of `a-z`, `0-9`, `-`. Must equal the file name. `gauges` and `sbi` are reserved. |
| `label` | Up to 40 characters, no `|` |
| `settings` | Starts with `/fs/rwdata/`, ends `.json`, no `..` |
| `check` | Optional. A file that must exist for the mod to count as installed |

Lines are `key=value`; `#` starts a comment; CRLF is fine. Files are read in name order.

## What Mod Manager shows
| Situation | Row |
|---|---|
| Registered, settings readable | "Installed" or "Installed, switched off", with a toggle |
| `check` file missing | "Registered, files missing" (no toggle) |
| Bad id, id/file mismatch, bad path, reserved id | "Invalid registration" |

A tap reads your settings object, flips `on`, and writes the whole object back padded to at least max(old length, 128) bytes. Your other keys are kept.

## Installer snippets
Remove your registration on uninstall; leave the `mods.d` folder itself alone.

```sh
mm_register() {   # id label settings [check]
  d=/fs/rwdata/modmanager/mods.d
  [ -d /fs/rwdata/modmanager ] || return 0
  mkdir -p "$d"
  { echo "id=$1"; echo "label=$2"; echo "settings=$3"
    [ -n "$4" ] && echo "check=$4"; } > "$d/$1.conf"
}
mm_unregister() { rm -f "/fs/rwdata/modmanager/mods.d/$1.conf"; }
```

## Gotchas on SYNC's shell
SYNC's `/bin/sh` is ksh-like. **Never put `|` inside a `${var%%pattern}` or `${var#pattern}`**: ksh reads it as "or". Test installers under `ksh`, not bash or dash. QNX `grep` doesn't support `\|`; use several `-e` patterns.
