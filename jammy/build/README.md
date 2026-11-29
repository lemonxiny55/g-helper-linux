# Build the Jammy DEB

Use an amd64 Ubuntu 22.04 VM or container. System libraries are never copied
from a later Ubuntu release. Install build dependencies in that environment:

```sh
sudo apt-get install -y build-essential clang-14 pkg-config libpipewire-0.3-dev \
  libwayland-dev libwayland-bin zlib1g-dev libcairo2 librsvg2-2 python3 \
  libfontconfig1 libicu70 libssl3 file desktop-file-utils ca-certificates curl
```

The candidate was built with official .NET SDK 10.0.404 and NativeAOT runtime 10.0.15. Use this SDK to reproduce the locked restore. It may be unpacked into a user-owned directory. Put
`dotnet` on PATH or set `JAMMY_DOTNET_DIR`. Then:

```sh
./jammy/build/build.sh
./jammy/packaging/package.sh
```

The build uses `src/packages.lock.json` and an isolated cache. Optional
`JAMMY_TOOLCHAIN_ROOT` and `JAMMY_NUGET_PACKAGES` paths select a pre-existing
Jammy toolchain and cache. Output is under `release-out/`; `release-out/ghelper`
is an intermediate. The archive generated from the release Git commit holds the
preferred source, patch history reference, build scripts, documentation and
notices. Packaging the cloned source does not require root or launch the app
against the host. Do not run the upstream AppImage installer for this package.
