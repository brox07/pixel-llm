# pixel-7a

  A retired Pixel 7a running a 4-bit Llama 3.2 1B locally under llama.cpp,
  reachable from anywhere over Tailscale. Termux for the Android-native layer
  (sshd, tmux, wake locks), a Debian proot on top of it for the toolchain.

  Hardware: Pixel 7a, Tensor G2, 8 GB RAM, CPU inference only — no GPU or NPU
  offload. Model is `Llama-3.2-1B-Instruct-Q4_K_M.gguf`, ~0.8 GB on disk.

  Throughput: TODO tok/s generation, TODO tok/s prompt eval, 4 threads.

  ## Why

  Phones are decent ARM boxes that already solve their own power, cooling, and
  network problems. The interesting parts of this were not the model — they were
  the layering: which process namespace owns the tmux socket, why mosh's UDP
  range needs Tailscale to survive carrier NAT, and keeping Doze from freezing
  the whole thing.

  ## Layout

      CONNECT.md                    how to reach the device (ssh/mosh/tmux)
      scripts/run-llama3.2-1b.sh    launch an interactive session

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
  huggingface-cli download bartowski/Llama-3.2-1B-Instruct-GGUF \
    Llama-3.2-1B-Instruct-Q4_K_M.gguf \
    --local-dir ~/models --local-dir-use-symlinks False
  ```

  Then:

  ```sh
  ./scripts/run-llama3.2-1b.sh
  ```

  `LLAMA_BIN`, `MODEL`, and `THREADS` are overridable by environment variable.
