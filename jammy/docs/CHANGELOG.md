# Jammy changelog / Jammy 更新记录

## 1.0.101-1+jammy5~rc3 · 2026-12-06

- Restore opted-in ASUS fan curves at app startup for the current mode.
  The launcher supports desktop autostart and startup avoids the full mode switch.
- Add an opt-in Balanced CPU maximum-frequency control for `amd-pstate-epp`.
  The main window can save a ceiling for boot or restore the previous ceilings.
  Other modes release the RC3 ceiling. Fresh installations keep system limits.
- Scope the CPU service to an administrator-selected account, verify per-policy
  writes and rollback, and preserve opted-in settings on a compatible upgrade.
- Record normal-boot CPU ceiling readback on the test laptop and the TurtleBot3
  comparison in [Validation](VALIDATION.md).

### 中文

- 修复启动后按当前性能档自动应用已授权、已启用的 ASUS 风扇曲线。桌面自启动
  走独立的风扇恢复路径，保留当前性能档。
- 为 `amd-pstate-epp` 添加独立授权的均衡档 CPU 频率上限。可从主窗口保存开机上限，
  也可恢复原上限。切出均衡档时释放限频。新安装使用系统上限。
- 限频服务只接受管理员指定的账户，逐项确认应用和回滚，兼容版本升级保留授权设置。
- [验证记录](VALIDATION.md) 收录了正常开机后的限频读回确认及 TurtleBot3 仿真对照。

## 1.0.101-1+jammy5~rc1 · 2026-11-29

- Imported upstream v1.0.101 with its history and notices. Kept the Jammy
  compatibility, checked fan-curve and verified battery readback fixes.
- Made permission grants opt-in and account-neutral. Added independent fan and
  battery access scopes, an optional same-user battery boot service, and
  maintainer scripts that revoke package-managed access on removal.
- Removed the prebuilt RyzenAdj ELF and the MS-PL SVG dependency. Included
  editable Tabler artwork, rendered at build time, native dependency notices,
  an exact NuGet lock and corresponding application source. Kept RNNoise and
  omitted the optional GTCRN engine pending model provenance verification.
- Previous physical validation is limited to one FA607PV and the stated Jammy
  stack. The portable permissions were prepared for broader testing.

### 中文

- 基于上游 v1.0.101，保留 Jammy 兼容、风扇曲线应用与电池阈值读回修复。
- 默认只读。管理员可选择一个本地账户，分别授权风扇或电池，卸载时撤销。
- 去掉预编译 RyzenAdj 和 MS-PL SVG 依赖，提供 Tabler 图标源码、第三方声明、
  NuGet 版本锁及应用对应源码。保留 RNNoise，暂不分发出处未核实的 GTCRN 权重。
- 实机覆盖范围仍为单台 FA607PV 的验证环境，其他机型支持待验证。
