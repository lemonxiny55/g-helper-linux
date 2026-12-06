# Validation / 验证记录

## RC3 physical verification

One ASUS TUF A16 FA607PV with an AMD Ryzen 9 7940HX and NVIDIA RTX 4060
Laptop GPU, running Ubuntu 22.04.5 LTS amd64, Linux 6.8.0-149-generic and
glibc 2.35. The equivalent local builds restored the two saved fan curves on
app startup. Both `pwm_enable` values and all 32 curve attributes were read
back. The local RC3 retained the existing app settings and 80% battery
threshold. The owner reported normal use over several days and confirmed that
a normal boot restored `4000000` kHz in Balanced. A subsequent readback found
all 32 CPU policies at that ceiling.

### TurtleBot3 comparison

On 2026-11-30, the existing ROS 2 Humble, TurtleBot3 Gazebo Classic, Nav2 and
RViz processes ran continuously while the CPU ceiling was changed. The system
used AC power, Balanced and the same user-supplied CPU and GPU fan curves in
both 75-second windows. The limited run had 40 seconds to settle first. CPU
package power was derived from the package RAPL energy counter. Fan speed was
read from the ASUS hwmon inputs. Gazebo real-time factor (RTF) uses the changes
in simulation and real time from `gz stats` over each window.

| Metric | 5.313 GHz baseline | 4.0 GHz cap | Change |
| --- | ---: | ---: | ---: |
| Mean CPU temperature | 79.58 °C | 69.42 °C | −10.2 °C |
| Peak CPU temperature | 82.63 °C | 70.50 °C | −12.13 °C |
| Mean CPU package power | 45.03 W | 25.29 W | −43.8% |
| Mean CPU fan speed | 4,500 RPM | 3,472 RPM | −22.8% |
| Mean GPU fan speed | 2,700 RPM | 2,685 RPM | −15 RPM |
| Gazebo real-time factor | 0.99969 | 0.99960 | −0.00009 |

Percentages use unrounded sample means. This was a single sequential A/B
comparison on one laptop and one scene, with no repeat trials or acoustic
measurements. RTF measures simulation clock progress. RViz frame rate, Nav2
latency and general workload throughput were outside the measurements. The
personal fan curves and 4.0 GHz selection are absent from release defaults.

## RC3 artifact checks

- Built with the existing Jammy toolchain and .NET SDK 10.0.404 using locked
  NuGet dependencies. The amd64 executable, embedded native libraries and
  helpers resolve their shared libraries on Jammy. Their highest glibc
  requirement is GLIBC_2.34, below Jammy's glibc 2.35.
- Exercised CPU grant opt-in, default system ceiling, unsupported requests,
  Balanced-only behavior, saving and reload, delayed kernel readback, partial
  write rollback, and restoration of the original per-policy ceilings in fixtures.
  Confirmed that a lower ceiling imposed by another tool is preserved.
- Used an isolated dpkg and synthetic sysfs to verify fresh defaults, upgrade
  preservation and CPU rollback on purge. Hardware-facing writes during these
  checks were confined to test files. The live service mount made ASUS and
  battery sysfs read-only and let the helper open CPU ceiling nodes for writing.
- Reviewed the matching source archive, package content, pinned license notices
  and dependency source references. Personal tuning and configuration were excluded.

PPT and firmware power-limit rollback remain unverified and PPT writes are
unavailable in this packaged launcher. The tested driver exposes no separate
Boost switch. Manual activation of the corrected battery restore service was
verified earlier. A boot that actively restores a changed battery threshold
with the corrected service remains unverified. Other hardware is untested.

## 中文验证记录

实机为一台 ASUS TUF A16 FA607PV，搭载 Ryzen 9 7940HX 和 RTX 4060 Laptop GPU，
运行 Ubuntu 22.04.5 LTS amd64、Linux 6.8.0-149-generic 和 glibc 2.35。本地对应版本
验证了应用启动时恢复两路保存的曲线，并读回两个 `pwm_enable` 和全部 32 个曲线属性。
本地 RC3 保留了现有配置和 80% 电池阈值。用户正常使用多日后确认，正常开机时均衡档
恢复到 `4000000` kHz。后续只读检查确认 32 项 CPU 策略均为该值。

2026-11-30 在同一次 ROS 2 Humble、TurtleBot3 Gazebo Classic、Nav2 和 RViz 会话中
对照 5.313 GHz 和 4.0 GHz。两组均为交流供电、均衡档，沿用相同的用户风扇曲线，
各采样 75 秒，限频后先等待 40 秒。CPU 封装功耗来自 RAPL 能量计数，风扇转速来自
ASUS hwmon，Gazebo 实时因子按 `gz stats` 的模拟时间与真实时间增量计算。平均温度
从 79.58°C 降至 69.42°C，下降 10.2°C。平均封装功耗从 45.03 W 降至 25.29 W，
下降 43.8%。CPU 风扇从 4500 RPM 降至 3472 RPM，下降 22.8%。Gazebo 实时因子从
0.99969 到 0.99960，基本不变。

这是单台机器、同一场景的一次前后对照。结果以未四舍五入的均值计算。采样未覆盖噪声、
RViz 帧率、Nav2 延迟或其他工作负载。发行包默认使用系统频率上限，个人曲线和限频值
只用于本地测试。

发行包另行完成了 Jammy 原生依赖、许可证、源码、隐私与隔离安装检查。隔离检查涵盖
默认不授权、可选授权、限频读回延迟、失败回滚、升级保留设置与卸载恢复上限。PPT 和
固件功耗回滚仍未验证，测试机的驱动未暴露独立 Boost 开关。电池服务已通过手动启动
验证，正常开机主动恢复被改动的电池阈值仍待验证。其他硬件未做实测。
