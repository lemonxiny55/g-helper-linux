#!/bin/bash
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
umask 077

[[ $EUID == 0 ]] || { echo 'Administrator privileges required.' >&2; exit 1; }
source /usr/lib/ghelper-jammy/hardware-sysfs.sh
dir=/etc/ghelper-jammy
state=$dir/access
action=${1:-status}
exec 9>/run/lock/ghelper-jammy-access.lock
flock -x 9
if [[ $action == enable-cpu || $action == disable-cpu ]]; then
    exec /usr/bin/python3 -I -B /usr/lib/ghelper-jammy/cpu-limit.py "$@"
fi

private_group() {
    [[ $account =~ ^[a-z_][a-z0-9_-]*$ && $gid =~ ^[1-9][0-9]*$ ]] || return 1
    [[ $(id -u -- "$account") -gt 0 && $(id -g -- "$account") == "$gid" ]] || return 1
    [[ $(getent passwd | awk -F: -v gid="$gid" '$4 == gid {print $1}') == "$account" ]] || return 1
    local members
    members=$(getent group "$gid" | cut -d: -f4)
    [[ -z $members || $members == "$account" ]]
}
sync_nodes() {
    local change=$1 wanted=$2 node owner group
    if [[ $change == grant ]]; then
        private_group || { echo 'A dedicated primary group is required.' >&2; return 1; }
    fi
    while IFS= read -r node; do
        read -r owner group < <(stat -c '%u %g' -- "$node") || return 1
        [[ $owner == 0 ]] || continue
        if [[ $change == grant && ($group == 0 || $group == "$gid") ]]; then
            chgrp -- "$gid" "$node" || return 1
            chmod -- g+w "$node" || return 1
        elif [[ $change == revoke && $group == "$gid" ]]; then
            chmod -- g-w "$node" || return 1
            chgrp -- 0 "$node" || return 1
        fi
    done < <(
        if [[ $wanted == fans || $wanted == all ]]; then fan_nodes; fi
        if [[ $wanted == battery || $wanted == all ]]; then battery_node; fi
    )
}
load_state() {
    [[ -f $state ]] || return 1
    read -r account gid scope < "$state"
    [[ $account =~ ^[a-z_][a-z0-9_-]*$ && $gid =~ ^[1-9][0-9]*$ && $scope =~ ^(fans|battery|all)$ ]] || return 1
}
set_boot() {
    local cmd=$1
    if [[ -d /run/systemd/system ]]; then
        systemctl "$cmd" "ghelper-jammy-battery@$account.service"
    fi
}

case "$action" in
    enable)
        [[ $# == 3 && $3 =~ ^(fans|battery|all)$ ]] || { echo 'Usage: ghelper-jammy-access enable ACCOUNT fans|battery|all' >&2; exit 2; }
        account=$2
        gid=$(id -g -- "$account")
        scope=$3
        private_group || { echo 'Select an account whose primary group is private.' >&2; exit 1; }
        if [[ -e $state ]]; then
            if ! cmp -s "$state" <(printf '%s %s %s\n' "$account" "$gid" "$scope"); then
                echo 'Disable the existing grant before changing account or scope.' >&2
                exit 1
            fi
        fi
        if [[ $scope != battery && -z $(fan_nodes) ]]; then echo 'No supported ASUS fan curves found.' >&2; exit 1; fi
        if [[ $scope != fans && -z $(battery_node) ]]; then echo 'No single supported ACPI battery threshold found.' >&2; exit 1; fi
        install -d -m 0755 "$dir"
        tmp=$(mktemp "$dir/.access.XXXXXXXX")
        trap 'rm -f -- "$tmp"' EXIT
        printf '%s %s %s\n' "$account" "$gid" "$scope" > "$tmp"
        chmod 0644 "$tmp"
        mv -fT -- "$tmp" "$state"
        if ! sync_nodes grant "$scope" || { [[ $scope != fans ]] && ! set_boot enable; }; then
            sync_nodes revoke "$scope"
            set_boot disable || true
            rm -f -- "$state"
            exit 1
        fi
        ;;
    disable)
        if load_state; then
            if [[ $scope != fans && -d /run/systemd/system ]]; then
                systemctl stop "ghelper-jammy-battery@$account.service"
                set_boot disable
            fi
            # Remove opt-in before revoking so udev cannot put the grant back.
            rm -f -- "$state"
            sync_nodes revoke "$scope"
            rmdir "$dir" 2>/dev/null || true
        fi
        ;;
    sync)
        if load_state; then sync_nodes grant "$scope"; fi
        ;;
    revoke)
        if load_state; then sync_nodes revoke "$scope"; fi
        ;;
    boot)
        load_state && [[ ${2:-} == "$account" && $scope != fans ]] || exit 1
        for attempt in {1..40}; do
            if [[ -n $(battery_node) ]]; then
                sync_nodes grant battery
                exit 0
            fi
            sleep .5
        done
        echo 'No supported ACPI battery threshold became available.' >&2
        exit 1
        ;;
    status)
        if load_state; then printf '%s (%s)\n' "$account" "$scope"; else echo 'Hardware writes are disabled.'; fi
        ;;
    *) echo 'Usage: ghelper-jammy-access [enable ACCOUNT fans|battery|all | disable | status | enable-cpu ACCOUNT [MHz] | disable-cpu]' >&2; exit 2 ;;
esac
