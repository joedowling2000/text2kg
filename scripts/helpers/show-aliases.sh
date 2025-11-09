#!/bin/bash
# Show all custom txt2kg aliases

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║          TXT2KG Custom Aliases & Functions                    ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo ""

echo "📁 NAVIGATION:"
echo "  txt2kg              → cd to txt2kg project"
echo "  txt2kg-assets       → cd to assets directory"
echo ""

echo "�� GPU MONITORING:"
echo "  gpu                 → Launch nvtop"
echo "  gpu-watch           → Watch nvidia-smi (2s refresh)"
echo "  gpu-snap            → Quick GPU snapshot"
echo "  gpu-monitor         → Full monitoring dashboard"
echo ""

echo "🐳 DOCKER:"
echo "  dps                 → docker ps"
echo "  dlogs               → docker logs"
echo "  dstats              → docker stats snapshot"
echo ""

echo "🤖 TXT2KG MANAGEMENT:"
echo "  txt2kg-logs         → Follow app logs"
echo "  txt2kg-ollama       → Interactive Ollama CLI"
echo "  txt2kg-status       → Show loaded models"
echo "  txt2kg-up           → Start all services"
echo "  txt2kg-down         → Stop all services"
echo "  txt2kg-restart      → Restart all services"
echo "  txt2kg-health       → Quick health check"
echo "  txt2kg-activity     → Watch processing live"
echo ""

echo "💾 SYSTEM:"
echo "  flush-cache         → Flush buffer cache"
echo "  mem                 → Show memory usage"
echo ""

echo "───────────────────────────────────────────────────────────────"
echo "💡 To use these aliases, start zsh: zsh"
echo "   Or make it default: chsh -s \$(which zsh)"
