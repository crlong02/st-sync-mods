#!/bin/sh
# Launcher for a READ-ONLY stick: runs the job from RAM with the FMods progress
# screen, so you can see when it is finished. Nothing on SYNC is changed.
D=$(cd "$(dirname "$0")" && pwd)
cp "$D/ui.sh" /fs/tmpfs/ro-ui.sh || exec sh "$D/job.sh"
exec sh /fs/tmpfs/ro-ui.sh "$D"
