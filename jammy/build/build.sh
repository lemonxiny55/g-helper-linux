#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"
work="$root/.build"
mkdir -p "$work"/{home,nuget,tmp} "$root/release-out"

sdk=${JAMMY_DOTNET_DIR:-$(dirname -- "$(readlink -f -- "$(command -v dotnet)")")}
toolchain=${JAMMY_TOOLCHAIN_ROOT:-}
toolbin=
pkg_config=
if [[ -n $toolchain ]]; then
    toolbin="$toolchain/bin:"
    pkg_config="$toolchain/usr/lib/x86_64-linux-gnu/pkgconfig"
fi
env -i HOME="$work/home" PATH="$sdk:${toolbin}/usr/bin:/bin" DOTNET_ROOT="$sdk" \
    DOTNET_CLI_HOME="$work/home" DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 \
    NUGET_PACKAGES="${JAMMY_NUGET_PACKAGES:-$work/nuget}" \
    NUGET_FALLBACK_PACKAGES="${JAMMY_NUGET_FALLBACK:-}" \
    PKG_CONFIG_PATH="$pkg_config" PKG_CONFIG_SYSROOT_DIR="$toolchain" PKG_CONFIG_ALLOW_SYSTEM_LIBS=1 \
    TMPDIR="$work/tmp" LANG=C.UTF-8 NuGetAudit=false PathMap="$root=/src/g-helper-linux" \
    bash "$root/build.sh"
install -m 0755 "$root/dist/ghelper" "$root/release-out/ghelper"
env -i HOME="$work/home" PATH=/usr/bin:/bin LANG=C.UTF-8 \
    bash "$root/scripts/verify-embedded.sh" "$root/release-out/ghelper"
