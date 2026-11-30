#!/bin/bash
set -euo pipefail
umask 077

session_runtime=${XDG_RUNTIME_DIR:?Start G-Helper from your graphical session}
private_home=$HOME/.local/state/ghelper-jammy/home
private_runtime="$session_runtime/ghelper-jammy"
config="$private_home/.config/ghelper/config.json"
if [[ ${1:-} == --jammy-autostart ]]; then
    shift
    [[ -r $config ]] || exit 0
    if ! /usr/bin/python3 -I -B - "$config" <<'PYCODE'
import json
import sys

try:
    with open(sys.argv[1]) as stream:
        value = json.load(stream).get("autostart")
    sys.exit(0 if type(value) is int and value == 1 else 1)
except (OSError, ValueError, AttributeError):
    sys.exit(1)
PYCODE
    then
        exit 0
    fi
fi
mkdir -p "$private_home/.config/ghelper" "$private_runtime"
if [[ ! -e "$config" ]]; then
    (set -o noclobber; printf '%s\n' '{"autostart":0}' > "$config") 2>/dev/null || test -f "$config"
fi

mounts=(--bind "$private_home" "$private_home" --bind "$private_runtime" "$private_runtime")
if [[ -d /tmp/.X11-unix ]]; then
    mounts+=(--ro-bind /tmp/.X11-unix /tmp/.X11-unix)
fi
if [[ -n ${WAYLAND_DISPLAY:-} && -S "$session_runtime/$WAYLAND_DISPLAY" ]]; then
    mounts+=(--ro-bind "$session_runtime/$WAYLAND_DISPLAY" "$private_runtime/$WAYLAND_DISPLAY")
fi
for node in /dev/nvidiactl /dev/nvidia0; do
    if [[ -c "$node" ]]; then
        mounts+=(--dev-bind "$node" "$node")
    fi
done

# Bind only exact nodes the desktop user already has permission to write.
source /usr/lib/ghelper-jammy/hardware-sysfs.sh
if [[ -r /etc/ghelper-jammy/access ]]; then
    read -r account gid scope < /etc/ghelper-jammy/access
    if [[ $(id -un) == "$account" && $(id -g) == "$gid" ]]; then
        while IFS= read -r node; do
            if [[ -w $node && $(stat -c '%u:%g' -- "$node") == "0:$gid" ]]; then
                mounts+=(--bind "$node" "$node")
            fi
        done < <(
            if [[ $scope == fans || $scope == all ]]; then fan_nodes; fi
            if [[ $scope == battery || $scope == all ]]; then battery_node; fi
        )
    fi
fi

exec /usr/bin/bwrap --unshare-net --unshare-ipc --unshare-pid --cap-drop ALL \
    --ro-bind / / --ro-bind /sys /sys --proc /proc --dev /dev \
    --tmpfs /dev/shm --tmpfs /tmp --tmpfs /run/dbus \
    "${mounts[@]}" --chdir "$private_home" \
    --setenv HOME "$private_home" --setenv PATH /usr/bin:/bin \
    --setenv XDG_CONFIG_HOME "$private_home/.config" --setenv XDG_CACHE_HOME "$private_home/.cache" \
    --setenv XDG_DATA_HOME "$private_home/.local/share" --setenv XDG_RUNTIME_DIR "$private_runtime" \
    --setenv XAUTHORITY "${XAUTHORITY:-$HOME/.Xauthority}" \
    --setenv DBUS_SESSION_BUS_ADDRESS "${DBUS_SESSION_BUS_ADDRESS:-unix:path=$session_runtime/bus}" \
    --unsetenv APPIMAGE -- /usr/bin/setpriv --no-new-privs \
    /opt/ghelper-jammy/1.0.101/ghelper "$@"
