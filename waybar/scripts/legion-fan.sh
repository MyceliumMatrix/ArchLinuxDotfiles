#!/usr/bin/env bash
set -u

HWMON_DIR="$(dirname "$(grep -l '^legion_hwmon$' /sys/class/hwmon/hwmon*/name 2>/dev/null | head -n1)")"

read_rpm() {
    local idx="$1"
    if [ -n "$HWMON_DIR" ] && [ -r "$HWMON_DIR/fan${idx}_input" ]; then
        cat "$HWMON_DIR/fan${idx}_input" 2>/dev/null || echo "0"
    else
        echo "0"
    fi
}

get_profile() {
    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl get 2>/dev/null || echo "balanced"
    else
        cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo "balanced"
    fi
}

set_profile() {
    local target="$1"
    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl set "$target" >/dev/null 2>&1
    fi
}

step_profile() {
    local dir="$1"
    local order=(power-saver balanced performance)
    local cur
    cur="$(get_profile)"
    for i in "${!order[@]}"; do
        if [ "${order[$i]}" = "$cur" ]; then
            if [ "$dir" = "up" ]; then
                next=$(( i + 1 < ${#order[@]} ? i + 1 : i ))
            else
                next=$(( i > 0 ? i - 1 : 0 ))
            fi
            set_profile "${order[$next]}"
            return 0
        fi
    done
    set_profile "balanced"
}

case "${1:-status}" in
    toggle-mode|step-up)
        step_profile "up"
        exit 0
        ;;
    step-down)
        step_profile "down"
        exit 0
        ;;
esac

PROFILE="$(get_profile)"
RPM1="$(read_rpm 1)"
RPM2="$(read_rpm 2)"

TEXT="󰈐 ${PROFILE^^} · ${RPM1} RPM"
TOOLTIP="Power Profile: ${PROFILE}\nFan 1: ${RPM1} RPM | Fan 2: ${RPM2} RPM\nClick/Scroll: cycle power profile"

printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$TEXT" "$TOOLTIP" "$PROFILE"
