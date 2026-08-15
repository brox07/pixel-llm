# pixel-llm

A retired Pixel 7a running a 4-bit Llama 3.2 1B locally under llama.cpp,
reachable from anywhere over Tailscale. Termux for the Android-native layer
(sshd, tmux, wake locks), a Debian proot on top of it for the toolchain.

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
the layering: which process namespace owns the tmux socket, why mosh's UDP
range needs Tailscale to survive carrier NAT, and keeping Doze from freezing
the whole thing.

## Layout

    CONNECT.md                    how to reach the device (ssh/mosh/tmux)
    scripts/run-llama3.2-1b.sh    launch an interactive session

## Requirements

**Android side (Termux, from F-Droid — the Play Store build is unmaintained):**

```sh
pkg install openssh mosh tmux proot-distro wget
```

Plus two apps: **Termux:Boot** (for `~/.termux/boot/` to run at all) and the
**Tailscale** app. `termux-wake-lock` ships with Termux itself.

**Inside the Debian proot** (`proot-distro install debian`, then `ai-box`):

```sh
apt install git cmake build-essential
```

**Disk:** ~0.8 GB for the model, plus the llama.cpp build tree.
**RAM:** the Q4_K_M 1B fits in well under 2 GB at `-c 2048`; an 8 GB phone has
plenty of headroom, and Android will not OOM-kill Termux while a wake lock is
held.

## Setup

Build llama.cpp inside the Debian proot:

```sh
git clone https://github.com/ggml-org/llama.cpp ~/llama.cpp
cmake -S ~/llama.cpp -B ~/llama.cpp/build -DCMAKE_BUILD_TYPE=Release
cmake --build ~/llama.cpp/build -j4
```

Known-good upstream commit: `6ea215d`. llama.cpp is not vendored here — it is
built on-device and gitignored.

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

`LLAMA_BIN`, `MODEL`, and `THREADS` are overridable by environment variable.

