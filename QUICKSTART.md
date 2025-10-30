# Quick Start Guide

## Prerequisites

- Docker installed and running
- Git with submodule support
- (Optional) GPG for repository signing

## Build Everything

```bash
# Clone with submodules
git clone --recurse-submodules <repo-url>
cd repository

# Build all packages and generate repository
make all
```

## Use the Repository Locally

```bash
# Add repository to APT sources
sudo cp repo/debonezian.list /etc/apt/sources.list.d/

# If signed, add the GPG key
sudo cp repo/public.key /etc/apt/trusted.gpg.d/debonezian.asc

# Update and install
sudo apt update
sudo apt install <package-name>
```

## Serve Over HTTP

```bash
cd repo
python3 -m http.server 8000
```

Then use:
```
deb [arch=amd64,arm64,riscv64] http://localhost:8000 debonezian main
```

## Available Commands

```bash
make build      # Build all packages
make repo       # Generate repository metadata
make sign       # Sign repository with GPG
make all        # Build everything (default)
make clean      # Clean build artifacts
make help       # Show all commands
```

## Package Status

| Package | Architectures | Status |
|---------|---------------|--------|
| linux-deepcomputing | riscv64 | ✓ Active |

## Next Steps

- See [README.md](README.md) for full documentation
- See individual package READMEs for package-specific details
- Edit [repo.conf](repo.conf) to customize repository settings
