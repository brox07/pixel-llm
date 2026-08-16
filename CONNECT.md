# Connecting to this phone

sshd listens on **0.0.0.0:8022** (not 22 — Termux is unprivileged).
Because it binds 0.0.0.0, it is reachable on the Tailscale IP automatically 
once the Tailscale app is up - no sshd change needed. 

The Termux username is an Android per install UID (`u0_a<n>`); run `whoami`
in Termux to get it. Substitute it for `<termux-user>` below.

Binding 0.0.0.0 also means sshd is listening on any Wi-Fi the phone joins,
not just the tailnet. Access control is Tailscale plus key-only auth -
`PasswordAuthentication no` in `$PREFIX/etc/ssh/sshd_config` - not the 
non-standard port.

## SSH
    ssh -p 8022 <termux-user>@<tailscale-ip>

## Mosh (preferred — survives IP changes, sleep, and dead links)
Mosh needs its own UDP range in addition to the SSH port:
    mosh --ssh="ssh -p 8022" <termux-user>@<tailscale-ip>

UDP 60000-61000 only traverses carrier NAT via Tailscale. Over a plain
reverse TCP tunnel, mosh cannot work at all.

## Once in
    tmux new -As main

tmux runs in *Termux*, not inside the Debian proot. Attach first, then
`ai-box` (alias for `proot-distro login debian`) inside a pane. Running it
the other way round means the proot can't see the tmux socket — Termux's
tmux uses `tmux-<android-uid>` while the proot thinks it is uid 0.

## Keeping it alive
- `termux-wake-lock` must be held, or Doze freezes the whole thing.
  `scripts/boot/00-start-services.sh` takes it at boot; take it manually if
  you ever kill it.
- Termux:Boot app must be installed for `~/.termux/boot/` to run at all.
