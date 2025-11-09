#!/bin/bash
# GPU and System Resource Monitor for txt2kg
# Usage: ./monitor-gpu.sh [interval_seconds]

INTERVAL=${1:-20}  # Default 20 second refresh

echo "==================================================================="
echo "  TXT2KG GPU & Resource Monitor"
echo "  Press Ctrl+C to exit"
echo "==================================================================="
echo ""

while true; do
    clear
    
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║             GPU Status (NVIDIA GB10)                         ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,power.draw --format=csv,noheader,nounits | \
        awk -F', ' '{printf "  GPU: %s\n  Utilization: %s%%\n  Temperature: %s°C\n  Power: %sW\n", $1, $2, $3, $4}'
    echo ""
    
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║             GPU Memory (Unified Memory)                      ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    # For GB10 unified memory, check system memory and GPU processes
    free -h | grep "Mem:" | awk '{printf "  System RAM:  %s / %s (Available: %s)\n", $3, $2, $7}'
    nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader 2>/dev/null | \
        awk -F', ' '{printf "  GPU Process: %s - %s\n", $2, $3}' || echo "  GPU Processes: (querying...)"
    echo ""
    
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║             vLLM Status                                       ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    if docker ps --filter "name=vllm-service" --format "{{.Status}}" | grep -q "Up"; then
        echo "  Status: ✓ Running"
        VLLM_MODEL=$(curl -s http://localhost:8001/v1/models 2>/dev/null | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
        if [ -n "$VLLM_MODEL" ]; then
            echo "  Model: $VLLM_MODEL"
            echo "  Endpoint: http://localhost:8001/v1"
        else
            echo "  Model: Loading..."
        fi
    else
        echo "  Status: ✗ Not running"
    fi
    echo ""
    
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║             Docker Containers                                 ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    docker stats --no-stream --format "  {{.Name}}: CPU {{.CPUPerc}} | MEM {{.MemUsage}}" 2>/dev/null | grep "compose-"
    echo ""
    
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║             Processing Activity (last 5 seconds)              ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    RECENT_ACTIVITY=$(docker logs compose-app-1 --since 5s 2>&1 | grep -E "Processing chunk|Extracted.*triples|Request received" | wc -l)
    if [ "$RECENT_ACTIVITY" -gt 0 ]; then
        echo "  Active: ✓ $RECENT_ACTIVITY processing events detected"
    else
        echo "  Active: Idle (no recent processing)"
    fi
    echo ""
    
    echo "─────────────────────────────────────────────────────────────────"
    echo "  Refreshing every ${INTERVAL}s... | $(date '+%H:%M:%S')"
    echo "─────────────────────────────────────────────────────────────────"
    
    sleep $INTERVAL
done
