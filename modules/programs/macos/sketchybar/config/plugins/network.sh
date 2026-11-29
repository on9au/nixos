#!/bin/sh
# waybar picked whichever interface was actually carrying traffic and showed
# bandwidth/signal; this is the coarser macOS version -- default-route
# interface, offline icon if there's no route at all.
#
# The SSID comes from a Shortcuts shortcut named `wifi-ssid` (one action: Get
# Network Details -> Wi-Fi -> Network Name), made by hand in Shortcuts.app and
# not in this repo. macOS gates network names behind Location Services, and
# every CLI path (ipconfig getsummary, networksetup, system_profiler) prints
# "<redacted>" instead -- `ipconfig setverbose 1` no longer lifts that on
# macOS 27. Shortcuts holds the Location permission, so it gets the real name.
# Without the shortcut, or off Wi-Fi, the label falls back to the interface.
iface=$(route get default 2>/dev/null | awk '/interface:/ {print $2}')

if [ -z "$iface" ]; then
  sketchybar --set "$NAME" icon="󰖪" label="offline"
  exit 0
fi

ssid=$(shortcuts run wifi-ssid 2>/dev/null)
sketchybar --set "$NAME" icon="󰖩" label="${ssid:-$iface}"
