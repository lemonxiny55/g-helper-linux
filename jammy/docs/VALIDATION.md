# Validation / 验收记录

## Candidate, 2026-11-29

- Built the locked Linux amd64 NativeAOT target with SDK 10.0.404 on Ubuntu
  22.04 with glibc 2.35. The executable and native helpers require at most
  GLIBC_2.34. The two embedded native libraries require GLIBC_2.27
  (SkiaSharp) and GLIBC_2.14 (HarfBuzzSharp). The host linker resolved all
  audited ELF and helper dependencies.
- Ran dpkg in a disposable Bubblewrap user namespace with synthetic sysfs and
  account databases. Checked fresh installation, a Jammy4 upgrade with its
  account identity replaced by a test account, package replacement with an
  opt-in retained, and purge with permission revocation. Group ownership and
  systemd commands were simulated. No host sysfs or host package database was
  used in these tests.
- Checked fan-only and battery-only permission grants, rejection of root and
  a shared primary group, preservation of a separate node, and no changes to
  the mock hardware values during package operations. On a separate mock
  threshold the unprivileged restore script verified a valid write and
  ignored an out-of-range saved value.
- Inspected package contents, source, and packaged binaries for machine
  identifiers and private paths. The package includes the upstream license
  and notice texts. NuGet restore and native resource checks exclude the
  removed components.

## Physical testing of the local predecessor

Only the ASUS TUF A16 FA607PV on Ubuntu 22.04.5, Linux 6.8 and glibc 2.35
was used. The local build verified application startup, fan-curve editing,
application and firmware rollback, a five-minute Gazebo run, and writes and
readback for battery thresholds. Review the candidate separately from those
physical results. The portable candidate has not been installed on that
machine. Cold-boot activation of the corrected battery restore service
remains unverified. PPT writes, firmware defaults and Boost control were
not validated for this deployment.
