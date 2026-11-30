cat << 'EOF' > forge.sh
#!/usr/bin/env bash
set -e

REPO_ID=$1
MODEL_NAME=${2:-"custom-llm"}
WORK_DIR="$HOME/llm-forge-work"
MODEL_DIR="$WORK_DIR/$MODEL_NAME"

if [ -z "$REPO_ID" ]; then
    echo "Usage: ./forge.sh <huggingface_repo_id> [model_name]"
    echo "Example: ./forge.sh uwe311/Nemotron-Mini-4B-Instruct-Heretic nemotron-heretic"
    exit 1
fi

echo " [1/6] Installing dependencies..."
python3 -m pip install --break-system-packages -q huggingface_hub

echo " [2/6] Downloading $REPO_ID..."
mkdir -p "$MODEL_DIR"
hf download "$REPO_ID" --local-dir "$MODEL_DIR"

echo " [3/6] Cloning llama.cpp & converting to F16 GGUF..."
cd "$WORK_DIR"
if [ ! -d "llama.cpp" ]; then
    git clone --depth 1 https://github.com
fi
cd llama.cpp
python3 convert_hf_to_gguf.py "$MODEL_DIR" --outfile "$MODEL_DIR/${MODEL_NAME}-f16.gguf" --outtype f16

echo " [4/6] Fetching ARM64 CMake binary & compiling llama-quantize..."
if [ ! -d "cmake-bin" ]; then
    wget -q https://github.com
    tar -xzf cmake-3.27.7-linux-aarch64.tar.gz
    mv cmake-3.27.7-linux-aarch64 cmake-bin
    rm cmake-3.27.7-linux-aarch64.tar.gz
fi

./cmake-bin/bin/cmake -B build -DGGML_NATIVE=OFF
./cmake-bin/bin/cmake --build build --target llama-quantize -j$(nproc)

echo " [5/6] Quantizing to Q4_K_M..."
./build/bin/llama-quantize "$MODEL_DIR/${MODEL_NAME}-f16.gguf" "$MODEL_DIR/${MODEL_NAME}-q4.gguf" Q4_K_M

echo " [6/6] Cleaning up large F16 intermediate file..."
rm -f "$MODEL_DIR/${MODEL_NAME}-f16.gguf"

echo " Done! Your quantized model is ready at: $MODEL_DIR/${MODEL_NAME}-q4.gguf"
EOF
chmod +x forge.sh
