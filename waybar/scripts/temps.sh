#!/usr/bin/env bash

# 1. Get CPU Temperature (looks for x86_pkg_temp or falls back to thermal_zone0)
cpu_temp="N/A"
for zone in /sys/class/thermal/thermal_zone*; do
    if [[ -f "$zone/type" ]] && [[ "$(cat "$zone/type")" == "x86_pkg_temp" ]]; then
        raw_cpu=$(cat "$zone/temp")
        cpu_temp=$((raw_cpu / 1000))
        break
    fi
done

# Fallback if x86_pkg_temp isn't present
if [[ "$cpu_temp" == "N/A" ]] && [[ -f /sys/class/thermal/thermal_zone0/temp ]]; then
    raw_cpu=$(cat /sys/class/thermal/thermal_zone0/temp)
    cpu_temp=$((raw_cpu / 1000))
fi

# 2. Get NVIDIA GPU Temperature
if command -v nvidia-smi &> /dev/null; then
    gpu_temp=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n 1)
else
    gpu_temp="N/A"
fi

# 3. Determine CSS warning class based on max temp
max_temp=0
[[ "$cpu_temp" =~ ^[0-9]+$ ]] && (( cpu_temp > max_temp )) && max_temp=$cpu_temp
[[ "$gpu_temp" =~ ^[0-9]+$ ]] && (( gpu_temp > max_temp )) && max_temp=$gpu_temp

class="normal"
if (( max_temp >= 85 )); then
    class="critical"
elif (( max_temp >= 72 )); then
    class="warning"
fi

# 4. Output JSON for Waybar
# Note: Requires a Nerd Font for the icons ( and 󰢮)
text=" ${cpu_temp}°C  󰢮 ${gpu_temp}°C"
tooltip="CPU Package: ${cpu_temp}°C\rNVIDIA GPU: ${gpu_temp}°C"

printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$text" "$tooltip" "$class"
