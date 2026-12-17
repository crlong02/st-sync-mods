#!/usr/bin/env python3
"""Assemble the USB stick packages from the mod folders in mods/ into mods/build/ and zip them.
- '@CHGLIB@' in any install.sh is replaced by lib/chg.sh
- '@SHA:<path under SyncMyMod>@' is replaced by that package file's SHA-256
"""
import hashlib, os, re, shutil, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAMES = {
    "custom-settings": "custom-settings-10p-v3.1-usb",
    "gauges": "gauges-10p-v0.15.4-usb",
    "statusbar-icons": "statusbar-icons-10p-v1.7.6-usb",
    "menubar-mods": "menubar-mods-10p-v1.4.2-usb",
    "mod-manager": "mod-manager-10p-v6.12-usb",
    "backup-mods": "backup-mods-v3-usb",
    "restore-mods": "restore-mods-v2.5-usb",
}
LIB = open(os.path.join(ROOT, "lib", "chg.sh")).read().rstrip("\n")
out_root = os.path.join(ROOT, "build")
shutil.rmtree(out_root, ignore_errors=True)
os.makedirs(out_root)
for src, name in NAMES.items():
    s = os.path.join(ROOT, src)
    d = os.path.join(out_root, name)
    shutil.copytree(s, d)
    smm = os.path.join(d, "SyncMyMod")
    for dirpath, _, files in os.walk(d):
        for f in files:
            if not f.endswith(".sh"):
                continue
            p = os.path.join(dirpath, f)
            t = open(p, "rb").read().decode()
            if "@CHGLIB@" in t:
                t = t.replace("@CHGLIB@", LIB)
            def fill(m):
                return hashlib.sha256(open(os.path.join(smm, m.group(1)), "rb").read()).hexdigest()
            t2 = re.sub(r"@SHA:([^@]+)@", fill, t)
            assert "@" not in re.sub(r"[^@]", "", t2) or "@SHA:" not in t2
            open(p, "wb").write(t2.encode())
            os.chmod(p, 0o755)
    z = os.path.join(out_root, name + ".zip")
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zf:
        for dirpath, _, files in os.walk(d):
            for f in sorted(files):
                p = os.path.join(dirpath, f)
                zf.write(p, os.path.relpath(p, d))
    print(name)
