#!/bin/bash
# Simple GPU and Memory Snapshot
# Usage: ./gpu-snapshot.sh

echo "==============================================="
echo "  TXT2KG System Snapshot - $(date)"
echo "==============================================="
echo ""

echo "📊 GPU Utilization & Temperature:"
nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,power.draw --format=csv,noheader | \
    awk -F', ' '{print "  GPU Usage: " $1 " | Temp: " $2 " | Power: " $3}'
echo ""

echo "💾 System Memory (Unified Architecture):"
free -h | grep "Mem:" | awk '{print "  Total: " $2 " | Used: " $3 " | Free: " $4 " | Available: " $7}'
echo ""

echo "🔥 Buffer Cache (can be flushed if needed):"
free -h | grep "Mem:" | awk '{print "  Buff/Cache: " $6}'
echo "  💡 To flush: sudo sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'"
echo ""

echo "🐳 Docker Containers:"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" | grep -E "NAME|compose-"
echo ""

echo "🤖 vLLM Status:"
if docker ps --filter "name=vllm-service" --format "{{.Status}}" | grep -q "Up"; then
    VLLM_MODEL=$(curl -s http://localhost:8001/v1/models 2>/dev/null | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
    if [ -n "$VLLM_MODEL" ]; then
        echo "  Status: ✓ Running"
        echo "  Model: $VLLM_MODEL"
        echo "  Endpoint: http://localhost:8001/v1"
    else
        echo "  Status: Starting (model loading...)"
    fi
else
    echo "  Status: ✗ Not running"
fi
echo ""

echo "📈 Top GPU Processes:"
nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader 2>/dev/null || \
    ps aux | grep -E "vllm|python" | grep -v grep | head -3 | awk '{print "  PID: " $2 " | CMD: " $11 " " $12}'
echo ""

echo "✅ Recent Processing Activity:"
LAST_MINUTE=$(docker logs compose-app-1 --since 60s 2>&1 | grep -c "Processing chunk")
echo "  Chunks processed in last 60s: $LAST_MINUTE"
echo ""
