# Copyright, notices and corresponding source

The RC3 release changes G-Helper Linux v1.0.101 as of 2026-12-06. G-Helper Linux
by utajum and contributors, and the original G-Helper by seerge and
contributors, are distributed under GNU GPL version 3. Keep the upstream
README credits, history, license and individual file notices. Use this
release's same-tag source archive for the exact application, native helper
sources, patches and build and installation scripts. Installers and
binary redistributors should keep this file and the accompanying license
texts. See [GPLv3 sections 1, 5 and 6](https://www.gnu.org/licenses/gpl-3.0.html).

| Component | License and copyright evidence | Source used for this build |
|---|---|---|
| G-Helper Linux | GPL-3.0, utajum and contributors | [v1.0.101 base](https://github.com/utajum/g-helper-linux/tree/793de0a930c0e0cb856590b8bf58882cabbd8734); use this release tag for the modifications |
| G-Helper, original project | GPL-3.0, seerge and contributors | [upstream project](https://github.com/seerge/g-helper); ported code/assets and upstream notices remain in the release tree |
| Avalonia 12.2.0 | MIT, Avalonia contributors | [source](https://github.com/AvaloniaUI/Avalonia/tree/5d9e6d1b0e87337f74f233bead580db186412357) |
| LiveCharts2 2.2.0 | MIT, Alberto Rodríguez and contributors | [source](https://github.com/beto-rodriguez/LiveCharts2/tree/0825e6988426de287f51d7ea6e92ef3e43ff9ef1) |
| HidSharpCore 1.3.0 | Apache-2.0, James F. Bellinger and InfinityGhost | [source at NuGet's commit](https://github.com/InfinityGhost/HidSharpCore/tree/bca4aee1c349985b0119eed24aba83e2dd63492d) |
| MicroCom 0.11.7 | MIT, MicroCom contributors | [source](https://github.com/kekekeks/MicroCom/tree/cd2fa3c89525fbe7b46bd13f9ec8c77bd829e815) |
| Tmds.DBus.Protocol 0.94.1 | MIT, Tom Deseyn and contributors | [source](https://github.com/tmds/Tmds.DBus/tree/b4a7fed0b878f74cb54f7cca84d2889af4e596ba) |
| SkiaSharp 4.148.0 and HarfBuzzSharp 14.2.0 | MIT bindings; native components carry the package's third-party notices | [source, native build recipes and submodules](https://github.com/mono/SkiaSharp/tree/4e4ce7af7ea8702593af5aeb25d05c65ffb74e90) |
| .NET NativeAOT Linux 10.0.15 runtime | MIT and .NET Linux runtime third-party notices | [source and build recipes at the NuGet-recorded commit](https://github.com/dotnet/dotnet/tree/8e0f8ed2312954727f8919d7d1c2f78b483b4ee7) |
| wlr-randr 0.5.0 and protocol | MIT, Purism SPC and contributors | vendored preferred source in `vendor/wlr-randr` |
| RNNoise | BSD-3-Clause, Mozilla, Jean-Marc Valin, Xiph.Org and Mark Borgerding | vendored C and model arrays in `audio-helper/rnnoise` |
| Tabler icons | MIT, Paweł Kuna and contributors | original editable SVG copies in `src/UI/Assets/Icons/tabler`; [source project](https://github.com/tabler/tabler-icons) |
| GPU helper and eBPF filter | Included as part of upstream application code | `vendor/gpu-helper` |
| PipeWire, Wayland and desktop/system libraries | System-provided shared libraries, separate Ubuntu packages | binary links against installed system libraries; their source and notices are available from Ubuntu and their upstream projects |

`src/packages.lock.json` is the exact NuGet version and integrity lock.
Build tools and inactive restore-only Windows/macOS packages are not shipped in
the DEB. SkiaSharp's notices cover the native code received in its NuGet
packages. `SOURCE-REFERENCES.tsv` lists fixed source revisions and how to
obtain dependency source archives. Original `vendor/ryzenadj/LICENSE` and
version/provenance are retained for reference; the copied RyzenAdj ELF is
excluded. The optional GTCRN engine is also omitted. The upstream weight
header's ONNX digest did not match the model revisions located in the public
repository. RNNoise remains included. The GTCRN notice is retained for
attribution. The GPL-incompatible MS-PL `Svg.Custom` is excluded from the
Ubuntu build. Check that every referenced preferred source and any required
native build inputs remain obtainable when publishing the package.

For native source, clone the pinned SkiaSharp commit with its submodules
and run its documented native dependency sync using the pinned Skia
`DEPS` file. The exact Skia submodule is recorded in `SOURCE-REFERENCES.tsv`;
HarfBuzz and other native inputs are pinned by that Skia tree's build
metadata. The .NET VMR source includes its runtime source in `src/runtime`.
The two build recipes are part of the corresponding source references.
