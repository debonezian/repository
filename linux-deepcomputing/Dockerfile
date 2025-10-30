FROM debian:trixie

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    ARCH=riscv \
    CROSS_COMPILE=riscv64-linux-gnu-

# Install build dependencies
RUN dpkg --add-architecture riscv64 && \
    apt-get update && apt-get install -y \
    # Core build tools
    build-essential \
    bc \
    bison \
    flex \
    libssl-dev \
    libssl-dev:riscv64 \
    libdw-dev \
    python3 \
    libelf-dev \
    libncurses-dev \
    kmod \
    cpio \
    rsync \
    \
    # Cross-compilation toolchain for riscv64
    crossbuild-essential-riscv64 \
    gcc-riscv64-linux-gnu \
    \
    # Debian packaging tools
    dpkg-dev \
    debhelper \
    fakeroot \
    kernel-wedge \
    \
    # Version control and utilities
    git \
    wget \
    curl \
    xz-utils \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /build

# Default command
CMD ["/bin/bash"]
