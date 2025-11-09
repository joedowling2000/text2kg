# GPU & Resource Monitoring Guide for txt2kg

## Quick Reference Commands

### 1. Real-time GPU Monitoring
```bash
# Watch GPU status (updates every 2 seconds)
watch -n 2 nvidia-smi

# Continuous device monitoring
nvidia-smi dmon -s pucvmet

# Custom dashboard (use the helper script)
../scripts/helpers/monitor-gpu.sh [interval_seconds]
```

### 2. Snapshot Commands
```bash
# Quick system snapshot
../scripts/helpers/gpu-snapshot.sh

# GPU utilization only
nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader

# Memory usage
free -h
```

### 3. Docker Container Monitoring
```bash
# Container resource usage
docker stats

# Specific container logs
docker logs compose-app-1 --tail 100 -f

# vLLM model status
curl -s http://localhost:8001/v1/models | python3 -m json.tool

# vLLM server logs
docker logs vllm-service --tail 100 -f
```

### 4. Processing Activity Monitoring
```bash
# Watch file processing in real-time
docker logs compose-app-1 -f | grep "Processing chunk"

# Count recent activity
docker logs compose-app-1 --since 60s 2>&1 | grep -c "Processing chunk"

# Show extracted triples
docker logs compose-app-1 2>&1 | grep "Extracted.*triples"
```

## Understanding the Metrics

### GPU Metrics
- **Utilization**: Should be 90%+ during active processing
  - 0-10%: Idle
  - 50-80%: Moderate load
  - 90-100%: Heavy processing (optimal for LLM inference)

- **Temperature**: Normal range 70-85°C
  - <70°C: Light load
  - 70-85°C: Active processing (normal)
  - >85°C: Consider checking cooling

- **Memory**: GB10 uses unified memory architecture
  - Total: ~120 GB shared between CPU/GPU
  - vLLM with Qwen2.5-7B typically uses ~15 GB for model + 65 GB for KV cache
  - Larger models (70B) can use 40-60 GB + additional cache

### System Memory
- **Used**: Application memory
- **Buff/Cache**: Can be reclaimed by OS
- **Available**: Actually available for applications

### Performance Indicators
✅ **Healthy System:**
- GPU Utilization: 90-95% during processing
- vLLM responding to API requests
- Processing chunks visible in logs
- Temperature: 70-85°C

⚠️ **Potential Issues:**
- GPU Utilization: <50% during processing = not using GPU efficiently
- vLLM not responding: check container health status
- Temperature: >90°C = thermal throttling possible

## Memory Pressure on DGX Spark

The GB10 uses **Unified Memory Architecture (UMA)** where CPU and GPU share the same 128GB RAM.

### If you experience memory pressure:

1. **Flush buffer cache** (safe, recommended in official docs):
   ```bash
   sudo sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
   ```

2. **Check what's using memory**:
   ```bash
   # System processes
   ps aux --sort=-%mem | head -20
   
   # GPU processes
   nvidia-smi pmon -c 1
   ```

3. **Reduce vLLM memory if needed**:
   - Use smaller models (7B instead of 32B/70B)
   - Adjust `VLLM_GPU_MEMORY_UTILIZATION` (default: 0.9)
   - Reduce `VLLM_MAX_MODEL_LEN` (default: 8192 tokens)

## Monitoring Best Practices

### During File Processing
```bash
# Terminal 1: Watch GPU
watch -n 1 nvidia-smi

# Terminal 2: Watch processing logs
docker logs compose-app-1 -f | grep -E "Processing|Extracted|triples"

# Terminal 3: Resource snapshot every 5 seconds
watch -n 5 ./gpu-snapshot.sh
```

### Performance Benchmarking
```bash
# Before processing - capture baseline
./gpu-snapshot.sh > baseline.txt

# During processing - capture metrics
./gpu-snapshot.sh > processing.txt

# Compare
diff baseline.txt processing.txt
```

## Troubleshooting with Monitoring

### Problem: Slow Processing
**Check:**
```bash
# Monitor GPU utilization during inference
nvidia-smi dmon -s u -c 5

# Test vLLM directly
curl -X POST http://localhost:8001/v1/completions \
  -H "Content-Type: application/json" \
  -d '{"model": "Qwen/Qwen2.5-7B-Instruct", "prompt": "Test", "max_tokens": 10}'
```
- Should show 90-95% GPU utilization during inference
- If low: check vLLM container logs for issues

### Problem: Out of Memory
**Check:**
```bash
free -h
nvidia-smi
```
- If buff/cache is high: flush it
- If used memory >100GB: consider smaller model

### Problem: GPU Not Being Used
**Check:**
```bash
nvidia-smi
docker logs vllm-service 2>&1 | grep -E "GPU|CUDA|device"
```
- Should see: "NVIDIA GB10" detected with compute capability 12.1
- Should see: "Using Flash Attention backend"
- If not detected: vLLM has proper ARM64 UMA support (unlike Ollama)

## Web-Based Monitoring (Optional)

If you want graphical monitoring similar to DGX Workbench:

### Option 1: nvtop (Terminal UI)
```bash
sudo apt install nvtop
nvtop
```

### Option 2: Grafana + Prometheus (Advanced)
For production monitoring, you can set up:
- NVIDIA DCGM Exporter
- Prometheus
- Grafana dashboards

This gives you historical metrics, alerts, and graphs similar to Workbench.

## Quick Health Check Script
```bash
#!/bin/bash
echo "🔍 txt2kg Health Check"
echo ""
echo "GPU: $(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader)"
VLLM_MODEL=$(curl -s http://localhost:8001/v1/models 2>/dev/null | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
echo "vLLM: ${VLLM_MODEL:-Not responding}"
echo "Activity: $(docker logs compose-app-1 --since 60s 2>&1 | grep -c "Processing chunk") chunks/min"
echo "Memory: $(free -h | grep Mem: | awk '{print $7}') available"
```

Save this as `health-check.sh` and run it periodically!
