# Security Policy

This project involves root access, custom kernels, boot images, containers, and network routing. Treat it as privileged infrastructure, not a sandbox.

## Reporting a vulnerability

Please open a GitHub issue for non-sensitive problems. For reports that could expose users to harm, request a private contact channel through the repository owner's GitHub profile rather than publishing exploit details.

Include:

- Affected script/config/commit
- Device and firmware build
- Impact and reproduction steps
- A minimal, safe proof of concept if appropriate

Do not include real passwords, private keys, Tailscale auth URLs, device serials, IMEIs, or private network addresses.

## Security considerations

- The boot scripts run as root on every boot. Review them before installing.
- Anyone who can modify `/data/adb/service.d` or the Termux runtime scripts can execute commands as root.
- Docker socket access is equivalent to privileged control of the container runtime. Do not expose it over TCP or to untrusted apps.
- SSH inside a container should use key-based authentication and a private network or VPN where possible. Do not expose password-authenticated SSH directly to the internet.
- The optional Tailscale setup requires its own authentication. Never commit `tailscaled.state`, auth keys, or `/root/.ssh` private keys.
- Do not publish unredacted `getprop`, `ip addr`, `ip rule`, or logcat output without reviewing it for identifiers.

## Scope

This repository cannot guarantee the security of the upstream kernel, Realme vendor firmware, Docker, Termux, or third-party container images. Keep those components updated and verify downloads where possible.
