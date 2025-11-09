# Helper Scripts

Utility scripts for monitoring and managing the txt2kg system.

## 🔍 Monitoring Scripts

### `gpu-snapshot.sh`

Quick snapshot of GPU status.

```bash
./gpu-snapshot.sh
```

**Shows:**
- GPU model and driver version
- Current GPU utilization
- Memory usage
- Running processes
- Temperature

**Use when:** You need a quick check of GPU health.

---

### `monitor-gpu.sh`

Continuous GPU monitoring with customizable refresh rate.

```bash
./monitor-gpu.sh [interval_seconds]

# Examples
./monitor-gpu.sh        # Default 2 seconds
./monitor-gpu.sh 5      # Update every 5 seconds
./monitor-gpu.sh 0.5    # Update twice per second
```

**Shows:**
- Real-time GPU utilization
- Memory usage over time
- Running processes
- Power consumption
- Temperature trends

**Use when:** You're processing documents and want to watch GPU activity in real-time.

---

### `monitor-vllm-loading.sh`

Monitor vLLM service startup and model loading progress.

```bash
./monitor-vllm-loading.sh
```

**Shows:**
- vLLM container status
- Model loading progress
- Initialization steps
- Ready status

**Use when:** 
- Starting vLLM for the first time
- After restarting vLLM service
- Troubleshooting vLLM issues

**Stops automatically when:** vLLM is ready and serving requests.

---

### `health-check.sh`

Comprehensive system health check for all services.

```bash
./health-check.sh
```

**Checks:**
- Docker containers (app, vLLM, ArangoDB, Qdrant)
- GPU availability and status
- Service endpoints
- Memory and disk space
- Network connectivity

**Use when:**
- Starting up the system
- Troubleshooting issues
- Before beginning large processing jobs

---

## 🔧 Management Scripts

### `restart-vllm-32b.sh`

Restart the vLLM service (useful if it becomes unresponsive).

```bash
./restart-vllm-32b.sh
```

**Actions:**
- Stops vLLM container
- Clears any cached state
- Restarts container
- Monitors startup progress

**Use when:**
- vLLM becomes unresponsive
- After changing vLLM configuration
- Model fails to load properly

---

### `show-aliases.sh`

Display all available shell aliases and shortcuts.

```bash
./show-aliases.sh
```

**Shows:**
- Defined aliases in shell
- Quick commands for common tasks
- Custom shortcuts

**Use when:** You want to see what shortcuts are available.

---

## 📊 Usage Examples

### Starting a Processing Job

```bash
# 1. Check system health
./health-check.sh

# 2. Start monitoring GPU
./monitor-gpu.sh 5 &

# 3. Process documents via UI (http://localhost:3001)

# 4. Watch real-time progress in another terminal
docker logs -f app
```

### Troubleshooting vLLM

```bash
# 1. Check current status
docker ps | grep vllm

# 2. View logs
docker logs vllm-service

# 3. If unresponsive, restart
./restart-vllm-32b.sh

# 4. Monitor startup
./monitor-vllm-loading.sh
```

### Performance Monitoring

```bash
# Terminal 1: GPU utilization
./monitor-gpu.sh 2

# Terminal 2: vLLM logs
docker logs -f vllm-service

# Terminal 3: Application logs
docker logs -f app

# Terminal 4: System resources
watch -n 2 'free -h && df -h'
```

## 🎯 Pro Tips

1. **Use `tmux` or `screen`** to run multiple monitors simultaneously
2. **Redirect output to files** for later analysis:
   ```bash
   ./monitor-gpu.sh 5 > gpu-log.txt &
   ```
3. **Combine with `grep`** to filter output:
   ```bash
   docker logs vllm-service | grep -i error
   ```
4. **Set up aliases** in your `.zshrc` for quick access:
   ```bash
   alias gpu='~/txt2kg/scripts/helpers/monitor-gpu.sh'
   alias health='~/txt2kg/scripts/helpers/health-check.sh'
   ```

## 🐛 Common Issues

### Script Not Executable

```bash
chmod +x *.sh
```

### Docker Commands Require Sudo

Add your user to docker group:
```bash
sudo usermod -aG docker $USER
newgrp docker
```

### Monitor Shows No GPU

Verify NVIDIA Container Toolkit:
```bash
docker run --rm --gpus all nvidia/cuda:12.0-base nvidia-smi
```

---

For more detailed monitoring information, see [../../docs/MONITORING.md](../../docs/MONITORING.md).
