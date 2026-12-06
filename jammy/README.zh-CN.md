# G-Helper Linux · Ubuntu 22.04 amd64 预览版

[English](README.md) · [下载 RC3](https://github.com/lemonxiny55/g-helper-linux/releases/tag/v1.0.101-jammy.1-rc.3) · [更新记录](docs/CHANGELOG.md) · [验证记录](docs/VALIDATION.md) · [许可证和源码](docs/THIRD-PARTY.md)

这是面向 Ubuntu 22.04 amd64 的非官方兼容发行版。它基于 utajum 及贡献者的
G-Helper Linux v1.0.101，保留 seerge 及原始
G-Helper 贡献者的署名。启动器使用 Bubblewrap。新安装默认关闭硬件写权限，CPU
使用系统上限。发行包不含个人曲线、功耗参数、充电目标或限频数值。

## 安装和按需授权

下载 DEB、对应源码归档和 `SHA256SUMS` 到同一目录，再校验和安装。

```sh
sha256sum -c SHA256SUMS
sudo apt install './ghelper-jammy_1.0.101-1+jammy5.rc3_amd64.deb'
```

从应用菜单打开 **G-Helper（Jammy）**。如需调整硬件设置，从目标桌面账户
运行以下一次性授权命令，然后重开应用：

```sh
sudo ghelper-jammy-access enable "$(id -un)" all
```

把 `all` 换成 `fans` 或 `battery` 可只开放一项。账户须有独用的主组。
电池授权还会启用一个以同一用户身份运行的开机服务，尝试恢复界面中明确保存的
充电上限。风扇写入仅限 ASUS 曲线设备，电池写入仅限合格的单个 ACPI 电池阈值。

有风扇权限且已为当前档开启自动应用时，G-Helper 启动会应用该档保存的曲线。
开启 **开机启动** 可在登录桌面时启动应用，并保持当前性能档。

均衡档 CPU 频率上限单独授权，适用于使用 `amd-pstate-epp` 且有均衡档的系统。
授权后仍使用系统上限。在主窗口的性能区输入 MHz 数值并点击 **应用** 才会限频。

```sh
sudo ghelper-jammy-access enable-cpu "$(id -un)"
```

开机服务在均衡档应用已保存的上限，离开均衡档时恢复原上限。点击 **使用系统上限**
也会清除保存值。图形界面通过仅授权账户可用的本地套接字连接服务，服务仅写入
`scaling_max_freq`。运行 `sudo ghelper-jammy-access disable-cpu` 可单独撤销该权限
并恢复原频率上限。

关闭旧版后，以同样方式安装新 DEB。通用版之间升级会保留授权。由绑定本地账户的
Jammy1–4 升级时，请重新选择授权。多个硬件控制程序同时管理同一节点可能冲突。

## 卸载和回滚

在界面恢复原厂风扇控制、选定所需充电阈值后执行：

```sh
sudo ghelper-jammy-access disable
sudo apt purge ghelper-jammy
```

卸载或降级到无 CPU 控制功能的版本时，会恢复服务管理的频率上限并撤销对应授权。
清除软件包也会撤销其余权限和移除规则及开机服务。个人数据保留在
`~/.local/state/ghelper-jammy`，可自行备份或删除。回滚可安装先前校验过的 DEB，
并按该版本说明核对权限。

## 已知限制

RC3 的对应本地版仅在 **ASUS TUF A16 FA607PV、Ubuntu 22.04.5 LTS、
Linux 6.8.0-149-generic、glibc 2.35（amd64）** 完成实机验证。正常开机后，
均衡档读回保存的 4000 MHz 上限。在一次 TurtleBot3 Gazebo、Nav2 和 RViz 的场景中，
4.0 GHz 让 CPU 平均温度降低 10.2°C、封装功耗下降 43.8%、CPU 风扇转速下降 22.8%，
Gazebo 实时因子接近 1。详见[验证记录](docs/VALIDATION.md)。

权限按电池、风扇和均衡档 CPU 频率分别授权。未验证 PPT 功耗限制和固件
回滚。测试机没有可用的 Boost 开关。包内不含 RyzenAdj。电池服务已通过
手动运行测试，新触发方式下的整机开机恢复仍待确认。预览版仅保留 Tabler 图标，降噪使用 RNNoise。GTCRN 模型来源尚待核实，未纳入此包。

[构建方法](build/README.md) · [许可证与源码来源](docs/THIRD-PARTY.md)
