# Termux-LLM-Forge: Quantize LLMs on Android (No PC Required)

## What is this?
This repository documents the exact pipeline to convert a 4B parameter LLM from Safetensors to a quantized `Q4_K_M` GGUF file directly on an Android device using **Termux** (Kali NetHunter Rootless). No PC, no GPU, no cloud.

* **Tested Hardware:** Nothing Phone (2) | Snapdragon 8+ Gen 1 | 12 GB RAM
* **Result:** 8.42 GB (Safetensors) ➔ 2.6 GB (`Q4_K_M` GGUF)
* **Performance:** ~7–9 tokens/sec

---

## The Problem (Why this repo exists)
If you try to install `cmake`, `pip`, or `llama.cpp` inside Termux/NetHunter, you hit a wall of dependency hell (specifically `postgresql` and `python3-venv` breaking). Most tutorials assume you have a desktop PC. This pipeline bypasses those bottlenecks.

---

## The Pipeline (Step-by-Step)

### 1. Download the Model
Install `huggingface_hub` using `--break-system-packages` to bypass the Debian/Kali externally-managed environment block:
```bash
python3 -m pip install --break-system-packages huggingface_hub
hf download <repo_id> --local-dir ~/model-dir
```

### 2. Convert Safetensors to GGUF (F16)
Clone `llama.cpp` and run the conversion script **from inside the cloned directory**:
```bash
git clone --depth 1 https://github.com
cd llama.cpp
python3 convert_hf_to_gguf.py ~/model-dir --outfile ~/model-dir/model-f16.gguf --outtype f16
```

### 3. Compile `llama-quantize` (Bypassing Broken `apt` Dependencies)
Running `apt install cmake` often fails due to broken `postgresql` dependencies in rootless environments. Download the precompiled ARM64 CMake binary instead:
```bash
wget https://github.com/Kitware/CMake/releases/download/v3.27.7/cmake-3.27.7-linux-aarch64.tar.gz
tar -xzvf cmake-3.27.7-linux-aarch64.tar.gz
mv cmake-3.27.7-linux-aarch64 cmake-bin

./cmake-bin/bin/cmake -B build
./cmake-bin/bin/cmake --build build --target llama-quantize -j4
```

### 4. Quantize to `Q4_K_M`
Shrink the F16 model down to ~2.6 GB while preserving inference speed:
```bash
./build/bin/llama-quantize ~/model-dir/model-f16.gguf ~/model-dir/model-q4.gguf Q4_K_M
```
*(Optional: Once verified, you can delete `model-f16.gguf` to free up ~8.4 GB of storage).*

### 5. Run with Ollama
Create a `Modelfile` pointing to your quantized GGUF:
```bash
cat <<EOF > Modelfile
FROM ./model-q4.gguf
PARAMETER temperature 0.7
EOF

ollama create my-model -f Modelfile
ollama run my-model
```

---

## Troubleshooting (Errors Solved)
* **`error: externally-managed-environment`:** Add `--break-system-packages` to your `pip install` command.
* **`ModuleNotFoundError: No module named 'conversion'`:** Make sure you `cd llama.cpp` before executing `convert_hf_to_gguf.py`.
* **`CMake Error` / `postgresql` dependency loop:** Do not use `apt`; use the precompiled `aarch64` binary in Step 3.
* **Out of Memory (OOM) Crash:** Converting to F16 peaks around ~8 GB of RAM. Close background apps on Android before running Step 2 (12 GB RAM device recommended).

---

## Why use this?
Because you want an offline, uncensored AI assistant in your pocket for CTFs, red teaming, or local study. No data leaves your device.

## License
MIT
# Termux-LLM-Forge
Convert and quantize LLMs to GGUF on Android using Termux. No PC required.
