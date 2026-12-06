# G-Helper Linux for Ubuntu 22.04 · amd64 preview

[简体中文](README.zh-CN.md) · [RC3 downloads](https://github.com/lemonxiny55/g-helper-linux/releases/tag/v1.0.101-jammy.1-rc.3) · [Changelog](docs/CHANGELOG.md) · [Validation](docs/VALIDATION.md) · [Licenses and source](docs/THIRD-PARTY.md)

Unofficial Ubuntu 22.04 amd64 compatibility release of G-Helper Linux v1.0.101. Credits go to **utajum and G-Helper
Linux contributors** and **seerge and the original G-Helper contributors**.
The desktop launcher starts in a Bubblewrap sandbox. A new account starts
with hardware writes disabled and the system CPU frequency ceiling. The
package contains no personal fan curves, charge targets, or CPU frequency setting.

## Install and grant optional access

From the download folder, verify the asset hashes and install the DEB. Download
the corresponding source archive as well for `sha256sum` to check both files.

```sh
sha256sum -c SHA256SUMS
sudo apt install './ghelper-jammy_1.0.101-1+jammy5.rc3_amd64.deb'
```

Open **G-Helper (Jammy)** from the application menu. To grant access, run the
following once from the intended desktop account and then relaunch the app:

```sh
sudo ghelper-jammy-access enable "$(id -un)" all
```

Use `fans` or `battery` instead of `all` for a narrower grant. The account
must have a private primary group. Granting battery access also enables a
one-shot systemd service running as that account; after a threshold has been
saved in the app, the service attempts to restore it at boot. The service
waits for the driver to expose a single supported internal ACPI battery.
The launcher mounts only the authorized attributes writable. Fan curve
writes target the ASUS `asus_custom_fan_curve` device and battery writes
target only `charge_control_end_threshold`.

With fan access and the applicable mode's fan auto-apply setting enabled,
G-Helper applies its saved curve when the app starts. Enable **Run on startup**
to start the app on desktop login. Opening the app keeps the current performance mode.

The Balanced CPU ceiling is a separate opt-in for `amd-pstate-epp` systems
with a Balanced platform profile. Enable it for your account, then enter a
value in MHz in the performance panel and choose **Apply**. Granting access
alone leaves the existing system ceiling in effect.

```sh
sudo ghelper-jammy-access enable-cpu "$(id -un)"
```

The system service applies the saved ceiling at boot and whenever Balanced
becomes active. Leaving Balanced restores the previous ceilings. **Use system
limit** also clears the saved setting. The app uses a local socket restricted
to the authorized account, and the service writes only `scaling_max_freq`.
To remove only this permission and restore the previous CPU ceilings, run
`sudo ghelper-jammy-access disable-cpu`.

Install a newer local DEB with the same command. New-format grants survive an
upgrade. An upgrade from a personalized Jammy1–4 package requires selecting
access again. Exit the old app before installing. Avoid running a second
hardware controller against the same attributes.

## Uninstall or roll back

Restore firmware fan control in the app before removing fan permission.
Choose the desired battery threshold before removing the boot service:

```sh
sudo ghelper-jammy-access disable
sudo apt purge ghelper-jammy
```

Removal and downgrade to an older package without CPU control restore the
ceilings managed by the CPU service and revoke its grant. Purge also removes
the other package-managed permissions, rules, and boot services.
The personal data directory `~/.local/state/ghelper-jammy` can be backed up
and removed separately if you choose. To roll back the package, install a
previous verified DEB and read its permission instructions.

## Verification boundary

The equivalent local RC3 features were physically validated on one **ASUS
TUF A16 FA607PV** with Ubuntu 22.04.5 LTS amd64, Linux 6.8.0-149-generic and
glibc 2.35. A normal boot restored the saved 4000 MHz ceiling in Balanced.
In one TurtleBot3 Gazebo run with Nav2 and RViz, the 4.0 GHz setting lowered
mean CPU temperature by 10.2 °C, CPU package power by 43.8%, and CPU fan speed
by 22.8%. The Gazebo real-time factor stayed near 1.0. These measurements
describe that scene and laptop. See the [validation record](docs/VALIDATION.md).

The launcher does not offer PPT writes, writable profile/Boost controls,
GPU changes, undervolting or direct EC access. PPT and firmware rollback were
not verified. The tested amd-pstate-epp exposes no `boost` toggle. RyzenAdj
is not bundled. The corrected battery service was verified by running it
manually, and automatic restoration across a real boot remains unverified.
The preview uses a single Tabler icon set and RNNoise for noise reduction. GTCRN is omitted pending model provenance verification.

For building and license information, see [build instructions](build/README.md)
and [third-party notices](docs/THIRD-PARTY.md).
