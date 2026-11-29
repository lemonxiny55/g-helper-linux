#!/bin/bash
# Canonical kernel attributes supported by this package.

fan_nodes() {
    local dir fan point attribute
    local -a curve
    for dir in /sys/devices/platform/asus-nb-wmi/hwmon/hwmon*; do
        [[ -r "$dir/name" && $(<"$dir/name") == asus_custom_fan_curve ]] || continue
        for fan in 1 2 3; do
            curve=("$dir/pwm${fan}_enable")
            for point in {1..8}; do
                curve+=("$dir/pwm${fan}_auto_point${point}_temp" "$dir/pwm${fan}_auto_point${point}_pwm")
            done
            for attribute in "${curve[@]}"; do
                [[ -f $attribute && ! -L $attribute ]] || continue 2
            done
            cat -- "${curve[0]}" >/dev/null 2>&1 || continue
            printf '%s\n' "${curve[@]}"
        done
    done
}

battery_node() {
    local dir real
    local -a eligible=()
    for dir in /sys/class/power_supply/{BAT0,BAT1,BATC,BATT}; do
        [[ -r "$dir/type" && $(<"$dir/type") == Battery ]] || continue
        [[ -r "$dir/present" && $(<"$dir/present") == 1 ]] || continue
        real=$(readlink -e "$dir/charge_control_end_threshold") || continue
        [[ $real =~ ^/sys/devices/.*/PNP0C0A:[[:xdigit:]]{2}/power_supply/(BAT0|BAT1|BATC|BATT)/charge_control_end_threshold$ ]] || continue
        eligible+=("$real")
    done
    if [[ ${#eligible[@]} == 1 ]]; then
        printf '%s\n' "${eligible[0]}"
    fi
}
