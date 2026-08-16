#!/data/data/com.termux/files/usr/bin/sh
# Runs on device boot (requires the Termux:Boot app to be installed & opened once).

export PREFIX=/data/data/com.termux/files/usr
export PATH=$PREFIX/bin:$PATH
export LANG=C.UTF-8

# Keep the CPU and Wi-Fi radio awake so SSH survives screen-off / Doze.
termux-wake-lock

# Bring up the runit supervisor, which starts sshd and ssh-agent.
export SVDIR=$PREFIX/var/service
export LOGDIR=$PREFIX/var/log
service-daemon start

# Recreate the long-lived tmux session so there is something to attach to
# immediately after a reboot, rather than only after the first manual login.
# -d so it detaches; -A so a re-run of this script is harmless.
tmux new-session -d -A -s main 2>/dev/null
