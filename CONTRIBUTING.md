# Contributing

Thanks for helping improve this project. The best contributions are careful, reproducible, and explicit about the device and firmware they affect.

## Before opening an issue

- Confirm the device is a **Realme 8 Pro (`RMX3081`)**.
- Record the Android build (`ro.build.display.id`), kernel version (`uname -a`), and Docker version.
- Search existing issues and [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).
- Remove passwords, tokens, Tailscale auth URLs, device serials, IMEIs, and private IP addresses from logs.

For kernel or networking problems, include the relevant output from:

```bash
getprop ro.build.display.id
uname -a
docker info
ip rule show
ip route show table main
```

Review output carefully before posting; a routing dump can reveal local network details.

## Pull requests

- Keep changes scoped to one problem.
- Preserve the distinction between the Android kernel setup and the separate mainline project.
- Document any new kernel option, boot-script side effect, or device-specific assumption.
- Use POSIX/Android `sh` syntax for `scripts/99-appliance.sh` and `scripts/dockerd-up`; use Bash for `scripts/build.sh`.
- Avoid hardcoded personal paths, container names, credentials, and network addresses.
- Test shell scripts with `sh -n`/`bash -n` and, when available, `shellcheck`.
- Run `bash scripts/verify-config.sh configs/nasha_unrestricted.config` after config changes.
- Credit upstream kernel changes and link to the relevant Nasha commit/PR; do not present upstream work as original to this repository.

## Testing expectations

There is no automated hardware CI. If you change runtime behavior, report:

- Device and firmware build
- Kernel/config used
- Docker and containerd versions
- Exact commands run
- Results for default bridge, custom bridge, and host networking
- Any new `docker info` warnings

## Style

- Prefer clear, copy-pastable commands over clever one-liners.
- Use placeholders such as `<your-container>` rather than personal identifiers.
- Explain *why* an Android-specific workaround is needed, not only what it does.

By contributing, you agree that your contributions are licensed under the repository's MIT license. Kernel source patches remain GPL-2.0 as noted in [LICENSE](LICENSE).
