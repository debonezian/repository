# linux-deepcomputing

DeepComputing Linux Kernel for riscv64 architecture.

## Overview

This package builds the Linux kernel from DeepComputing's fork at [DC-DeepComputing/DC-linux](https://github.com/DC-DeepComputing/DC-linux) for riscv64 architecture and generates Debian packages.

## Structure

```
linux-deepcomputing/
├── source/          # Git submodule of DC-linux repository
├── results/         # Output directory for built .deb packages
├── Dockerfile       # Docker build environment
├── build.sh         # Build script
└── README.md        # This file
```

## Prerequisites

- Docker
- Git with submodule support

## Building

### 1. Initialize the submodule

If you haven't already, initialize and update the git submodule:

```bash
git submodule update --init --recursive
```

### 2. Run the build

Simply execute the build script:

```bash
./build.sh
```

This will:
1. Build a Docker image with the necessary cross-compilation toolchain
2. Configure the kernel for riscv64 using the default config
3. Build the kernel and generate Debian packages using `make bindeb-pkg`
4. Place the resulting `.deb` packages in the `results/` directory

### Build output

The following packages will be generated in the `results/` directory (example for kernel 6.12-rc3):

**Versioned packages:**
- `linux-image-6.12-rc3-deepcomputing_1.0_riscv64.deb` - Kernel image package
- `linux-headers-6.12-rc3-deepcomputing_1.0_riscv64.deb` - Kernel headers package
- `linux-libc-dev_1.0_riscv64.deb` - Linux support headers for userspace development

**Metapackages (version-agnostic):**
- `linux-image-deepcomputing_1.0_riscv64.deb` - Metapackage that depends on the latest kernel image
- `linux-headers-deepcomputing_1.0_riscv64.deb` - Metapackage that depends on the latest kernel headers

The `-deepcomputing` suffix is the kernel flavor, which distinguishes this build from standard kernels.

### Using metapackages

Install the metapackages to always track the latest DeepComputing kernel:

```bash
sudo apt install linux-image-deepcomputing linux-headers-deepcomputing
```

This way, when you upgrade the kernel package in the repository, users will automatically get the new version on `apt upgrade`.

## Customization

### Kernel configuration

To customize the kernel configuration, modify the build script to use a different config or run `make menuconfig` before the build step.

### Package version and flavor

The package version and flavor can be customized in [build.sh](build.sh):

```bash
LOCALVERSION="-deepcomputing"  # Kernel flavor (adds suffix to package name)
KDEB_PKGVERSION="1.0"         # Debian package version
```

The `LOCALVERSION` sets the kernel flavor which appears in the package name (e.g., `linux-image-6.12-rc3-deepcomputing`), while `KDEB_PKGVERSION` sets the Debian package revision.

## Notes

- The build runs entirely inside Docker for cross-platform compatibility
- Cross-compilation is used to build riscv64 binaries on x86_64 hosts
- The build uses the kernel's native `bindeb-pkg` target for proper Debian package generation
