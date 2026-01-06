#!/bin/bash

set -e  # Exit on error
set -u  # Exit on undefined variable

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="${SCRIPT_DIR}/source"
RESULTS_DIR="${SCRIPT_DIR}/results"
BUILD_DIR="/build"
DOCKER_IMAGE="nodejs-builder"
NODE_VERSION="24.11.0"
NODE_MAJOR="24"

# Detect if running in a TTY
if [ -t 0 ]; then
    USE_TTY="-it"
else
    USE_TTY=""
fi

# Target architectures
ARCHITECTURES=("x86_64" "aarch64" "riscv64")

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" >&2
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Check if running inside Docker
is_docker() {
    [ -f /.dockerenv ]
}

# Build Docker image
build_docker_image() {
    log_info "Building Docker image..."
    docker build -t "${DOCKER_IMAGE}" "${SCRIPT_DIR}"
}

# Run build inside Docker
run_in_docker() {
    log_info "Running build inside Docker container..."

    # Create results directory if it doesn't exist
    mkdir -p "${RESULTS_DIR}"

    docker run --rm ${USE_TTY} \
        -v "${SOURCE_DIR}:${BUILD_DIR}/source:rw" \
        -v "${RESULTS_DIR}:${BUILD_DIR}/results:rw" \
        -v "${SCRIPT_DIR}/build.sh:${BUILD_DIR}/build.sh:ro" \
        -v "${SCRIPT_DIR}/patches:${BUILD_DIR}/patches:ro" \
        -e NODE_VERSION="${NODE_VERSION}" \
        "${DOCKER_IMAGE}" \
        /bin/bash -c "cd ${BUILD_DIR} && bash ${BUILD_DIR}/build.sh --inside-docker"
}

# Download Node.js source
download_source() {
    log_info "Downloading Node.js ${NODE_VERSION} source..."

    cd "${BUILD_DIR}/source"

    # Download if not already present
    if [ ! -f "node-v${NODE_VERSION}.tar.xz" ]; then
        wget "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}.tar.xz"
    fi

    # Clean and extract (always re-extract to ensure clean state)
    rm -rf "node-v${NODE_VERSION}"
    tar -xf "node-v${NODE_VERSION}.tar.xz"
}

# Build Node.js for a specific architecture
build_for_arch() {
    local arch="$1"
    local node_arch=""
    local target=""
    local debian_arch=""

    case "$arch" in
        x86_64)
            node_arch="x64"
            debian_arch="amd64"
            cc_prefix=""
            ;;
        aarch64)
            node_arch="arm64"
            debian_arch="arm64"
            cc_prefix="aarch64-linux-gnu-"
            ;;
        riscv64)
            node_arch="riscv64"
            debian_arch="riscv64"
            cc_prefix="riscv64-linux-gnu-"
            ;;
        *)
            log_error "Unknown architecture: $arch"
            return 1
            ;;
    esac

    log_info "Building Node.js for ${arch} (${node_arch})..."

    cd "${BUILD_DIR}/source/node-v${NODE_VERSION}"

    if [ "$arch" = "riscv64" ]; then
        log_info "  Applying RISCV64 simulator patch..."
        patch -p1 -N < "${SCRIPT_DIR}/patches/fix-riscv64-simulator.patch"
    fi

    # Clean previous build
    make clean 2>/dev/null || true

    # Configure arguments
    local configure_args=(
        --prefix=/usr
        --dest-cpu="${node_arch}"
        --openssl-use-def-ca-store
    )

    # Disable OpenSSL assembly for riscv64 (compatibility issues)
    if [ "$arch" = "riscv64" ]; then
        configure_args+=(
            --openssl-no-asm
        )
    fi

    # Set cross-compilation environment variables
    if [ -n "$cc_prefix" ]; then
        # Cross-compilation
        export CC="${cc_prefix}gcc"
        export CXX="${cc_prefix}g++"
        export AR="${cc_prefix}ar"
        export RANLIB="${cc_prefix}ranlib"
        export LINK="${cc_prefix}g++"
        # Explicitly set host compiler to native gcc/g++
        export CC_host="gcc"
        export CXX_host="g++"
        export AR_host="ar"
        export LINK_host="g++"
        configure_args+=(
            --cross-compiling
        )
    else
        # Native compilation
        export CC="gcc"
        export CXX="g++"
        export AR="ar"
        export RANLIB="ranlib"
        export LINK="g++"
        export CC_host="gcc"
        export CXX_host="g++"
    fi

    # Clear any static linking flags
    unset LDFLAGS
    unset CFLAGS
    unset CXXFLAGS

    log_info "  Configuring with: ${configure_args[*]}"
    ./configure "${configure_args[@]}"

    # Build
    log_info "  Compiling..."
    make -j$(nproc)

    # Create Debian package structure
    local pkg_dir="${BUILD_DIR}/nodejs-${arch}"
    local pkg_name="nodejs"
    local pkg_version="${NODE_VERSION}-1"

    log_info "  Creating Debian package..."

    rm -rf "${pkg_dir}"
    mkdir -p "${pkg_dir}/DEBIAN"
    mkdir -p "${pkg_dir}/usr"

    # Install to temporary directory
    make install DESTDIR="${pkg_dir}"

    # Create control file
    cat > "${pkg_dir}/DEBIAN/control" <<EOF
Package: ${pkg_name}
Version: ${pkg_version}
Architecture: ${debian_arch}
Maintainer: Debonezian Repository <maintainer@debonezian.org>
Provides: nodejs-lts
Conflicts: nodejs-legacy
Replaces: nodejs-legacy
Priority: optional
Section: web
Description: Node.js JavaScript runtime (LTS version ${NODE_VERSION})
 Node.js is a platform built on Chrome's JavaScript runtime for easily
 building fast, scalable network applications. Node.js uses an event-driven,
 non-blocking I/O model that makes it lightweight and efficient, perfect
 for data-intensive real-time applications that run across distributed devices.
 .
 This package contains the official Node.js LTS (Long Term Support) release
 built with glibc for Debian Trixie.
EOF

    # Create postinst script to update alternatives
    cat > "${pkg_dir}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e

# Update alternatives for node
update-alternatives --install /usr/bin/node node /usr/bin/node 100

exit 0
EOF
    chmod 755 "${pkg_dir}/DEBIAN/postinst"

    # Create prerm script to remove alternatives
    cat > "${pkg_dir}/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "remove" ]; then
    update-alternatives --remove node /usr/bin/node || true
fi

exit 0
EOF
    chmod 755 "${pkg_dir}/DEBIAN/prerm"

    # Build the package
    dpkg-deb --build "${pkg_dir}" "${BUILD_DIR}/results/${pkg_name}_${pkg_version}_${debian_arch}.deb"

    # Clean up
    rm -rf "${pkg_dir}"

    log_info "  Built ${pkg_name}_${pkg_version}_${debian_arch}.deb"
}

# Actual build process (runs inside Docker)
do_build() {
    log_info "Starting Node.js ${NODE_VERSION} build..."

    # Download source
    download_source

    # Build for each architecture
    for arch in "${ARCHITECTURES[@]}"; do
        build_for_arch "$arch"
    done

    # List built packages
    log_info "Built packages:"
    ls -lh "${BUILD_DIR}/results/"*.deb 2>/dev/null || log_warn "No .deb files found"

    log_info "Build completed successfully!"
}

# Main script logic
main() {
    if [ "${1:-}" = "--inside-docker" ]; then
        # We're inside Docker, run the actual build
        do_build
    else
        # We're on the host, run Docker
        if ! is_docker; then
            # Check if Docker is available
            if ! command -v docker &> /dev/null; then
                log_error "Docker is not installed or not in PATH"
                exit 1
            fi

            # Create source directory if it doesn't exist
            mkdir -p "${SOURCE_DIR}"

            # Build Docker image
            build_docker_image

            # Run build in Docker
            run_in_docker
        else
            log_error "Already running inside Docker, but --inside-docker flag not set"
            exit 1
        fi
    fi
}

main "$@"
