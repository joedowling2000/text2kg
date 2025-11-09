#!/bin/bash

# Launch vLLM with NVIDIA Triton Inference Server optimized build
# This should have proper support for compute capability 12.1 (DGX Spark)

# Enable unified memory usage for DGX Spark
export CUDA_MANAGED_FORCE_DEVICE_ALLOC=1
export PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True

# Enable CUDA unified memory and oversubscription
export CUDA_VISIBLE_DEVICES=0
export PYTORCH_NO_CUDA_MEMORY_CACHING=0

# Force vLLM to use CPU offloading for large models
export VLLM_CPU_OFFLOAD_GB=50
export VLLM_ALLOW_RUNTIME_LORA_UPDATES_WITH_SGD_LORA=1
export VLLM_SKIP_WARMUP=0

# Optimized environment for performance
export VLLM_LOGGING_LEVEL=INFO
export PYTHONUNBUFFERED=1

# Enable CUDA optimizations
export VLLM_USE_MODELSCOPE=false

# Enable unified memory in vLLM
export VLLM_USE_V1=0

# Improve Hugging Face download reliability
export HF_HUB_ENABLE_HF_TRANSFER=1
export HF_HUB_DISABLE_SYMLINKS_WARNING=1
export HF_DATASETS_OFFLINE=0
export HF_HOME="/root/.cache/huggingface"

# First, test basic CUDA functionality
echo "=== Testing CUDA functionality ==="
python3 -c "
import torch
print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'CUDA version: {torch.version.cuda}')
    print(f'GPU count: {torch.cuda.device_count()}')
    for i in range(torch.cuda.device_count()):
        props = torch.cuda.get_device_properties(i)
        print(f'GPU {i}: {props.name} (compute capability {props.major}.{props.minor})')
        # Try basic CUDA operation
        try:
            x = torch.randn(10, 10).cuda(i)
            y = torch.matmul(x, x.T)
            print(f'GPU {i}: Basic CUDA operations work')
        except Exception as e:
            print(f'GPU {i}: CUDA operation failed: {e}')
"

echo "=== Starting optimized vLLM server ==="
# Optimized configuration for DGX Spark performance with NVFP4 quantization
# Use Qwen model (no gating, better ARM64 support)
QWEN_MODEL="${VLLM_MODEL:-Qwen/Qwen2.5-14B-Instruct}"
NVFP4_MODEL="nvidia/Llama-3.3-70B-Instruct-FP4"
NVFP8_MODEL="nvidia/Llama-3.1-8B-Instruct-FP8"
STANDARD_MODEL="$QWEN_MODEL"

# Check GPU compute capability for optimal quantization
COMPUTE_CAPABILITY=$(nvidia-smi -i 0 --query-gpu=compute_cap --format=csv,noheader,nounits 2>/dev/null || echo "unknown")
echo "Detected GPU compute capability: $COMPUTE_CAPABILITY"

# Configure quantization based on GPU architecture
if [[ "$COMPUTE_CAPABILITY" == "12.1" ]] || [[ "$COMPUTE_CAPABILITY" == "10.0" ]]; then
    # Blackwell/DGX Spark architecture - use Qwen 14B model (unified memory optimized)
    echo "Using Qwen2.5-14B model for Blackwell/DGX Spark with GPU acceleration"
    QUANTIZATION_FLAG=""
    MODEL_TO_USE="$STANDARD_MODEL"  # Use Qwen 14B model (balanced quality/memory)
    GPU_MEMORY_UTIL="0.9"   # 90% GPU memory for 14B model + KV cache
    MAX_MODEL_LEN="8192"    # Qwen supports longer context
    MAX_NUM_SEQS="24"       # Good concurrency for 14B model
    MAX_BATCHED_TOKENS="8192"
    CPU_OFFLOAD_GB="0"      # No CPU offload needed with unified memory
elif [[ "$COMPUTE_CAPABILITY" == "9.0" ]]; then
    # Hopper architecture - use standard model
    echo "Using standard 70B model for Hopper architecture"
    QUANTIZATION_FLAG=""
    MODEL_TO_USE="$STANDARD_MODEL"
    GPU_MEMORY_UTIL="0.7"
    MAX_MODEL_LEN="4096"
    MAX_NUM_SEQS="16"
    MAX_BATCHED_TOKENS="4096"
    CPU_OFFLOAD_GB="40"
else
    # Other architectures - use standard precision
    echo "Using standard 70B model for GPU architecture: $COMPUTE_CAPABILITY"
    QUANTIZATION_FLAG=""
    MODEL_TO_USE="$STANDARD_MODEL"
    GPU_MEMORY_UTIL="0.7"
    MAX_MODEL_LEN="2048"
    MAX_NUM_SEQS="16"
    MAX_BATCHED_TOKENS="2048"
    CPU_OFFLOAD_GB="40"
fi

echo "Using model: $MODEL_TO_USE"
echo "Quantization: ${QUANTIZATION_FLAG:-'disabled'}"
echo "GPU memory utilization: $GPU_MEMORY_UTIL"

echo "CPU Offload: ${CPU_OFFLOAD_GB}GB"

# Determine local model cache directory (persisted via Docker volume)
MODEL_CACHE_BASE="/app/models"
MODEL_CACHE_DIR="${MODEL_CACHE_BASE}/${MODEL_TO_USE//\//__}"
export MODEL_TO_DOWNLOAD="$MODEL_TO_USE"
export MODEL_LOCAL_DIR="$MODEL_CACHE_DIR"

mkdir -p "$MODEL_CACHE_DIR"

if [ ! -f "$MODEL_CACHE_DIR/model.safetensors.index.json" ]; then
    echo "Downloading model weights to $MODEL_CACHE_DIR (resume enabled)"
    python3 - <<'PY'
import os
from huggingface_hub import snapshot_download

repo_id = os.environ["MODEL_TO_DOWNLOAD"]
local_dir = os.environ["MODEL_LOCAL_DIR"]
token = os.environ.get("HUGGINGFACE_TOKEN")

snapshot_download(
        repo_id=repo_id,
        local_dir=local_dir,
        local_dir_use_symlinks=False,
        resume_download=True,
        token=token,
        max_workers=8,
)
PY
else
    echo "Model weights already present in $MODEL_CACHE_DIR"
fi

vllm serve "$MODEL_TO_USE" \
  --host 0.0.0.0 \
  --port 8001 \
  --tensor-parallel-size 1 \
  --max-model-len "$MAX_MODEL_LEN" \
  --max-num-seqs "$MAX_NUM_SEQS" \
  --max-num-batched-tokens "$MAX_BATCHED_TOKENS" \
  --gpu-memory-utilization "$GPU_MEMORY_UTIL" \
  --cpu-offload-gb "$CPU_OFFLOAD_GB" \
  --kv-cache-dtype auto \
  --trust-remote-code \
  --served-model-name "$MODEL_TO_USE" \
    --download-dir "$MODEL_CACHE_DIR" \
  --enforce-eager \
  $QUANTIZATION_FLAG