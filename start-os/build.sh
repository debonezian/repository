#!/bin/bash

set -e  # Exit on error

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="${SCRIPT_DIR}/source"
RESULTS_DIR="${SCRIPT_DIR}/results"

# Architecture settings - default to host architecture
PLATFORM="${PLATFORM:-$(uname -m)}"
ENVIRONMENT="${ENVIRONMENT:-}"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" >&2
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Main build process
main() {
    # Check if source directory exists
    if [ ! -d "${SOURCE_DIR}" ]; then
        log_error "Source directory not found: ${SOURCE_DIR}"
        log_info "Please initialize the git submodule: git submodule update --init --recursive"
        exit 1
    fi

    log_info "Building StartOS and Start-Tunnel for platform: ${PLATFORM}"

    # Create results directory
    mkdir -p "${RESULTS_DIR}"

    # Change to source directory
    cd "${SOURCE_DIR}"

    # Initialize submodules if needed
    if [ ! -f "patch-db/client/package.json" ]; then
        log_info "Initializing git submodules..."
        git submodule update --init --recursive
    fi

    for ARCH in x86_64 aarch64 riscv64; do
        log_info "Building Start-Tunnel Debian package..."
        PLATFORM="${ARCH}" ENVIRONMENT="${ENVIRONMENT}" make tunnel-deb
    done
    
    for PLATFORM in x86_64 aarch64 riscv64 x86_64-nonfree aarch64-nonfree raspberrypi; do
        log_info "Building StartOS Debian package..."
        PLATFORM="${PLATFORM}" ENVIRONMENT="${ENVIRONMENT}" make deb
    done

    # Copy built packages to results directory
    log_info "Copying built packages to results directory..."
    if [ -d "results" ]; then
        cp results/*.deb "${RESULTS_DIR}/" 2>/dev/null || true
    fi

    # List built packages
    log_info "Built packages:"
    ls -lh "${RESULTS_DIR}"/*.deb 2>/dev/null || log_warn "No .deb files found in results directory"

    log_info "Build completed successfully!"
}

main "$@"
