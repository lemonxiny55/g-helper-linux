# Draft GitHub pre-release

**Title** G-Helper Linux 1.0.101 for Ubuntu 22.04 · preview 1
**Tag** v1.0.101-jammy.1-rc.1
**Branch** jammy/1.0.101-rc
**Upstream** utajum/g-helper-linux at v1.0.101, commit 793de0a930c0e0cb856590b8bf58882cabbd8734

## English release body

Unofficial amd64 preview of G-Helper Linux built for Ubuntu 22.04. Install the
DEB, then open **G-Helper (Jammy)**. Hardware writes are disabled by default.
An administrator can optionally grant one local account access to the supported
fan curve files, the ACPI battery end threshold, or both.

Hardware validation is limited to ASUS TUF A16 FA607PV, Ubuntu 22.04.5,
kernel 6.8 and glibc 2.35, using the local predecessor of this candidate.
The portable package and permission lifecycle have separate isolation tests.
PPT writes have no verified rollback and are unavailable in this launcher.
The tested amd-pstate-epp driver exposes no Boost switch. The corrected
battery service applied the saved threshold when started manually; automatic
restoration at a normal boot remains unverified. The preview is not a
compatibility assertion for other ASUS models. This preview uses Tabler icons and RNNoise; it omits the prebuilt RyzenAdj binary and GTCRN weights.

## 中文发布正文

面向 Ubuntu 22.04 的非官方 amd64 预览版。从应用菜单打开
**G-Helper（Jammy）**。硬件写权限默认关闭，管理员可选择仅向一个账户
开放风扇曲线、ACPI 电池充电上限或两项权限。

实机验证仅覆盖本地前代版本及 ASUS TUF A16 FA607PV、Ubuntu 22.04.5、
Linux 6.8、glibc 2.35。通用包的权限与安装流程在隔离环境另行验证。
PPT 写入和回滚未验证，测试机的 amd-pstate-epp 没有独立 Boost 开关。
电池恢复服务的新版开机自动触发尚待正常开机确认，已验证手动执行可恢复保存值。
此包使用 Tabler 图标和 RNNoise，不含预编译 RyzenAdj 或 GTCRN 权重。

## Fork and publication procedure

After approval, create a GitHub fork of utajum/g-helper-linux, preserve the
upstream history, add the fork URL as `origin`, and push the review branch.
Review inherited Actions before adding tags. In particular, disable or adapt
the upstream AppImage publishing workflow on the fork, which is manually triggered from the master branch.
Create the pre-release as a draft first. Attach the amd64 DEB, same-tag
corresponding-source archive and checksums. Verify asset URLs, source coverage,
release visibility and attribution before publishing. This file grants no
authorization to upload, push, open a PR or publish.

## Potential standalone upstream PRs

1. PipeWire 0.3.48 field compatibility and the glibc 2.35 build option.
2. Notification syntax compatibility with Jammy's libnotify.
3. Load saved fan curves first, allow editing while firmware is active, and
   apply as a checked batch. Keep disable/readback and 6.8 PWM rounding in the
   same regression test or a follow-up patch.
4. Treat charge-limit failures as failures and show the actual hardware
   threshold. Keep the host-specific unit and package access helper downstream.
5. Review the SVG dependency and the license metadata as a separate issue.
   The preview's Tabler-only asset selection is a downstream policy choice.
