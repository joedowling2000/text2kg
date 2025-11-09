#!/bin/bash
# Restart script for vLLM with Qwen2.5-32B after system reboot

echo "🔄 Starting vLLM with Qwen2.5-32B-Instruct"
echo "============================================"
echo ""

cd /home/joedowling/dgx-spark-playbooks/nvidia/txt2kg/assets/deploy/compose

echo "📊 System status before start:"
free -h | grep Mem:
nvidia-smi --query-gpu=utilization.gpu,memory.used --format=csv,noheader
echo ""

echo "🚀 Starting vLLM container..."
docker compose up -d vllm

echo ""
echo "⏳ Waiting for container to start..."
sleep 10

echo ""
echo "📋 Container status:"
docker ps --filter "name=vllm-service" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "📝 Monitoring logs (Ctrl+C to exit):"
echo "    To follow logs: docker logs vllm-service -f"
echo "    To check status: docker ps --filter name=vllm-service"
echo "    To test API: curl http://localhost:8001/v1/models"
echo ""
echo "⏱️  Expected loading time: 5-10 minutes for 32B model"
echo ""

# Show first batch of logs
docker logs vllm-service --tail 30

echo ""
echo "✅ vLLM startup initiated. Monitor with: docker logs vllm-service -f"
