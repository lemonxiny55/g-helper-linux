#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
target="$root/release-out/ghelper"
audit_dir="$root/.build/native-audit"
mkdir -p "$audit_dir"
glibc=$(/usr/bin/getconf GNU_LIBC_VERSION)
glibc=${glibc#glibc }
printf 'Host glibc %s\n' "$glibc"

resources=(libSkiaSharp.so libHarfBuzzSharp.so ghelper-audio wlr-randr gpu-helper)
shell_helpers=(gpu-block-helper.sh ghelper-gpu-boot.sh)
for resource in "${resources[@]}" "${shell_helpers[@]}"; do
    /usr/bin/env -i HOME="$root/.build/home" PATH=/usr/bin:/bin XDG_CURRENT_DESKTOP=GNOME \
        "$target" --extract-helper "$resource" "$audit_dir/$resource" >/dev/null
done

printf '%-24s %-17s %s\n' FILE GLIBC_MAX HOST_LINKER
failed=0
for binary in "$target" "${resources[@]/#/$audit_dir/}"; do
    name=${binary##*/}
    /usr/bin/readelf -W -h -l -d -V "$binary" > "$audit_dir/$name.readelf.txt"
    glibc_max=$(awk '/^Version needs section/ { needed = 1 } needed' "$audit_dir/$name.readelf.txt" \
        | (grep -oE 'Name: GLIBC_[0-9]+(\.[0-9]+)+' || true) \
        | sed 's/Name: GLIBC_//' | sort -Vu | tail -n 1)
    status=ok
    if [[ -n "$glibc_max" && $(printf '%s\n' "$glibc" "$glibc_max" | sort -V | tail -n 1) != "$glibc" ]]; then
        status=incompatible-glibc
        failed=1
    fi
    if grep -Eq '\(NEEDED\)|Requesting program interpreter' "$audit_dir/$name.readelf.txt"; then
        if ! /usr/bin/env -i PATH=/usr/bin:/bin LC_ALL=C /usr/bin/ldd -r -v "$binary" > "$audit_dir/$name.ldd.txt" 2>&1 ||
            grep -qE 'not found|undefined symbol' "$audit_dir/$name.ldd.txt"; then
            status=unresolved
            failed=1
        fi
    else
        status=static
    fi
    printf '%-24s %-17s %s\n' "$name" "${glibc_max:--}" "$status"
done
for script in "${shell_helpers[@]}"; do
    if /usr/bin/bash -n "$audit_dir/$script"; then
        printf '%-24s %-17s %s\n' "$script" - 'shell syntax ok'
    else
        failed=1
    fi
done
exit "$failed"
