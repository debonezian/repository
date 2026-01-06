# Node.js LTS Package

Official Node.js LTS (Long Term Support) release packaged for Debonezian, built with glibc for Debian Trixie.

## Version

**Node.js v24.11.0** (LTS)

## Build Type

This package is built with **glibc** (version 2.41) for Debian Trixie, which means:
- Compatible with Debian Trixie and similar distributions
- Full support for all Node.js features
- Dynamically linked against system libraries

## Supported Architectures

- **amd64** (x86_64)
- **arm64** (aarch64)
- **riscv64**

## Building

```bash
./build.sh
```

This will:
1. Build a Docker container with all necessary build tools
2. Download Node.js v24.11.0 source code
3. Build Node.js for all three architectures
4. Create Debian packages in the `results/` directory

## Build Process

The build script:
- Downloads the official Node.js source from nodejs.org
- Compiles Node.js for each target architecture (native for x86_64, cross-compiled for aarch64 and riscv64)
- Creates properly structured Debian packages with:
  - Proper dependencies
  - Alternatives system integration
  - Post-install and pre-remove scripts

## Package Details

- **Package Name**: `nodejs`
- **Version**: `24.11.0-1`
- **Provides**: `nodejs-lts`
- **Conflicts/Replaces**: `nodejs-legacy`

## Installation

After building and adding to the repository:

```bash
sudo apt update
sudo apt install nodejs
```

This will install Node.js and make it available via the `node` command through the alternatives system.

## What's Included

- Node.js runtime (`/usr/bin/node`)
- npm package manager (`/usr/bin/npm`)
- npx package runner (`/usr/bin/npx`)
- Node.js headers and libraries

## Verifying the Installation

```bash
node --version
# Should output: v24.11.0

npm --version
# Should output the npm version bundled with Node.js
```

## Cross-Compilation Notes

- **x86_64**: Built natively using GCC
- **aarch64**: Cross-compiled using `aarch64-linux-gnu-gcc`
- **riscv64**: Cross-compiled using `riscv64-linux-gnu-gcc` (with OpenSSL assembly disabled)

All builds are performed in a clean Debian Trixie Docker environment using the system's GCC cross-compilers and glibc 2.41.
