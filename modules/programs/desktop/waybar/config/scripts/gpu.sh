#!/usr/bin/env bash
# GPU load and VRAM for custom/gpu. amdgpu only, which is what the desktop has;
# the card is found by the file rather than by number, since cardN can shift.

for dev in /sys/class/drm/card*/device; do
	[ -r "$dev/gpu_busy_percent" ] && break
done
[ -r "$dev/gpu_busy_percent" ] || exit 0

awk -v busy="$(<"$dev/gpu_busy_percent")" \
	-v used="$(<"$dev/mem_info_vram_used")" \
	-v total="$(<"$dev/mem_info_vram_total")" \
	'BEGIN { printf "{\"text\": \"%d\", \"tooltip\": \"VRAM %.1fG / %.1fG\"}\n", busy, used / 2^30, total / 2^30 }'
