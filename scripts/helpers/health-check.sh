#!/bin/bash
echo "🔍 txt2kg Health Check"
echo ""
echo "GPU: $(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader)"
VLLM_MODEL=$(curl -s http://localhost:8001/v1/models 2>/dev/null | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
echo "vLLM: ${VLLM_MODEL:-Not responding}"
echo "Activity: $(docker logs compose-app-1 --since 60s 2>&1 | grep -c "Processing chunk") chunks/min"
echo "Memory: $(free -h | grep Mem: | awk '{print $7}') available"
