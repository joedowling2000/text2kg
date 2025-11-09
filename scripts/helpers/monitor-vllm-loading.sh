#!/bin/bash
# Monitor vLLM loading progress

echo "📊 vLLM 32B Loading Monitor"
echo "==========================="
echo ""

while true; do
    clear
    echo "📊 vLLM 32B Loading Monitor - $(date '+%H:%M:%S')"
    echo "==========================="
    echo ""
    
    echo "🐳 Container Status:"
    docker ps --filter "name=vllm-service" --format "  {{.Status}}"
    echo ""
    
    echo "💾 GPU Memory Usage:"
    GPU_MEM=$(nvidia-smi --query-compute-apps=used_memory --format=csv,noheader 2>/dev/null)
    if [ -n "$GPU_MEM" ]; then
        echo "  Model: $GPU_MEM"
    else
        echo "  No GPU processes"
    fi
    echo ""
    
    echo "🔍 Latest Log Entry:"
    docker logs vllm-service 2>&1 | tail -1 | sed 's/^/  /'
    echo ""
    
    echo "✅ API Status:"
    if curl -s -m 2 http://localhost:8001/v1/models > /dev/null 2>&1; then
        echo "  🟢 vLLM is READY!"
        echo ""
        curl -s http://localhost:8001/v1/models | grep -o '"id":"[^"]*"' | head -1
        echo ""
        echo "🎉 Loading complete! Press Ctrl+C to exit."
        break
    else
        echo "  🟡 Still loading..."
    fi
    echo ""
    echo "Press Ctrl+C to stop monitoring"
    echo ""
    
    sleep 5
done
