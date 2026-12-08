#!/bin/sh
# Retakes the pictures of the README: img/desktop.png, img/popup.png and
# img/demo.gif.
#
# Nothing here touches your own session. The script builds a private one:
#   - a throwaway HOME with copies of the two scripts in ~/.local/bin, so
#     screenshot-popup watches an empty ~/Pictures/Screenshots of its own;
#   - a private XDG_RUNTIME_DIR, so every socket lives in the throwaway folder;
#   - a private D-Bus session bus with no activatable services: the popup
#     cannot reach a screenshot-popup you already have running, and no portal
#     or notification daemon gets started on the side;
#   - weston --backend=headless: an invisible output, used only to take frames
#     with weston-screenshooter;
#   - niri nested inside that weston, with niri/screenshot.kdl of this repo
#     included, so the popup is started and placed by the real config.
# The "screenshots" the popup shows are pictures generated with ImageMagick,
# and the terminals show made-up text.
#
# Needs: niri, weston (with weston-screenshooter), foot, dbus-run-session,
# python3 with GTK 4 (PyGObject) and ImageMagick 7 (magick).
#
#   sh demo/capture.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")

if [ "${SHOT_STAGE:-}" != inner ]; then
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    mkdir -p "$work/fakehome/.local/bin" "$work/fakehome/Pictures/Screenshots" \
        "$work/run" "$work/raw" "$work/gen"
    chmod 700 "$work/run"
    cp "$repo/screenshot" "$repo/screenshot-popup" "$work/fakehome/.local/bin/"
    # A session bus that only routes messages: no <servicedir>, so nothing
    # can be started by D-Bus activation.
    cat >"$work/bus.conf" <<'EOF'
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF
    env -i PATH="$PATH" LANG=C.UTF-8 HOME="$work/fakehome" XDG_RUNTIME_DIR="$work/run" \
        SHOT_STAGE=inner SHOT_WORK="$work" \
        dbus-run-session --config-file="$work/bus.conf" -- sh "$here/capture.sh"
    exit
fi

# --- inside the private session ------------------------------------------
work=$SHOT_WORK
pics=$HOME/Pictures/Screenshots
raw=$work/raw
gen=$work/gen
pids=
cleanup() {
    [ -z "$pids" ] || kill $pids 2>/dev/null || true
    wait 2>/dev/null || true
}
trap cleanup EXIT

wait_for() { # wait_for FILE: up to 10 seconds
    i=0
    while [ ! -e "$1" ]; do
        i=$((i + 1))
        if [ "$i" -gt 100 ]; then echo "capture.sh: no $1" >&2; exit 1; fi
        sleep 0.1
    done
}

frame() { # frame NAME: the whole weston output, as $raw/NAME.png
    (cd "$raw" && WAYLAND_DISPLAY=wl-outer weston-screenshooter >/dev/null 2>&1)
    mv "$raw"/wayland-screenshot-*.png "$raw/$1.png"
}

# Two made-up "screenshots".
magick -size 1920x1080 gradient:'#458588'-'#b16286' \
    -fill '#fbf1c7' -draw 'roundrectangle 460,300 1460,780 28,28' \
    -gravity center -fill '#3c3836' -font Helvetica-Bold -pointsize 96 \
    -annotate +0-40 'Example' \
    -fill '#665c54' -font Helvetica -pointsize 48 \
    -annotate +0+70 'a generated test image' "$gen/shot1.png"
magick -size 1600x1000 gradient:'#d79921'-'#cc241d' \
    -fill '#282828' -draw 'roundrectangle 200,200 1400,800 28,28' \
    -gravity center -fill '#b8bb26' -font Courier-Bold -pointsize 64 \
    -annotate +0-40 '$ make demo' \
    -fill '#ebdbb2' -font Courier -pointsize 48 -annotate +0+60 'build ok' \
    "$gen/shot2.png"

# Made-up terminal contents.
# stderr goes nowhere, so an error message (with a path) can never show up.
cat >"$work/term-left.sh" <<'EOF'
exec 2>/dev/null
g='\033[32m'; n='\033[0m'
printf "$g\$$n make\ncc -O2 -Wall -c main.c\ncc -O2 -Wall -c draw.c\n"
printf "cc -o demo main.o draw.o\n$g\$$n ./demo --frames 3\n"
printf "frame 1: 16.4 ms\nframe 2: 16.6 ms\nframe 3: 16.5 ms\n$g\$$n "
exec sleep 600
EOF
cat >"$work/term-right.sh" <<'EOF'
exec 2>/dev/null
g='\033[32m'; n='\033[0m'
printf "$g\$$n cat notes.txt\n"
printf '%s\n' "- take a screenshot" "- drag the thumbnail into the chat" \
    "- or click it to open the picture"
printf "$g\$$n "
exec sleep 600
EOF

# The invisible output, 2400x1500 pixels; niri runs at scale 2 on it.
weston --backend=headless --socket=wl-outer --shell=kiosk --renderer=gl --debug \
    --width=2400 --height=1500 --idle-time=0 >"$work/weston.log" 2>&1 &
pids="$pids $!"
wait_for "$XDG_RUNTIME_DIR/wl-outer"

cat >"$work/niri.kdl" <<EOF
include "$repo/niri/screenshot.kdl"

output "winit" { scale 2; }
hotkey-overlay { skip-at-startup; }
xwayland-satellite { off; }
cursor { hide-after-inactive-ms 100; }

layout {
    gaps 16
    background-color "#504945"
    default-column-width { proportion 0.5; }
    focus-ring { off; }
    border {
        on
        width 2
        active-color "#98971a"
        inactive-color "#665c54"
    }
}

window-rule {
    geometry-corner-radius 8
    clip-to-geometry true
}
EOF
WAYLAND_DISPLAY=wl-outer niri -c "$work/niri.kdl" >"$work/niri.log" 2>&1 &
niri_pid=$!
pids="$pids $niri_pid"
i=0
until ls "$XDG_RUNTIME_DIR"/niri.*."$niri_pid".sock >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -gt 100 ]; then echo "capture.sh: niri did not start" >&2; exit 1; fi
    sleep 0.1
done
sock=$(ls "$XDG_RUNTIME_DIR"/niri.*."$niri_pid".sock)
display=${sock##*/}
display=${display#niri.}
display=${display%."$niri_pid".sock}

for side in left right; do
    WAYLAND_DISPLAY=$display foot -o font=monospace:size=11 \
        -o colors-dark.background=282828 -o colors-dark.foreground=ebdbb2 \
        sh "$work/term-$side.sh" >/dev/null 2>&1 &
    pids="$pids $!"
    sleep 0.5
done
sleep 2

# The scene. Copying a file into the folder is what niri does when it saves a
# screenshot; the popup reacts to the finished file.
frame desktop
cp "$gen/shot1.png" "$pics/2026-01-01_12.00.00.png"
for i in 1 2 3 4 5; do
    sleep 0.1
    frame "open$i"
done
sleep 1
frame shown1
sleep 8 # the popup closes itself after 8 seconds
frame gone
cp "$gen/shot2.png" "$pics/2026-01-01_12.00.30.png"
sleep 1.5
frame shown2

mkdir -p "$repo/img"
cp "$raw/shown1.png" "$repo/img/desktop.png"
magick "$raw/shown1.png" -gravity southeast -crop 720x520+0+0 +repage "$repo/img/popup.png"
magick -delay 150 "$raw/desktop.png" \
    -delay 10 "$raw/open1.png" "$raw/open2.png" "$raw/open3.png" "$raw/open4.png" \
    "$raw/open5.png" \
    -delay 250 "$raw/shown1.png" \
    -delay 120 "$raw/gone.png" \
    -delay 300 "$raw/shown2.png" \
    -resize 50% -loop 0 -layers Optimize "$repo/img/demo.gif"
echo "capture.sh: wrote img/desktop.png, img/popup.png and img/demo.gif"
