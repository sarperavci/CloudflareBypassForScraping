#!/bin/sh
set -e
DISP=99
SOCK="/tmp/.X11-unix/X${DISP}"
# this display is ours alone in the container. a host reboot (or docker restart) brings the same
# container back with /tmp intact, so a stale lock + socket from the last run make Xvfb refuse to
# start while a socket-exists check still passes -- Brave then launches against a dead server and
# the container restart-loops (#132). nothing else owns :99 here, so clear leftovers first.
rm -f "/tmp/.X${DISP}-lock" "$SOCK"
mkdir -p /tmp/.X11-unix 2>/dev/null || true
Xvfb ":${DISP}" -screen 0 1920x1080x24 -nolisten tcp &
XVFB_PID=$!
export DISPLAY=":${DISP}"
# ready only once our own Xvfb is up and listening -- not merely that the socket path exists
for i in $(seq 1 50); do
    kill -0 "$XVFB_PID" 2>/dev/null || { echo "Xvfb exited on :${DISP}" >&2; exit 1; }
    [ -S "$SOCK" ] && break
    sleep 0.2
done
exec python server.py "$@"
