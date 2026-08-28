# pixel-llm

A retired Pixel 7a running a 4-bit Llama 3.2 1B locally under llama.cpp,
reachable from anywhere over Tailscale. The serving stack lives in Termux —
sshd, tmux, wake locks, and llama.cpp itself, built on-device against bionic.
A Debian proot sits alongside it for development tooling that needs glibc.

Hardware: Pixel 7a, Tensor G2, 8 GB RAM, CPU inference only — no GPU or NPU
offload. Model is `Llama-3.2-1B-Instruct-Q4_K_M.gguf`, ~0.8 GB on disk.

Throughput: 13-16 tok/s generation, 40-50 tok/s prompt eval, 4 threads.

## Screenshots

<p align="center">
  <img src="img/session-start.png" alt="llama.cpp starting up in Termux over a Tailscale ssh session" width="45%">
  <img src="img/session-reply.png" alt="The model answering a follow-up question, with per-turn throughput" width="45%">
</p>

`./scripts/run-llama3.2-1b.sh` in a tmux session on the phone, reached over
Tailscale. Left: llama.cpp banner, model load, and the first reply to the
script's built-in system prompt. Right: a follow-up turn. The magenta line
after each response is llama.cpp's per-turn prompt/generation rate — that is
where the throughput numbers above come from.

## Why

Phones are decent ARM boxes that already solve their own power, cooling, and
network problems. The interesting parts of this were not the model — they were
the three places the stack forced a decision about which layer actually owns
something: a socket, a routable address, and the right to keep running.

Inference runs in Termux, which is an ordinary Android app holding an ordinary
app uid — no `CAP_NET_BIND_SERVICE`, hence sshd on 8022, and Doze and
`lowmemorykiller` act on it as a unit regardless of what it has forked. The
Debian proot layered on top is a build environment only, there for glibc and
the toolchain.

## Layout

    CONNECT.md                         how to reach the device (ssh/mosh/tmux)
    scripts/run-llama3.2-1b.sh         launch an interactive session
    scripts/boot/00-start-services.sh  wake lock, sshd, tmux — runs at boot

## Requirements

**Android side (Termux, from F-Droid — the Play Store build is unmaintained):**

```sh
pkg install openssh mosh tmux termux-services clang cmake git wget
```

`termux-services` provides the `service-daemon`/runit supervisor that the boot
script uses to bring up sshd. Plus two apps: **Termux:Boot** (for
`~/.termux/boot/` to run at all) and the **Tailscale** app.
`termux-wake-lock` ships with Termux itself.

**Debian proot — the tooling layer** (`pkg install proot-distro`, then
`proot-distro install debian`). These docs use `ai-box` for the login; define
it in Termux with `alias ai-box='proot-distro login debian'`, or spell the
command out.

Nothing in the inference path needs it: llama.cpp compiles in Termux against
bionic, and a glibc binary built in the guest would not run outside it. The
proot exists for development tooling that expects a normal glibc userland and
will not run under bionic — the Claude CLI above all, which is the reason it
was installed. The huggingface CLI is the same story (see the note under
Setup). Skip it if you only want the model serving.

**Disk:** ~0.8 GB for the model, plus the llama.cpp build tree.
**RAM:** the Q4_K_M 1B needs ~1 GB resident at `-c 2048` — 0.8 GB of weights
plus ~64 MB of KV cache (32 KB per token) and change. Android keeps ~3 GB for
itself, so treat 3-4 GB as the working ceiling. A held wake lock makes Termux
a foreground service, which puts it near the back of `lowmemorykiller`'s queue
— that is a strong preference, not immunity.

## Setup

Every command below runs **in Termux**, not in the proot — `~` therefore means
`/data/data/com.termux/files/home` throughout. Building in the guest instead
produces a glibc binary that the Termux-side run script cannot execute.

Build llama.cpp:

```sh
git clone https://github.com/ggml-org/llama.cpp ~/llama.cpp
cmake -S ~/llama.cpp -B ~/llama.cpp/build -DCMAKE_BUILD_TYPE=Release
cmake --build ~/llama.cpp/build -j4
```

Known-good upstream commit: `6ea215d`. llama.cpp is not vendored here — it is
built on-device and gitignored. Confirm you got a bionic binary:

```sh
readelf -l ~/llama.cpp/build/bin/llama-cli | grep -i interpreter
# [Requesting program interpreter: /system/bin/linker64]
```

Fetch the model:

```sh
mkdir -p ~/models
wget -O ~/models/Llama-3.2-1B-Instruct-Q4_K_M.gguf \
  'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf?download=true'
```

Quote the URL — an unquoted `?download=true` gets eaten by the shell, and
without a redirect-following fetch you save an HTML stub instead of the model.
Sanity-check what landed:

```sh
ls -lh ~/models/Llama-3.2-1B-Instruct-Q4_K_M.gguf   # ~0.8 GB
head -c 4 ~/models/Llama-3.2-1B-Instruct-Q4_K_M.gguf # GGUF
```

> **Don't `pip install huggingface_hub` under Termux.** It pulls in `hf-xet`,
> a Rust extension with no Android wheel, and rustup has no
> `aarch64-unknown-linux-android` target — so pip falls back to compiling it
> and fails at `maturin`. The `hf.co/cli/install.sh` script fails identically;
> it is pip in a venv. Use `wget` as above, or install the CLI inside the
> Debian proot, where the GNU triple has prebuilt wheels.

Then:

```sh
./scripts/run-llama3.2-1b.sh
```

## Surviving a reboot

`scripts/boot/00-start-services.sh` takes the wake lock, starts the runit
supervisor (and with it sshd), and recreates the `main` tmux session, so the
phone is reachable after a power cycle without anyone touching it:

```sh
mkdir -p ~/.termux/boot
cp scripts/boot/00-start-services.sh ~/.termux/boot/
chmod +x ~/.termux/boot/00-start-services.sh
```

The **Termux:Boot** app must be installed *and opened once by hand* — Android
will not deliver boot events to it until it has been launched at least once.
The script is safe to re-run: `tmux new-session -A` attaches to an existing
`main` rather than erroring.

`LLAMA_BIN`, `MODEL`, and `THREADS` are overridable by environment variable.

