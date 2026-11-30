# G-Helper Linux · Ubuntu 22.04 amd64 预览版

[English](README.md) · [更新记录](docs/CHANGELOG.md) · [许可证和对应源码](docs/THIRD-PARTY.md)

这是面向 Ubuntu 22.04 amd64 的非官方兼容发行版。它基于 utajum 及贡献者的
G-Helper Linux v1.0.101，保留 seerge 及原始
G-Helper 贡献者的署名。本地启动器使用 Bubblewrap。新安装默认只读，
不导入个人曲线、功耗参数或充电目标。

## 安装和按需授权

在下载的文件目录中执行：

```sh
sha256sum -c 'ghelper-jammy_1.0.101-1+jammy5~rc1_amd64.deb.sha256'
sudo apt install './ghelper-jammy_1.0.101-1+jammy5~rc1_amd64.deb'
```

从应用菜单打开 **G-Helper（Jammy）**。如需调整硬件设置，从目标桌面账户
运行以下一次性授权命令，然后重开应用：

```sh
sudo ghelper-jammy-access enable "$(id -un)" all
```

把 `all` 换成 `fans` 或 `battery` 可只开放一项。账户须有独用的主组。
电池授权还会启用一个以同一用户身份运行的开机服务，尝试恢复界面中明确保存的
充电上限。风扇写入仅限 ASUS 曲线设备，电池写入仅限合格的单个 ACPI 电池阈值。

均衡档 CPU 频率上限单独授权，适用于使用 `amd-pstate-epp` 且有均衡档的系统。
授权后可在主窗口的性能区输入 MHz 数值，点击 **应用**。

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

包会撤销它管理的权限，移除规则和开机服务。个人数据保留在
`~/.local/state/ghelper-jammy`，可自行备份或删除。回滚可安装先前校验过的 DEB，
并按该版本说明核对权限。

## 已知限制

本地前代版本的实机验证只覆盖 **ASUS TUF A16 FA607PV、Ubuntu 22.04.5、
Linux 6.8、glibc 2.35（amd64）**。此次通用包另做隔离验收，其他机型和硬件布局
尚未验证。权限按电池、风扇和均衡档 CPU 频率分别授权。未验证 PPT 功耗限制和固件
回滚。测试机没有可用的 Boost 开关。包内不含 RyzenAdj。电池服务已通过
手动运行测试，新触发方式下的整机开机恢复仍待确认。预览版仅保留 Tabler 图标，降噪使用 RNNoise。GTCRN 模型来源尚待核实，未纳入此包。

[构建方法](build/README.md) · [许可证与源码来源](docs/THIRD-PARTY.md)
