#!/usr/bin/env bash
# custom/weather -- current conditions on the bar, the next twelve hours and
# three days in the tooltip. Prints one JSON object per run.
#
# Location: an address or suburb from the weather/location secret where the
# host has one (hosts/desktop), geocoded once through Nominatim and cached
# until the secret changes. Elsewhere, ipinfo.io by IP, so the laptop follows
# wherever it is. The forecast is Open-Meteo: no key, and steadier than
# wttr.in, which kept timing out.
#
# Every bar (one per monitor) runs this, so a fresh cache is served instead of
# fetching again, and a stale one stands in while a service is down.

set -u

cache_dir=${XDG_CACHE_HOME:-$HOME/.cache}
cache=$cache_dir/waybar-weather.json
place_cache=$cache_dir/waybar-weather-place.json
max_age=600
# sops-nix's default path for weather/location.
secret=/run/secrets/weather/location

# Prints {"lat", "lon", "name"}.
locate() {
	if [ -r "$secret" ]; then
		local query key
		query=$(<"$secret")
		key=$(sha256sum <<<"$query" | cut -d' ' -f1)
		if [ "$(jq -r .key "$place_cache" 2>/dev/null)" != "$key" ]; then
			local place
			# Nominatim's usage policy asks for an identifying User-Agent.
			place=$(curl -sf --max-time 10 --get https://nominatim.openstreetmap.org/search \
				-A waybar-weather-script \
				--data-urlencode q="$query" -d format=jsonv2 -d addressdetails=1 -d limit=1 |
				jq -ce --arg key "$key" '.[0] | {
					key: $key,
					lat,
					lon,
					name: (.address | .suburb // .town // .city // .village // .municipality)
				}') || return 1
			mkdir -p "$cache_dir"
			printf '%s' "$place" >"$place_cache"
		fi
		jq -c '{lat, lon, name}' "$place_cache"
	else
		curl -sf --max-time 10 https://ipinfo.io/json |
			jq -c '{lat: (.loc / ",")[0], lon: (.loc / ",")[1], name: .city}'
	fi
}

fetch() {
	local place
	place=$(locate) || return 1
	curl -sf --max-time 10 --get https://api.open-meteo.com/v1/forecast \
		-d latitude="$(jq -r .lat <<<"$place")" -d longitude="$(jq -r .lon <<<"$place")" \
		-d timezone=auto \
		-d current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day \
		-d hourly=temperature_2m,precipitation_probability,weather_code,is_day \
		-d daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max \
		-d forecast_hours=13 -d forecast_days=3 |
		jq -c --argjson place "$place" '. + {city: $place.name}'
}

# Written to a temp file and renamed: one run per bar can be reading the
# cache while another replaces it, and a half-written or missing cache prints
# nothing, which hides the module.
update() {
	local data
	data=$(fetch) && jq -e .current <<<"$data" >/dev/null 2>&1 || return 1
	mkdir -p "$cache_dir"
	printf '%s' "$data" >"$cache.$$"
	mv "$cache.$$" "$cache"
}

# Fetch, then have the bars redraw from the new cache. A failed fetch keeps
# the old one rather than blanking the module.
if [ "${1:-}" = refresh ]; then
	update
	pkill -RTMIN+10 waybar
	exit 0
fi

stale=false
if ! [ -s "$cache" ] || [ $(($(date +%s) - $(stat -c %Y "$cache"))) -ge "$max_age" ]; then
	if ! update; then
		[ -s "$cache" ] || exit 0
		stale=true
	fi
fi

zh=false
case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in zh*) zh=true ;; esac

# Plane-15 glyphs only (see CONVENTIONS.md), written as escapes so they
# survive editors that drop private-use characters.
jq -c \
	--argjson stale "$stale" \
	--argjson zh "$zh" \
	--arg clear_day $'\U000F0599' \
	--arg clear_night $'\U000F0594' \
	--arg partly_day $'\U000F0595' \
	--arg partly_night $'\U000F0F31' \
	--arg cloudy $'\U000F0590' \
	--arg fog $'\U000F0591' \
	--arg rain $'\U000F0597' \
	--arg pouring $'\U000F0596' \
	--arg sleet $'\U000F067F' \
	--arg snow $'\U000F0598' \
	--arg thunder $'\U000F067E' \
	'
	# WMO weather interpretation codes.
	def icon($day):
		if . <= 1 then (if $day then $clear_day else $clear_night end)
		elif . == 2 then (if $day then $partly_day else $partly_night end)
		elif . == 3 then $cloudy
		elif . < 50 then $fog
		elif . == 65 or . == 82 then $pouring
		elif . == 66 or . == 67 then $sleet
		elif (. >= 71 and . <= 77) or . == 85 or . == 86 then $snow
		elif . >= 95 then $thunder
		else $rain end;

	def describe:
		{"0": "Clear", "1": "Mainly clear", "2": "Partly cloudy", "3": "Overcast",
		 "45": "Fog", "48": "Rime fog",
		 "51": "Light drizzle", "53": "Drizzle", "55": "Heavy drizzle",
		 "56": "Freezing drizzle", "57": "Freezing drizzle",
		 "61": "Light rain", "63": "Rain", "65": "Heavy rain",
		 "66": "Freezing rain", "67": "Freezing rain",
		 "71": "Light snow", "73": "Snow", "75": "Heavy snow", "77": "Snow grains",
		 "80": "Showers", "81": "Showers", "82": "Heavy showers",
		 "85": "Snow showers", "86": "Snow showers",
		 "95": "Thunderstorm", "96": "Thunderstorm, hail", "99": "Thunderstorm, hail"}[tostring]
		// "Unknown";

	def describe_zh:
		{"0": "晴", "1": "大致晴朗", "2": "局部多云", "3": "阴",
		 "45": "雾", "48": "雾凇",
		 "51": "小毛毛雨", "53": "毛毛雨", "55": "大毛毛雨",
		 "56": "冻毛毛雨", "57": "冻毛毛雨",
		 "61": "小雨", "63": "中雨", "65": "大雨",
		 "66": "冻雨", "67": "冻雨",
		 "71": "小雪", "73": "中雪", "75": "大雪", "77": "米雪",
		 "80": "阵雨", "81": "阵雨", "82": "强阵雨",
		 "85": "阵雪", "86": "阵雪",
		 "95": "雷暴", "96": "雷暴伴冰雹", "99": "雷暴伴冰雹"}[tostring]
		// "未知";

	def words:
		if $zh then {here: "当前位置", stale: "（数据已过期）", feels: "体感", humidity: "湿度",
			wind: "风速", rain: "降雨", refresh: "左键：刷新"}
		else {here: "Here", stale: "  (stale)", feels: "feels", humidity: "humidity",
			wind: "wind", rain: "rain", refresh: "left: refresh"} end;

	# Padded to one width: "Today" and "Mon  ", or two Han characters.
	def day($i):
		if $zh then (if $i == 0 then "今天" else strptime("%Y-%m-%d") | "周" + ["日", "一", "二", "三", "四", "五", "六"][.[6]] end)
		else (if $i == 0 then "Today" else strptime("%Y-%m-%d") | strftime("%a  ") end) end;

	def deg: round | tostring + "°";

	words as $w
	| .current as $c
	| .hourly as $h
	| .daily as $d
	| {
		# The icon hangs below the baseline and crowds the number; rise sits it
		# on the baseline, letter_spacing makes the gap a word space.
		text: "<span rise=\"1024\" letter_spacing=\"2560\">\($c.weather_code | icon($c.is_day == 1)) </span>\($c.temperature_2m | deg)",
		class: (if $stale then ["stale"] else [] end),
		tooltip: ([
			"<b>\(.city // $w.here | gsub("&"; "&amp;"))</b>  \($c.weather_code | if $zh then describe_zh else describe end)\(if $stale then $w.stale else "" end)",
			"\($c.temperature_2m | deg)C, \($w.feels) \($c.apparent_temperature | deg)C · \($w.humidity) \($c.relative_humidity_2m)% · \($w.wind) \($c.wind_speed_10m | round) km/h",
			"",
			([3, 6, 9, 12][] as $i
				| "<tt>\($h.time[$i][11:16])</tt>  \($h.weather_code[$i] | icon($h.is_day[$i] == 1))  \($h.temperature_2m[$i] | deg)  \($h.precipitation_probability[$i] // 0)% \($w.rain)"),
			"",
			(range($d.time | length) as $i
				| "<tt>\($d.time[$i] | day($i))</tt>  \($d.weather_code[$i] | icon(true))  \($d.temperature_2m_min[$i] | deg)–\($d.temperature_2m_max[$i] | deg)  \($d.precipitation_probability_max[$i] // 0)% \($w.rain)"),
			"",
			$w.refresh
		] | join("\n"))
	}
	' "$cache"
