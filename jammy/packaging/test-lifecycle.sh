#!/usr/bin/env bash
set -euo pipefail
package=$(realpath -- "${1:?Provide the DEB to test}")
older=${2:-}
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
root="$fixture/root"
if [[ -n $older ]]; then
    dpkg-deb -R "$(realpath -- "$older")" "$fixture/legacy"
    printf 'tester 1707\n' > "$fixture/legacy/opt/ghelper-jammy/1.0.101/fan-account"
    dpkg-deb --root-owner-group --build "$fixture/legacy" "$fixture/legacy.deb" >/dev/null
fi
mkdir -p "$root"/{usr/bin,usr/sbin,lib64,lib/x86_64-linux-gnu,var/lib/dpkg,etc,run/lock,run/systemd/system,run/udev,packages,proc,dev,tmp}
ln -s usr/bin "$root/bin"
ln -s usr/sbin "$root/sbin"
touch "$root/var/lib/dpkg/status"
for name in bash dash dpkg dpkg-deb dpkg-split id getent awk readlink cat rm mv mkdir rmdir cmp stat chmod cut install mktemp sleep flock tar xz basename gzip timeout tee sed grep touch ln readelf env chgrp chown true tr dpkg-query find sort wc stat date diff ldconfig start-stop-daemon python3; do
    exe=$(command -v "$name" || true)
    if [[ $name == python3 ]]; then exe=/usr/bin/python3; fi
    [[ $exe == /* ]] || exe="/usr/bin/$name"
    [[ -x $exe ]] || continue
    place=usr/bin
    [[ $exe == *sbin/* ]] && place=usr/sbin
    cp -L -- "$exe" "$root/$place/$name"
    while IFS= read -r dep; do
        cp -L --parents -- "$dep" "$root"
    done < <(ldd "$exe" 2>/dev/null | awk '/=> \// {print $3} /^[[:space:]]*\// {print $1}')
done
ln -s dash "$root/usr/bin/sh"
cat > "$root/etc/passwd" <<'PASSWD'
root:x:0:0:root:/root:/bin/bash
tester:x:1701:1707:tester:/home/tester:/bin/bash
shared-a:x:1801:1800:shared a:/home/shared-a:/bin/bash
shared-b:x:1802:1800:shared b:/home/shared-b:/bin/bash
PASSWD
cat > "$root/etc/group" <<'GROUP'
root:x:0:
tester:x:1707:
shared:x:1800:
GROUP
printf 'passwd: files\ngroup: files\n' > "$root/etc/nsswitch.conf"
mv "$root/usr/bin/chgrp" "$root/usr/bin/real-chgrp"
mv "$root/usr/bin/stat" "$root/usr/bin/real-stat"
cat > "$root/usr/bin/chgrp" <<'CHGRP'
#!/bin/bash
# The test user namespace only maps ID 0. Record the simulated group.
printf '%s:%s\n' "$2" "$3" >> /run/fixture-owners
CHGRP
cat > "$root/usr/bin/stat" <<'STAT'
#!/bin/bash
node=${@: -1}
if [[ $1 == -c && $node == /sys/* && ($2 == '%u %g' || $2 == '%g') ]]; then
    group=$(awk -F: -v path="$node" 'substr($0,length($1)+2)==path {g=$1} END {print g+0}' /run/fixture-owners)
    if [[ $2 == '%u %g' ]]; then printf '0 %s\n' "$group"; else printf '%s\n' "$group"; fi
else
    exec /usr/bin/real-stat "$@"
fi
STAT
touch "$root/run/fixture-owners"
cat > "$root/usr/bin/systemctl" <<'CTL'
#!/bin/bash
printf '%s\n' "$*" >> /run/fixture-systemctl
case "$1" in
 enable) mkdir -p /etc/systemd/system/multi-user.target.wants; ln -sf "/lib/systemd/system/ghelper-jammy-battery@.service" "/etc/systemd/system/multi-user.target.wants/$2" ;;
 disable) rm -f "/etc/systemd/system/multi-user.target.wants/$2" ;;
 daemon-reload|stop|try-restart) ;;
 *) exit 127 ;;
esac
CTL
printf '#!/bin/sh\nexit 0\n' > "$root/usr/bin/udevadm"
chmod 0755 "$root"/usr/bin/{chgrp,stat,systemctl,udevadm}
cat > "$root/check" <<'CHECK'
#!/bin/bash
set -euo pipefail
umask 022
cfg=/etc/ghelper-jammy/access
cpu_cfg=/var/lib/ghelper-jammy-cpu/settings.json
cpu_run=/run/ghelper-jammy-cpu
policy=/sys/devices/system/cpu/cpufreq/policy0
battery=/sys/devices/LNXSYSTM:00/PNP0C0A:01/power_supply/BAT1
fans=/sys/devices/platform/asus-nb-wmi/hwmon/hwmon9
mkdir -p "$battery" "$fans" /sys/class/power_supply /sys/fixture
ln -s "$battery" /sys/class/power_supply/BAT1
printf 'Battery\n' > "$battery/type"
printf '1\n' > "$battery/present"
printf '100\n' > "$battery/charge_control_end_threshold"
printf '55\n' > /sys/fixture/untouched
printf 'asus_custom_fan_curve\n' > "$fans/name"
for fan in 1 2; do
    printf '2\n' > "$fans/pwm${fan}_enable"
    for point in {1..8}; do
        printf '50\n' > "$fans/pwm${fan}_auto_point${point}_temp"
        printf '127\n' > "$fans/pwm${fan}_auto_point${point}_pwm"
    done
done
set -x
if [[ -f /packages/legacy.deb ]]; then
    dpkg --force-depends -i /packages/legacy.deb
    [[ -f /opt/ghelper-jammy/1.0.101/fan-account ]]
    [[ -L /lib/systemd/system/multi-user.target.wants/ghelper-jammy-battery.service ]]
fi
dpkg --force-depends -i /packages/current.deb
[[ ! -e /opt/ghelper-jammy/1.0.101/fan-account ]]
[[ ! -L /lib/systemd/system/multi-user.target.wants/ghelper-jammy-battery.service ]]
[[ ! -e $cfg ]]
[[ ! -e $cpu_cfg && ! -e $cpu_run ]]
! grep -q '^enable ' /run/fixture-systemctl
[[ $(real-stat -c %a "$battery/charge_control_end_threshold") == 644 ]]
[[ $(real-stat -c %a "$fans/pwm1_enable") == 644 ]]
: > /run/fixture-owners
if ghelper-jammy-access enable root all; then exit 1; fi
if ghelper-jammy-access enable shared-a all; then exit 1; fi

ghelper-jammy-access enable tester fans
[[ $(<"$cfg") == 'tester 1707 fans' ]]
[[ $(real-stat -c %a "$fans/pwm1_enable") == 664 ]]
[[ $(real-stat -c %a "$battery/charge_control_end_threshold") == 644 ]]
[[ $(wc -l < /run/fixture-owners) == 34 ]]
ghelper-jammy-access disable
[[ $(real-stat -c %a "$fans/pwm1_enable") == 644 ]]
ghelper-jammy-access enable tester battery
[[ $(real-stat -c %a "$battery/charge_control_end_threshold") == 664 ]]
[[ $(real-stat -c %a "$fans/pwm1_enable") == 644 ]]
[[ -L /etc/systemd/system/multi-user.target.wants/ghelper-jammy-battery@tester.service ]]
if ghelper-jammy-access boot shared-a; then exit 1; fi
ghelper-jammy-access boot tester
[[ $(<"$battery/charge_control_end_threshold") == 100 ]]

# A configured CPU grant has already been applied in the current boot.
mkdir -p "${cpu_cfg%/*}" "$cpu_run" "$policy"
printf '{"uid":1701,"gid":1707,"target":4000}\n' > "$cpu_cfg"
printf '{"policy0":{"cpus":["0"],"original":5313000,"managed":[4000000]}}\n' > "$cpu_run/ceilings.json"
printf 'amd-pstate-epp\n' > "$policy/scaling_driver"
printf '0\n' > "$policy/related_cpus"
printf '400000\n' > "$policy/scaling_min_freq"
printf '5313000\n' > "$policy/cpuinfo_max_freq"
printf '4000000\n' > "$policy/scaling_max_freq"
mkdir -p /etc/systemd/system/multi-user.target.wants
ln -s /lib/systemd/system/ghelper-jammy-cpu.service /etc/systemd/system/multi-user.target.wants/ghelper-jammy-cpu.service

# A normal dpkg replacement retains the grant, saved target, and ceiling.
dpkg --force-depends -i /packages/current.deb
[[ $(<"$cfg") == 'tester 1707 battery' ]]
[[ $(real-stat -c %a "$battery/charge_control_end_threshold") == 664 ]]
[[ $(<"$cpu_cfg") == '{"uid":1701,"gid":1707,"target":4000}' ]]
[[ $(<"$policy/scaling_max_freq") == 4000000 ]]
grep -q '^try-restart ghelper-jammy-cpu.service$' /run/fixture-systemctl
dpkg --purge ghelper-jammy
[[ ! -e $cfg && ! -e /usr/sbin/ghelper-jammy-access ]]
[[ ! -e $cpu_cfg && ! -e $cpu_run ]]
[[ ! -L /etc/systemd/system/multi-user.target.wants/ghelper-jammy-cpu.service ]]
[[ $(<"$policy/scaling_max_freq") == 5313000 ]]
[[ ! -L /etc/systemd/system/multi-user.target.wants/ghelper-jammy-battery@tester.service ]]
[[ $(real-stat -c %a "$battery/charge_control_end_threshold") == 644 ]]
[[ $(<"$battery/charge_control_end_threshold") == 100 ]]
[[ $(<"$fans/pwm1_enable") == 2 ]]
[[ $(real-stat -c %a /sys/fixture/untouched) == 644 && $(</sys/fixture/untouched) == 55 ]]
echo 'PASS: install defaults, grant retention on replacement, CPU ceiling restoration on purge, scoped access and untouched hardware values'
CHECK
chmod 0755 "$root/check"
mounts=()
if [[ -f "$fixture/legacy.deb" ]]; then mounts=(--ro-bind "$fixture/legacy.deb" /packages/legacy.deb); fi
python_lib=$(/usr/bin/python3 -I -B -c 'import sysconfig; print(sysconfig.get_path("stdlib"))')
bwrap --unshare-user --uid 0 --gid 0 --cap-add ALL --unshare-pid --unshare-net \
    --bind "$root" / --proc /proc --dev /dev --ro-bind "$package" /packages/current.deb \
    --ro-bind "$python_lib" "$python_lib" \
    "${mounts[@]}" --clearenv --setenv PATH /usr/sbin:/usr/bin:/sbin:/bin --setenv LC_ALL C --chdir / -- /check
