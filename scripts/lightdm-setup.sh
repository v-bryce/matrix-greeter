#!/bin/bash
setxkbmap us
xset s 0 0
xset s off
xset s noblank
xset s noexpose
xset -dpms
# Keep resetting in case something overrides
while true; do
  sleep 60
  xset s 0 0
  xset s off
  xset s noblank
  xset -dpms
done &
