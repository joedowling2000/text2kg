# NVIDIA txt2kg

## Overview

This playbook serves as a reference solution for knowledge graph extraction and querying with Retrieval Augmented Generation (RAG). This txt2kg playbook extracts knowledge triples from text and constructs a knowledge graph for visualization and querying, creating a more structured form of information retrieval compared to traditional RAG approaches. By leveraging graph databases and entity relationships, this playbook delivers more contextually rich answers that better represent complex relationships in your data.

<details>
<summary>📋 Table of Contents</summary>


- [Overview](#overview)
- [Key Features](#key-features)
- [Software Components](#software-components)
- [Technical Diagram](#technical-diagram)
- [Minimum System Requirements](#minimum-system-requirements)
- [Deployment Guide](#deployment-guide)
- [Available Customizations](#available-customizations)
- [License](#license)

</details>

By default, this playbook leverages **vLLM** for high-performance local LLM inference with Qwen2.5-14B-Instruct, providing a fully self-contained solution that runs entirely on your own hardware. **Qdrant** provides native vector search for semantic retrieval. You can optionally use NVIDIA-hosted models available in the [NVIDIA API Catalog](https://build.nvidia.com) for advanced capabilities.

## Key Features

![Screenshot](./frontend/public/txt2kg.png)

- Knowledge triple extraction from text documents using Qwen2.5-14B-Instruct
- Knowledge graph construction and visualization
- **Local-first architecture** with vLLM for high-performance inference
- Graph database integration with ArangoDB
- Vector search with Qdrant (ARM64 native)
- Interactive knowledge graph visualization with Three.js WebGPU
- GPU-accelerated LLM inference with vLLM (OpenAI-compatible API)
- Fully containerized deployment with Docker Compose
- Graph-based RAG for contextual answers
- Semantic search and entity embeddings
- Optional NVIDIA API integration for cloud-based models

## Software Components

### Core Components (Default)

* **LLM Inference**
  * **vLLM**: High-performance LLM inference server with GPU acceleration
    * Default model: `Qwen/Qwen2.5-14B-Instruct`
    * OpenAI-compatible API on port 8001
    * Optimized for NVIDIA GPUs with tensor parallelism support
  * **Ollama**: Alternative local LLM inference (legacy support)
    * Default model: `llama3.1:8b`
    * API on port 11434
* **Knowledge Graph Database**
  * **ArangoDB**: Graph database for storing knowledge triples (entities and relationships)
    * Web interface on port 8529
    * No authentication required (configurable)
* **Vector Database**
  * **Qdrant**: Native ARM64-compatible vector database for embeddings
    * Collection: `entity-embeddings` (384 dimensions, Cosine similarity)
    * API on ports 6333-6334
    * Persistent storage with volume mounting
* **Graph Visualization**
  * **Three.js WebGPU**: Client-side GPU-accelerated graph rendering
* **Frontend & API**
  * **Next.js**: Modern React framework with API routes

### Optional Components

* **Embedding Generation** (with `--complete` flag)
  * **SentenceTransformer**: Local embedding generation (model: `all-MiniLM-L6-v2`)
* **Cloud Models** (configure separately)
  * **NVIDIA API**: Cloud-based models via NVIDIA API Catalog

## Technical Diagram

### Default Architecture (Minimal Setup)

The core workflow for knowledge graph building and visualization:
1. User uploads documents through the txt2kg web UI
2. Documents are processed and chunked for analysis
3. **vLLM** extracts knowledge triples (subject-predicate-object) from the text using Qwen2.5-14B-Instruct
4. Triples are stored in **ArangoDB** graph database
5. Entity embeddings are generated and stored in **Qdrant** vector database
6. Knowledge graph is visualized with **Three.js WebGPU** rendering in the browser
7. Users can query the graph with semantic search (RAG) powered by Qdrant and vLLM

### Current Architecture Benefits

✅ **Full local deployment**: All inference and storage happens on-premises
✅ **GPU-accelerated**: vLLM optimized for NVIDIA GPUs with unified memory support
✅ **Vector search**: Qdrant provides fast semantic similarity search (ARM64 native)
✅ **Scalable**: Handle large documents with chunking and batched processing
✅ **Multi-model**: Switch between Qwen, Llama, or other models via vLLM

### Future Enhancements

Additional capabilities can be added:
- **S3 storage**: MinIO for scalable document storage
- **GNN-based GraphRAG**: Graph Neural Networks for enhanced retrieval
- **Multi-GPU**: Tensor parallelism for larger models

## GPU-Accelerated LLM Inference

This playbook includes **GPU-accelerated LLM inference** with vLLM:

### vLLM Features
- **High-performance inference**: Optimized for NVIDIA GPUs with PagedAttention
- **Fully local inference**: No cloud dependencies or API keys required
- **OpenAI-compatible API**: Drop-in replacement for OpenAI endpoints
- **Multiple model support**: Qwen, Llama, Mistral, and more
- **Advanced optimization**: Flash Attention, KV cache optimization, tensor parallelism
- **Blackwell GPU support**: Optimized for NVIDIA GB10 and latest architectures
- **Privacy-first**: All data processing happens on your hardware

### Default Configuration
- Model: `Qwen/Qwen2.5-14B-Instruct` (14B parameters)
- GPU memory utilization: 0.9 (90% of available VRAM)
- Max sequence length: 8192 tokens
- Eager mode execution for compatibility
- Automatic model download with caching

### Alternative: Ollama
Ollama is also available as a fallback option:
- Model: `llama3.1:8b`
- GPU memory fraction: 0.9
- Flash attention and Q8_0 KV cache

## System Requirements

### Hardware Requirements
- **GPU**: NVIDIA GPU with 24GB+ VRAM recommended for Qwen2.5-14B
  - Tested on NVIDIA GB10 (Blackwell) with 128GB UMA
  - Works on Hopper (H100), Ada (RTX 4090), Ampere (A100)
- **RAM**: 32GB+ system memory
- **Storage**: 50GB+ free disk space for models and data

### Software Requirements
- **OS**: Linux (Ubuntu 20.04+), ARM64 or x86_64
- **CUDA**: 12.0+ (included in NVIDIA Container Toolkit)
- **Docker**: Docker Engine 20.10+ with Compose V2
- **NVIDIA Container Toolkit**: For GPU access in containers

### Installation
```bash
# Install NVIDIA Container Toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | \
  sudo tee /etc/apt/sources.list.d/nvidia-docker.list
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo systemctl restart docker
```

## Deployment Guide

### Environment Variables

**No API keys required for default deployment!** All services run locally.

The default configuration uses:
- Local vLLM (no API key needed)
- Local ArangoDB (no authentication by default)
- Local Qdrant (no authentication by default)

Optional environment variables for customization:
```bash
# vLLM configuration (optional - defaults are set)
VLLM_BASE_URL=http://vllm:8001/v1
VLLM_MODEL=Qwen/Qwen2.5-14B-Instruct
VLLM_GPU_MEMORY_UTILIZATION=0.9
VLLM_MAX_MODEL_LEN=8192

# Ollama configuration (optional - fallback inference)
OLLAMA_BASE_URL=http://ollama:11434/v1
OLLAMA_MODEL=llama3.1:8b

# Qdrant configuration (optional - defaults are set)
QDRANT_HOST=qdrant
QDRANT_PORT=6333

# NVIDIA API (optional - for cloud models)
NVIDIA_API_KEY=your-nvidia-api-key
```

### Quick Start

1. **Clone the repository:**
```bash
git clone <repository-url>
cd txt2kg
```

2. **Start the application:**
```bash
./start.sh
```

That's it! No configuration needed. The script will:
- Start all required services with Docker Compose
- Set up ArangoDB database
- Launch vLLM with GPU acceleration and automatic model download
- Launch Ollama (optional fallback)
- Start Qdrant vector database
- Start the Next.js frontend

3. **Wait for model download (first time only):**

vLLM will automatically download Qwen2.5-14B-Instruct (~27GB) on first startup. Monitor progress:
```bash
docker logs vllm-service -f
```

The model is cached in a Docker volume, so subsequent starts are fast.

4. **Access the application:**
- **Web UI**: http://localhost:3001
- **ArangoDB**: http://localhost:8529 (no authentication required)
- **vLLM API**: http://localhost:8001 (OpenAI-compatible)
- **Qdrant API**: http://localhost:6333
- **Ollama API**: http://localhost:11434 (optional fallback)

## Available Customizations

- **Switch vLLM models**: Configure `VLLM_MODEL` environment variable to use any supported model (Llama, Mistral, Qwen, Yi, etc.)
- **Adjust inference parameters**: Modify GPU memory utilization, sequence length, quantization settings
- **Use Ollama as fallback**: Configure `USE_VLLM=false` to switch to Ollama-based inference
- **Modify extraction prompts**: Customize how triples are extracted from text
- **Add domain-specific knowledge sources**: Integrate external ontologies or taxonomies
- **Use NVIDIA API**: Connect to cloud models for specific use cases
- **Scale with tensor parallelism**: Multi-GPU support for larger models

## Troubleshooting

### vLLM Model Loading
If model download appears stuck:
```bash
# Check logs
docker logs vllm-service --tail 100

# Verify model files
docker exec vllm-service ls -lh /app/models/Qwen__Qwen2.5-14B-Instruct/

# Restart if needed
docker compose restart vllm
```

### Qdrant Vector Database
Start Qdrant if not running:
```bash
docker run -d --name qdrant -p 6333:6333 -p 6334:6334 \
  --network compose_default \
  -v $(pwd)/qdrant_storage:/qdrant/storage \
  qdrant/qdrant:latest
```

Check Qdrant health:
```bash
curl http://localhost:6333/collections
curl http://localhost:3001/api/pinecone-diag/stats
```

## License

[MIT](LICENSE)

This project will download and install additional third-party open source software projects and containers.