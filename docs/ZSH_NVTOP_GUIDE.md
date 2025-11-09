# Zsh & nvtop Quick Reference

## Switch to Zsh

To start using zsh right now (or add to your `.bashrc` to make it default):

```bash
zsh
```

To make zsh your default shell permanently:
```bash
chsh -s $(which zsh)
```

## nvtop - GPU Monitoring

### Basic Usage
```bash
# Launch nvtop
nvtop

# Or use the alias
gpu
```

### nvtop Keyboard Shortcuts
- `F2` or `1-4`: Switch between different views
- `F3`: Sort processes
- `F9`: Kill selected process
- `+/-`: Increase/decrease update rate
- `q`: Quit

### nvtop Views
1. **GPU View**: Overall GPU utilization and memory
2. **Process View**: Per-process GPU usage
3. **Graph View**: Historical utilization graphs

## Oh My Zsh Features

### Auto-completion
- Start typing and press `Tab` for completions
- Press `Tab` twice to see all options

### Auto-suggestions (as you type)
- Gray text appears as you type (from history)
- Press `→` (right arrow) to accept suggestion

### Syntax Highlighting
- Valid commands: green
- Invalid commands: red
- Strings: yellow

## Custom Aliases Created

### Navigation
```bash
txt2kg              # Go to txt2kg project directory
txt2kg-assets       # Go to assets directory
```

### GPU Monitoring
```bash
gpu                 # Launch nvtop
gpu-watch           # Watch nvidia-smi (updates every 2s)
gpu-snap            # Quick GPU snapshot
gpu-monitor         # Full monitoring dashboard
```

### Docker
```bash
dps                 # docker ps
dlogs               # docker logs
dstats              # docker stats snapshot
```

### TXT2KG Management
```bash
txt2kg-logs         # Follow app logs
txt2kg-ollama       # Interactive Ollama shell
txt2kg-status       # Check loaded models
txt2kg-up           # Start services
txt2kg-down         # Stop services
txt2kg-restart      # Restart all services
txt2kg-health       # Quick health check
txt2kg-activity     # Watch processing in real-time
```

### System
```bash
flush-cache         # Flush buffer cache (for memory pressure)
mem                 # Show memory usage
```

## Useful Oh My Zsh Commands

### History
```bash
history             # Show command history
!!                  # Repeat last command
!$                  # Last argument of previous command
Ctrl+R              # Search command history
```

### Directory Navigation
```bash
..                  # Go up one directory (builtin alias)
...                 # Go up two directories
....                # Go up three directories
d                   # Show directory stack
cd -                # Go to previous directory
```

### Git (if in a git repository)
```bash
gst                 # git status
gaa                 # git add --all
gcmsg "message"     # git commit -m "message"
gp                  # git push
gl                  # git pull
gco branch          # git checkout branch
```

### Docker (Oh My Zsh docker plugin)
```bash
dps                 # docker ps
dpa                 # docker ps -a
di                  # docker images
dex                 # docker exec -it
dlog                # docker logs
```

## Example Workflows

### Monitor GPU while processing files
```bash
# Terminal 1: Launch nvtop
gpu

# Terminal 2: Watch processing
txt2kg-activity

# Terminal 3: Quick checks
txt2kg-health
```

### Check system health
```bash
txt2kg-health
gpu-snap
mem
```

### Restart services after changes
```bash
txt2kg-restart
# Then check status
txt2kg-status
txt2kg-health
```

### Clear memory pressure
```bash
mem                 # Check current usage
flush-cache         # Flush if needed
mem                 # Verify it helped
```

## Oh My Zsh Theme

Current theme: **agnoster**
- Shows: username@hostname, current directory, git status
- Colorful and informative
- Works best with powerline fonts

To change theme:
```bash
# Edit ~/.zshrc and change ZSH_THEME="agnoster" to another theme
# Popular options: robbyrussell, agnoster, powerlevel10k, spaceship
nano ~/.zshrc
# Then reload
source ~/.zshrc
```

## Troubleshooting

### Theme looks broken (missing symbols)
Install powerline fonts:
```bash
sudo apt install fonts-powerline
```

### Want to go back to bash
```bash
chsh -s $(which bash)
# Then logout and login
```

### Reload zsh configuration
```bash
source ~/.zshrc
# Or the alias
omz reload
```

## Advanced: Install powerlevel10k (optional)

For even better prompt:
```bash
git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k

# Edit ~/.zshrc and set:
# ZSH_THEME="powerlevel10k/powerlevel10k"

source ~/.zshrc
# Then run configuration wizard
p10k configure
```

## Quick Commands Cheat Sheet

```bash
# Start everything
txt2kg-up && gpu

# Monitor everything
gpu-monitor          # In one terminal
txt2kg-activity      # In another terminal

# Quick status check
txt2kg-health

# Full snapshot
gpu-snap

# Interactive Ollama
txt2kg-ollama list
txt2kg-ollama run llama3.1:8b

# Memory management
mem && flush-cache && mem

# Restart after config changes
txt2kg-restart && sleep 5 && txt2kg-health
```

Enjoy your enhanced terminal experience! 🚀
