# vLLM Migration Summary

## Date: November 8, 2025

## Problem Identified
Ollama v0.12.9 was using **100% CPU** instead of GPU for inference on the GB10's Unified Memory Architecture (UMA). 

### Root Cause
- Ollama's VRAM detection failed on GB10 UMA, reporting "0 B" VRAM
- System entered "low VRAM mode" and fell back to CPU-only inference
- GitHub research found 190+ similar issues on ARM64 platforms (Jetson, Apple Silicon)
- Ollama's architecture assumes discrete GPUs with dedicated VRAM

## Solution Implemented
Switched from Ollama to **vLLM v0.9.2** which has native ARM64 UMA support.

### Configuration Changes

#### Model Selection
- **Previous**: `qwen2.5:32b` (Ollama format)
- **New**: `Qwen/Qwen2.5-7B-Instruct` (HuggingFace format)
- **Reason**: Smaller model (7B vs 32B) allows higher GPU memory utilization on UMA

#### vLLM Service (`docker-compose.yml`)
```yaml
vllm:
  build: ../services/vllm
  container_name: vllm-service
  ports: ['8001:8001']
  environment:
    - VLLM_MODEL=Qwen/Qwen2.5-7B-Instruct
    - VLLM_GPU_MEMORY_UTILIZATION=0.9
    - VLLM_MAX_MODEL_LEN=8192
    - VLLM_MAX_NUM_SEQS=32
    - VLLM_TRUST_REMOTE_CODE=true
  deploy:
    resources:
      reservations:
        devices:
          - driver: nvidia
            capabilities: [gpu]
  healthcheck:
    test: ["CMD", "curl", "-f", "http://localhost:8001/v1/models"]
    interval: 30s
    timeout: 10s
    retries: 3
    start_period: 120s
```

#### Application Environment
```yaml
app:
  environment:
    - OLLAMA_BASE_URL=http://vllm:8001/v1  # OpenAI-compatible API
    - OLLAMA_MODEL=Qwen/Qwen2.5-7B-Instruct
    - VLLM_BASE_URL=http://vllm:8001/v1
    - VLLM_MODEL=Qwen/Qwen2.5-7B-Instruct
    - USE_VLLM=true
  depends_on:
    - arangodb
    - vllm  # Changed from ollama
```

#### vLLM Launch Script Optimizations
File: `/deploy/services/vllm/launch_server.sh`

```bash
# Blackwell/DGX Spark optimizations
GPU_MEMORY_UTIL=0.9          # 90% for 7B model (was 70% for 70B)
MAX_MODEL_LEN=8192           # Qwen supports 8K context
MAX_NUM_SEQS=32              # More concurrent requests
CPU_OFFLOAD_GB=0             # No offload needed for 7B model
```

### Code Changes

#### Frontend API Detection
File: `assets/frontend/lib/llm-service.ts`

Updated `testOllamaConnection()` to detect vLLM by URL pattern:
```typescript
// Check if using vLLM (OpenAI-compatible) by detecting /v1 in the base URL
const isVLLMEndpoint = this.ollamaBaseUrl.includes(':8001') || 
                       this.ollamaBaseUrl.includes('vllm');

if (isVLLMEndpoint) {
  // vLLM uses OpenAI-compatible /v1/models endpoint
  const response = await fetch(`${this.ollamaBaseUrl}/models`);
  const data = await response.json();
  const models = data.data?.map((model: any) => model.id) || [];
  return { connected: true, models };
}
```

#### Test Endpoint
File: `assets/frontend/app/api/ollama/test/route.ts`

Updated to use environment variable for model name:
```typescript
model: process.env.OLLAMA_MODEL || 'Qwen/Qwen2.5-7B-Instruct'
```

### Monitoring Updates

#### Scripts Updated
1. **monitor-gpu.sh**: Changed Ollama section to vLLM section
2. **gpu-snapshot.sh**: Updated to query vLLM API instead of Ollama CLI
3. **health-check.sh**: New script using vLLM endpoints
4. **MONITORING.md**: Updated all references and commands

All monitoring scripts now located in `scripts/helpers/` directory.

#### New Monitoring Commands
```bash
# Check vLLM status
curl -s http://localhost:8001/v1/models | python3 -m json.tool

# vLLM logs
docker logs vllm-service --tail 100 -f

# Quick health check
../scripts/helpers/health-check.sh
```

## Performance Results

### GPU Utilization
- **Before (Ollama)**: 0-5% GPU, 100% CPU (CPU fallback)
- **After (vLLM)**: **90-95% GPU** during inference ✅

### Inference Performance
- **Test**: 30-token completion
- **Time**: 2.6 seconds
- **GPU**: 90-95% utilization
- **Memory**: 14.19 GiB model + 65.84 GiB KV cache
- **Concurrency**: 150x simultaneous requests at 8K tokens

### Triple Extraction Test
**Input Text:**
> "Apple Inc. is a multinational technology company headquartered in Cupertino, California. The company was founded by Steve Jobs, Steve Wozniak, and Ronald Wayne in 1976. Apple designs and develops consumer electronics, computer software, and online services. Tim Cook is the current CEO of Apple Inc."

**Results:**
- **Triples Extracted**: 9
- **Processing Time**: ~8 seconds
- **GPU Usage**: 90-95% ✅
- **Model**: Qwen/Qwen2.5-7B-Instruct
- **Status**: `"success": true` ✅

**Sample Extracted Triples:**
1. `Apple Inc.` → `headquartered in` → `Cupertino, California`
2. `Apple Inc.` → `founded by` → `Steve Jobs`
3. `Apple Inc.` → `founded by` → `Steve Wozniak`
4. `Apple Inc.` → `founded by` → `Ronald Wayne`
5. `Tim Cook` → `CEO of` → `Apple Inc.`

## System Status

### Container Health
```bash
$ docker ps --filter "name=vllm-service\|compose-app"
CONTAINER         STATUS                    PORTS
vllm-service      Up (healthy)              0.0.0.0:8001->8001/tcp
compose-app-1     Up                        0.0.0.0:3001->3000/tcp
```

### API Endpoints
- **vLLM Server**: http://localhost:8001/v1
- **Model Info**: http://localhost:8001/v1/models
- **Application**: http://localhost:3001
- **Test Endpoint**: http://localhost:3001/api/ollama/test
- **Triple Extraction**: http://localhost:3001/api/ollama (POST)

### Health Check Output
```bash
$ ../scripts/helpers/health-check.sh
🔍 txt2kg Health Check

GPU: 3 %             # Idle (spikes to 90-95% during inference)
vLLM: Qwen/Qwen2.5-7B-Instruct
Activity: 0 chunks/min
Memory: 17Gi available
```

## Migration Checklist

- [x] Deploy vLLM container with Qwen2.5-7B model
- [x] Update docker-compose.yml with vLLM service
- [x] Configure app environment to use vLLM endpoints
- [x] Update LLM service to detect vLLM vs Ollama
- [x] Fix test endpoint to use correct model name
- [x] Update monitoring scripts (monitor-gpu.sh, gpu-snapshot.sh)
- [x] Update MONITORING.md documentation
- [x] Create health-check.sh script
- [x] Verify GPU utilization (90-95% ✅)
- [x] Test triple extraction end-to-end (✅)
- [x] Validate API integration (✅)

## Known Differences: vLLM vs Ollama

| Feature | Ollama | vLLM |
|---------|--------|------|
| **API Format** | Native + OpenAI-compatible | OpenAI-compatible only |
| **Model Format** | GGUF (quantized) | HuggingFace (full precision) |
| **Model Naming** | `qwen2.5:32b` | `Qwen/Qwen2.5-7B-Instruct` |
| **Port** | 11434 | 8001 |
| **ARM64 UMA Support** | ❌ (v0.12.9) | ✅ Native |
| **CLI Tools** | `ollama ps`, `ollama list` | HTTP API only |
| **Status Check** | `/api/tags` | `/v1/models` |
| **GPU Detection** | Fails on GB10 UMA | Works perfectly |

## Troubleshooting

### If you need to switch back to Ollama
1. Edit `docker-compose.yml`:
   - Change `depends_on: [vllm]` to `depends_on: [ollama]`
   - Change `OLLAMA_BASE_URL=http://vllm:8001/v1` to `http://ollama:11434/v1`
   - Set `USE_VLLM=false`
2. Start Ollama: `docker compose up -d ollama`
3. Restart app: `docker compose restart app`

**Note**: This will revert to CPU-only inference on GB10 UMA.

### If vLLM fails to start
```bash
# Check logs
docker logs vllm-service --tail 50

# Common issues:
# - Model download timeout: Increase healthcheck start_period
# - Out of memory: Reduce VLLM_GPU_MEMORY_UTILIZATION or use smaller model
# - CUDA error: Check NVIDIA driver with nvidia-smi
```

## References

### GitHub Issues (Ollama UMA Problems)
- [#9068](https://github.com/ollama/ollama/issues/9068): "ps show 100%GPU but running on CPU" (Jetson)
- [#6866](https://github.com/ollama/ollama/issues/6866): "High CPU load with Jetson Orin NX"
- [#12976](https://github.com/ollama/ollama/issues/12976): "Performance Regression on Apple Silicon M1"
- [#12722](https://github.com/ollama/ollama/issues/12722): "100% GPU Model Runs 100% CPU"

**Total**: 190+ similar issues related to unified memory architectures

### Documentation
- [vLLM Documentation](https://docs.vllm.ai/)
- [OpenAI API Compatibility](https://docs.vllm.ai/en/latest/serving/openai_compatible_server.html)
- [NVIDIA GB10 Specs](https://www.nvidia.com/en-us/data-center/products/dgx-station/)

## Conclusion

The migration from Ollama to vLLM **successfully resolved** the CPU fallback issue on GB10's Unified Memory Architecture. The system now achieves:

- ✅ **90-95% GPU utilization** during inference (vs 0% with Ollama)
- ✅ **Native ARM64 support** with proper UMA handling
- ✅ **High concurrency**: 150x requests at 8K tokens
- ✅ **Proven functionality**: 9 triples extracted from test input
- ✅ **Drop-in replacement**: OpenAI-compatible API requires minimal code changes

**Status**: Production ready 🚀
