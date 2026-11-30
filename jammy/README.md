# G-Helper Linux for Ubuntu 22.04 · amd64 preview

[简体中文](README.zh-CN.md) · [Upstream](https://github.com/utajum/g-helper-linux) · [Changelog](docs/CHANGELOG.md) · [Licenses and corresponding source](docs/THIRD-PARTY.md)

Unofficial Ubuntu 22.04 amd64 compatibility release of G-Helper Linux v1.0.101. Credits go to **utajum and G-Helper
Linux contributors** and **seerge and the original G-Helper contributors**.
The desktop launcher starts in a Bubblewrap sandbox. A new account starts
without auto-apply or imported tuning. Installation gives no user hardware
write access.

## Install and grant optional access

From the folder containing the two release assets:

```sh
sha256sum -c 'ghelper-jammy_1.0.101-1+jammy5~rc1_amd64.deb.sha256'
sudo apt install './ghelper-jammy_1.0.101-1+jammy5~rc1_amd64.deb'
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

The Balanced CPU ceiling is a separate opt-in for `amd-pstate-epp` systems
with a Balanced platform profile. Enable it for your account, then enter a
value in MHz in the performance panel and choose **Apply**.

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

The package removes its permission records, udev rules and boot services.
The personal data directory `~/.local/state/ghelper-jammy` can be backed up
and removed separately if you choose. To roll back the package, install a
previous verified DEB and read its permission instructions.

## Verification boundary

Only the local build preceding this preview was tested on real hardware:
**ASUS TUF A16 FA607PV, Ubuntu 22.04.5 LTS amd64, Linux 6.8 and glibc 2.35**.
The portable preview uses an isolated package test. Other platform drivers,
fan and battery topologies, distributions and architectures are not validated.

The launcher does not offer PPT writes, writable profile/Boost controls,
GPU changes, undervolting or direct EC access. PPT and firmware rollback were
not verified. The tested amd-pstate-epp exposes no `boost` toggle. RyzenAdj
is not bundled. The corrected battery service was verified by running it
manually, and automatic restoration across a real boot remains unverified.
The preview uses a single Tabler icon set and RNNoise for noise reduction. GTCRN is omitted pending model provenance verification.

For building and license information, see [build instructions](build/README.md)
and [third-party notices](docs/THIRD-PARTY.md).
