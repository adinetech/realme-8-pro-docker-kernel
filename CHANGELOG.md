# Changelog

All notable changes to this project are documented here.

## Unreleased

### Added

- `scripts/dockerd-up`, a configurable cgroup-v1 Docker daemon launcher.
- `scripts/verify-config.sh` to validate required kernel options in CI and locally.
- `CREDITS.md`, `NOTICE`, and `patches/README.md` with explicit upstream attribution and licensing boundaries.
- Android-aware Docker bridge networking in `scripts/99-appliance.sh`:
  - NAT/MASQUERADE for Docker bridge subnets.
  - Forwarding rules for `docker0` and Docker-created `br-*` bridges.
  - Policy-routing rules for outbound and return traffic.
- Dedicated build, installation, networking, troubleshooting, and verification docs.
- Issue/PR templates and repository contribution/security guidance.
- CI lint workflow for shell syntax, ShellCheck, kernel-config validation, and whitespace.

### Changed

- Reworked the README around the verified Android 13/F.10 setup.
- Separated optional container auto-start and Tailscale startup from the core Docker setup.
- Documented the verified limits of CPU CFS quota/period and blkio throttling.
- Clarified that the mainline Linux project is separate from this Android kernel project.
- Credited `perilouspike/android_kernel_realme_nasha` as the kernel foundation, including the tested source baseline.
- Pinned the example kernel build to the tested Nasha source revision.

### Removed

- The README banner graphic.

### Fixed

- Docker bridge containers can resolve DNS and reach external TCP services on Wi-Fi.
- Custom Docker bridge networks in the `172.16.0.0/12` range receive the same NAT and forwarding treatment.
