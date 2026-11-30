# Termux-LLM-Forge

Download 4B-parameter Hugging Face models in Safetensors, convert them to GGUF (F16), and quantize them to `Q4_K_M` directly on an Android phone inside Termux (Kali NetHunter Rootless) using Ollama—no PC, no GPU, and no cloud required.

## Tested Hardware and Benchmarks

* **Device:** Nothing Phone (2)
* **SoC:** Snapdragon 8+ Gen 1
* **RAM:** 12 GB
* **Example Model:** `uwe311/Nemotron-Mini-4B-Instruct-Heretic`
* **Size Reduction:** ~8.42 GB (Safetensors) -> ~2.6 GB (`Q4_K_M` GGUF)
* **Generation Speed:** ~7–9 tokens/s

Converting to F16 peaks around ~8 GB of RAM, so close heavy background apps before running it on a 12 GB device.

## Repository Contents

* `README.md` — Pipeline guide, usage examples, and troubleshooting notes
* `forge.sh` — Automated download, conversion, and quantization script
* `Modelfile` — Ollama template pointing to the quantized GGUF model
* `LICENSE` — MIT License

## Quick Start

Clone the repository and run `forge.sh` with a Hugging Face repository ID and an optional output model name:

```bash
git clone [https://github.com/atlantis-core-Sky/Termux-LLM-Forge.git](https://github.com/atlantis-core-Sky/Termux-LLM-Forge.git)
cd Termux-LLM-Forge
chmod +x forge.sh
./forge.sh uwe311/Nemotron-Mini-4B-Instruct-Heretic nemotron-4b-q4km

If you omit the second argument, forge.sh derives a default name from the model repository ID.
Manual Pipeline (Step-by-Step)
If you want to run each stage manually or debug a specific step inside your Kali NetHunter Rootless shell in Termux, follow the commands below.
1. Install huggingface_hub and Download the Model
Install huggingface_hub with --break-system-packages to bypass the externally managed Python environment, then download the model files:
pip install --break-system-packages huggingface_hub
hf download uwe311/Nemotron-Mini-4B-Instruct-Heretic --local-dir ~/model-dir

2. Clone llama.cpp and Convert to GGUF (F16)
Clone llama.cpp and run convert_hf_to_gguf.py from inside the llama.cpp directory so local Python modules resolve properly:
git clone --depth 1 [https://github.com/ggml-org/llama.cpp.git](https://github.com/ggml-org/llama.cpp.git)
cd llama.cpp
python3 convert_hf_to_gguf.py ~/model-dir --outfile ~/model-dir/model-f16.gguf --outtype f16
cd ..

3. Download CMake (v3.27.7-linux-aarch64) and Compile llama-quantize
Avoid broken postgresql dependency loops from apt install cmake by downloading the precompiled aarch64 release tarball, extracting it, and building llama-quantize:
wget [https://github.com/Kitware/CMake/releases/download/v3.27.7/cmake-3.27.7-linux-aarch64.tar.gz](https://github.com/Kitware/CMake/releases/download/v3.27.7/cmake-3.27.7-linux-aarch64.tar.gz)
tar -xzf cmake-3.27.7-linux-aarch64.tar.gz
mv cmake-3.27.7-linux-aarch64 cmake-bin

./cmake-bin/bin/cmake -S llama.cpp -B llama.cpp/build -DLLAMA_CURL=OFF
./cmake-bin/bin/cmake --build llama.cpp/build --target llama-quantize -j$(nproc)

4. Quantize to Q4_K_M
Quantize the F16 GGUF model down to Q4_K_M:
./llama.cpp/build/bin/llama-quantize ~/model-dir/model-f16.gguf ~/model-dir/model-q4.gguf Q4_K_M

Once verified, you can remove ~/model-dir/model-f16.gguf if you need to reclaim storage space.
5. Create the Modelfile and Run with Ollama
Create a Modelfile referencing the quantized .gguf file and register it with Ollama:
cat << 'EOF' > Modelfile
FROM ~/model-dir/model-q4.gguf
PARAMETER temperature 0.7
EOF

ollama create nemotron-4b -f Modelfile
ollama run nemotron-4b

Troubleshooting
 * error: externally-managed-environment on pip install: Pass --break-system-packages when installing Python packages in Kali/Termux environments.
 * ModuleNotFoundError: No module named 'conversion': Run convert_hf_to_gguf.py from inside the llama.cpp directory and pass paths such as ~/model-dir and ~/model-dir/model-f16.gguf.
 * Broken postgresql dependencies during apt install cmake: Do not rely on apt for CMake here; use cmake-3.27.7-linux-aarch64.tar.gz and call ./cmake-bin/bin/cmake directly.
 * Out-of-memory (OOM) kills or slowdowns during F16 conversion: F16 conversion peaks around ~8 GB of RAM. Close background apps on Android and ensure enough free storage for both the source weights and intermediate GGUF files.
Why Use This?
Running a local 4B model on your phone keeps your workflow offline and private—useful for CTFs, red teaming, security study, and note drafting without sending data to external servers or carrying a laptop.
License
This project is licensed under the MIT License. See the LICENSE file for details.
