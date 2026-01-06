FROM debian:trixie

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive

# Add architectures for cross-compilation
RUN dpkg --add-architecture arm64 && \
    dpkg --add-architecture riscv64

# Install build dependencies
RUN apt-get update && apt-get install -y \
    # Core build tools
    build-essential \
    python3 \
    python3-pip \
    git \
    curl \
    wget \
    \
    # Cross-compilation toolchains
    crossbuild-essential-arm64 \
    crossbuild-essential-riscv64 \
    gcc-aarch64-linux-gnu \
    g++-aarch64-linux-gnu \
    gcc-riscv64-linux-gnu \
    g++-riscv64-linux-gnu \
    \
    # Development libraries for native arch
    libssl-dev \
    \
    # Development libraries for cross-compilation
    libssl-dev:arm64 \
    libssl-dev:riscv64 \
    \
    # Linux kernel headers
    linux-libc-dev \
    linux-libc-dev:arm64 \
    linux-libc-dev:riscv64 \
    \
    # Debian packaging tools
    dpkg-dev \
    debhelper \
    fakeroot \
    dh-make \
    devscripts \
    \
    # Additional dependencies for Node.js build
    pkg-config \
    ninja-build \
    ccache \
    \
    # Utilities
    xz-utils \
    tar \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /build

# Default command
CMD ["/bin/bash"]
