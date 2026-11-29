#!/usr/bin/env bash
set -euo pipefail

if [[ $(dpkg-query -W -f='${Status}' ghelper-jammy 2>/dev/null || true) != 'install ok installed' ]]; then
    printf '%s\n' 'ghelper-jammy is already absent.'
    exit 0
fi

if (( EUID == 0 )); then
    exec /usr/bin/dpkg --remove ghelper-jammy
fi
exec /usr/bin/sudo /usr/bin/dpkg --remove ghelper-jammy
