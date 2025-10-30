# Debonezian Debian Repository

A monorepo for building and maintaining custom Debian packages for the Debonezian repository.

## Structure

```
repository/
├── Makefile              # Main build orchestration
├── repo.conf             # Repository configuration
├── generate-repo.sh      # Generate repository metadata
├── sign-repo.sh          # Sign repository with GPG
├── repo/                 # Generated repository (gitignored)
│   ├── pool/            # Package pool
│   ├── dists/           # Distribution metadata
│   ├── debonezian.list  # APT sources list
│   └── public.key       # GPG public key (if signed)
└── <package-name>/      # Individual package directories
    ├── source/          # Git submodule of source code
    ├── results/         # Built .deb packages
    ├── Dockerfile       # Build environment
    ├── build.sh         # Package build script
    └── README.md        # Package documentation
```

## Supported Architectures

- **amd64** - x86_64 / AMD64
- **arm64** - AArch64 / ARM64
- **riscv64** - RISC-V 64-bit

Individual packages may support a subset of these architectures.

## Quick Start

### Build All Packages

```bash
make build
```

This will build all packages that have a `build.sh` script.

### Generate Repository

```bash
make repo
```

This generates the Debian repository metadata in the `repo/` directory.

### Sign Repository (Optional)

```bash
make sign
```

This will prompt you for a GPG key to sign the repository.

### All-in-One

```bash
make all
```

Builds all packages and generates the repository (equivalent to `make build repo`).

## Using the Repository

### Local Installation

After generating the repository, you can use it locally:

```bash
# Add the repository to your sources
sudo cp repo/debonezian.list /etc/apt/sources.list.d/

# If the repository is signed, add the public key
sudo cp repo/public.key /etc/apt/trusted.gpg.d/debonezian.asc

# Update package lists
sudo apt update

# Install packages
sudo apt install <package-name>
```

### Hosting the Repository

To serve the repository over HTTP/HTTPS, simply serve the `repo/` directory with any web server:

## Package Management

### Adding a New Package

1. Create a directory with the package name (should match the Debian source package name):

   ```bash
   mkdir my-package
   cd my-package
   ```

2. Add source code (either as a submodule or direct files):

   ```bash
   git submodule add https://github.com/user/repo.git source
   ```

3. Create a `build.sh` script that:

   - Builds the package for the target architecture(s)
   - Generates `.deb` files
   - Places them in a `results/` directory

4. Create a `Dockerfile` for the build environment (optional but recommended)

5. Make the build script executable:

   ```bash
   chmod +x build.sh
   ```

6. Test the build:

   ```bash
   ./build.sh
   ```

7. Update the repository:
   ```bash
   cd ..
   make repo
   ```

### Existing Packages

#### linux-deepcomputing

Custom Linux kernel from DeepComputing's fork for riscv64 architecture.

See [linux-deepcomputing/README.md](linux-deepcomputing/README.md) for details.

## Configuration

Edit [repo.conf](repo.conf) to customize repository metadata:

- `REPO_ORIGIN` - Repository origin
- `REPO_LABEL` - Repository label
- `REPO_CODENAME` - Repository codename (e.g., "debonezian")
- `REPO_SUITE` - Repository suite (e.g., "stable")
- `REPO_COMPONENTS` - Repository components (e.g., "main")
- `REPO_ARCHITECTURES` - Supported architectures
- `GPG_KEY` - GPG key ID for signing (optional)

After editing, source the configuration:

```bash
source repo.conf
make repo
```

## Makefile Targets

The Makefile uses proper dependency tracking and caching to avoid unnecessary rebuilds:

- `make all` - Build all packages and generate repository (default)
- `make build` - Build all packages (incremental - only rebuilds changed packages)
- `make repo` - Generate repository metadata
- `make sign` - Sign repository with GPG
- `make force` - Force rebuild of all packages
- `make clean` - Remove built .deb files and build stamps
- `make clean-repo` - Remove generated repository
- `make distclean` - Clean everything
- `make help` - Show help message
- `make <package-name>` - Build only a specific package

### Incremental Builds

The Makefile tracks build state using `.build-stamp` files. Packages are only rebuilt when:

- The package's `build.sh` script changes
- The package's `Dockerfile` changes
- Source files in the `source/` directory change
- The build stamp doesn't exist (first build or after `make clean`)

This makes subsequent builds much faster when only a few packages have changed.

## GPG Signing

Signing the repository ensures package authenticity and integrity.

### Generate a GPG Key (if needed)

```bash
gpg --full-generate-key
```

### Sign the Repository

```bash
# Interactively (will prompt for key)
make sign

# Or specify key directly
GPG_KEY=YOUR_KEY_ID make sign
```

### Distribute Public Key

After signing, the public key is exported to `repo/public.key`. Users can add it with:

```bash
# Modern method (apt >= 1.2)
sudo cp public.key /etc/apt/trusted.gpg.d/debonezian.asc

# Legacy method
sudo apt-key add public.key
```

## Docker Support

All package builds run in Docker containers by default for:

- Consistent build environments
- Cross-platform compatibility
- Isolated dependencies
- Reproducible builds

Ensure Docker is installed and running before building packages.

## Troubleshooting

### No packages found

Make sure packages have a `build.sh` script and have been built:

```bash
make build
```

### GPG signing fails

Check that you have GPG installed and have secret keys:

```bash
gpg --list-secret-keys
```

### Docker permission denied

Add your user to the docker group:

```bash
sudo usermod -aG docker $USER
newgrp docker
```

## Contributing

1. Fork the repository
2. Create a new package directory
3. Add build scripts and documentation
4. Test the build
5. Submit a pull request

## License

Individual packages may have their own licenses. Check each package's directory for details.
