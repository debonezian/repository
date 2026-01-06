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
DOCKER_IMAGE="linux-deepcomputing-builder"

# Detect if running in a TTY
if [ -t 0 ]; then
    USE_TTY="-it"
else
    USE_TTY=""
fi

# Architecture settings
ARCH="riscv"
CROSS_COMPILE="riscv64-linux-gnu-"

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
        -e ARCH="${ARCH}" \
        -e CROSS_COMPILE="${CROSS_COMPILE}" \
        "${DOCKER_IMAGE}" \
        /bin/bash -c "cd ${BUILD_DIR} && bash /build/source/../build.sh --inside-docker"
}

# Actual build process (runs inside Docker)
do_build() {
    log_info "Starting kernel build for riscv64..."

    cd /build/source

    # Get kernel version
    KERNEL_VERSION=$(make kernelversion 2>/dev/null || echo "unknown")
    log_info "Kernel version: ${KERNEL_VERSION}"

    # Configure kernel for riscv64
    log_info "Configuring kernel..."
    if [ -f "arch/${ARCH}/configs/defconfig" ]; then
        make ARCH="${ARCH}" CROSS_COMPILE="${CROSS_COMPILE}" defconfig
    else
        log_error "No default config found for ${ARCH}"
        exit 1
    fi

    # Build Debian packages using bindeb-pkg
    log_info "Building Debian packages using bindeb-pkg..."
    make ARCH="${ARCH}" \
         CROSS_COMPILE="${CROSS_COMPILE}" \
         LOCALVERSION="-deepcomputing" \
         KDEB_PKGVERSION="1.0" \
         bindeb-pkg \
         -j$(nproc)

    # Move built packages to results directory
    log_info "Collecting built packages..."
    find /build -maxdepth 1 -name "*.deb" -exec mv {} /build/results/ \;

    # Get the actual kernel version with flavor
    FULL_VERSION="${KERNEL_VERSION}-deepcomputing"

    # Create metapackages
    log_info "Creating metapackages..."
    create_metapackages "${FULL_VERSION}"

    # List built packages
    log_info "Built packages:"
    ls -lh /build/results/*.deb 2>/dev/null || log_warn "No .deb files found"

    log_info "Build completed successfully!"
}

# Create metapackages that depend on the versioned packages
create_metapackages() {
    local full_version="$1"
    local meta_dir="/build/meta"
    local pkg_version="1.0"

    # Create metapackage for linux-image-deepcomputing
    create_metapackage \
        "linux-image-deepcomputing" \
        "linux-image-${full_version}" \
        "${pkg_version}" \
        "Linux kernel image for DeepComputing (metapackage)" \
        "This metapackage will always depend on the latest linux-image-deepcomputing kernel."

    # Create metapackage for linux-headers-deepcomputing
    create_metapackage \
        "linux-headers-deepcomputing" \
        "linux-headers-${full_version}" \
        "${pkg_version}" \
        "Linux kernel headers for DeepComputing (metapackage)" \
        "This metapackage will always depend on the latest linux-headers-deepcomputing kernel headers."
}

# Create a single metapackage
create_metapackage() {
    local package_name="$1"
    local depends_on="$2"
    local version="$3"
    local description="$4"
    local long_description="$5"

    local meta_dir="/build/meta/${package_name}"

    log_info "  Creating ${package_name}..."

    # Create directory structure
    mkdir -p "${meta_dir}/DEBIAN"

    # Create control file
    cat > "${meta_dir}/DEBIAN/control" <<EOF
Package: ${package_name}
Version: ${version}
Architecture: riscv64
Maintainer: DeepComputing <maintainer@deepcomputing.io>
Depends: ${depends_on}
Priority: optional
Section: kernel
Description: ${description}
 ${long_description}
EOF

    # Build the metapackage
    dpkg-deb --build "${meta_dir}" "/build/results/${package_name}_${version}_riscv64.deb"

    # Clean up
    rm -rf "${meta_dir}"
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

            # Check if source directory exists
            if [ ! -d "${SOURCE_DIR}" ]; then
                log_error "Source directory not found: ${SOURCE_DIR}"
                log_info "Please initialize the git submodule: git submodule update --init --recursive"
                exit 1
            fi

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
