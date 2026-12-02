#!/bin/sh
# Launcher: run the installer from RAM (/fs/tmpfs) so it keeps running after
# the USB stick is pulled, which is when it restarts SYNC.
HOME_DIR=$(cd "$(dirname "$0")" && pwd) || exit 1
RUN=/fs/tmpfs/gauge-statusbar-10p-$$
mkdir -p "$RUN" && cp "$HOME_DIR/install.sh" "$RUN/install.sh" || exit 1
exec /bin/sh "$RUN/install.sh" "$HOME_DIR"
