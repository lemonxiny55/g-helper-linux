# G-Helper Linux 1.0.101 for Ubuntu 22.04 · RC3

Unofficial amd64 compatibility pre-release based on G-Helper Linux v1.0.101.
Credits go to utajum, seerge and the upstream contributors.

- **Fan startup restore.** When fan access and auto-apply are enabled, the app
  loads the saved curves for the current mode without switching performance modes.
- **Balanced CPU ceiling.** On supported `amd-pstate-epp` systems, separately
  authorize CPU control, then enter a ceiling in MHz in the main window. The
  service applies the saved value on boot in Balanced and restores previous
  ceilings on leaving Balanced. **Use system limit** clears the saved value.
- **Defaults.** Fresh installs keep the system CPU ceiling and require explicit
  grants for hardware writes. No personal fan curves or other tuning is shipped.

On ASUS TUF A16 FA607PV (Ryzen 9 7940HX / RTX 4060 Laptop GPU, Ubuntu 22.04.5
LTS amd64, Linux 6.8.0-149-generic, glibc 2.35), normal boot restored the saved
4000 MHz Balanced ceiling. A single 75 s per condition TurtleBot3 Gazebo
comparison with ROS 2 Humble, Nav2 and RViz measured **−10.2 °C mean CPU
temperature**, **−43.8% CPU package power** and **−22.8% CPU fan RPM**.
Gazebo RTF was 0.99969 → 0.99960. The test used the same user-supplied fan
curves in both conditions and covered one scene. It did not measure acoustics,
RViz frame rate or Nav2 latency.

PPT and firmware rollback remain unverified. The tested driver lacks a
separate Boost switch. Manual battery restore is verified; automatic boot
recovery of a changed battery threshold remains open. Other hardware is untested.

## 中文

这是基于 G-Helper Linux v1.0.101 的非官方 Ubuntu 22.04 amd64 兼容预览版。
感谢 utajum、seerge 及上游贡献者。

- **恢复风扇曲线。** 授权风扇控制且启用自动应用后，启动应用即可恢复当前档保存的曲线，保持当前性能档。
- **均衡档 CPU 限频。** 支持 `amd-pstate-epp` 的系统可单独授权，再从主窗口以 MHz 设置上限。开机处于均衡档时恢复保存值，离开均衡档后恢复原上限。点击 **使用系统上限** 可清除保存值。
- **默认设置。** 新安装使用系统频率上限，硬件写入须明确授权。发行包不含个人风扇曲线和其他个人调校。

实机为 ASUS TUF A16 FA607PV（Ryzen 9 7940HX / RTX 4060 Laptop GPU、Ubuntu
22.04.5 LTS amd64、Linux 6.8.0-149-generic、glibc 2.35）。正常开机已确认均衡档
恢复到 4000 MHz。ROS 2 Humble、TurtleBot3 Gazebo、Nav2 和 RViz 同一场景各采样
75 秒，限频后 **CPU 平均温度下降 10.2°C、封装功耗下降 43.8%、CPU 风扇转速下降
22.8%**，Gazebo 实时因子从 0.99969 到 0.99960，基本不变。两组使用相同的用户
风扇曲线，只覆盖一台机器和一个场景，未测量噪声、RViz 帧率或 Nav2 延迟。

PPT 和固件功耗回滚仍未验证。测试机的驱动未提供独立 Boost 开关。电池服务的手动
恢复已验证，正常开机主动恢复被改动的电池阈值仍待验证。其他硬件未实测。

[Install / 安装](https://github.com/lemonxiny55/g-helper-linux/tree/v1.0.101-jammy.1-rc.3/jammy) · [Validation / 验证](https://github.com/lemonxiny55/g-helper-linux/blob/v1.0.101-jammy.1-rc.3/jammy/docs/VALIDATION.md) · [Licenses and source / 许可证和源码](https://github.com/lemonxiny55/g-helper-linux/blob/v1.0.101-jammy.1-rc.3/jammy/docs/THIRD-PARTY.md)
