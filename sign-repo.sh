#!/bin/bash

set -e  # Exit on error
set -u  # Exit on undefined variable

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source repository configuration if it exists
if [ -f "${SCRIPT_DIR}/repo.conf" ]; then
    source "${SCRIPT_DIR}/repo.conf"
fi

# Repository configuration (with defaults)
REPO_CODENAME="${REPO_CODENAME:-debonezian}"
GPG_KEY="${GPG_KEY:-}"

REPO_DIR="${SCRIPT_DIR}/repo"
DISTS_DIR="${REPO_DIR}/dists"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if GPG is available
check_gpg() {
    if ! command -v gpg &> /dev/null; then
        log_error "GPG is not installed. Please install gnupg."
        exit 1
    fi
}

# Get GPG key to use
get_gpg_key() {
    if [ -n "$GPG_KEY" ]; then
        echo "$GPG_KEY"
        return
    fi

    # List available GPG keys
    log_info "Available GPG keys:"
    gpg --list-secret-keys --keyid-format LONG

    echo ""
    log_info "Enter the GPG key ID to use (or press Enter to create a new key):"
    read -r key_id

    if [ -z "$key_id" ]; then
        log_warn "No key ID provided. Repository will not be signed."
        log_info "To sign later, run: GPG_KEY=<key-id> make sign"
        exit 0
    fi

    echo "$key_id"
}

# Export public key for users
export_public_key() {
    local key_id="$1"

    log_info "Exporting public key..."

    gpg --armor --export "$key_id" > "${REPO_DIR}/public.key"

    log_info "Public key exported to: ${REPO_DIR}/public.key"
    log_info ""
    log_info "Users can add this key with:"
    log_info "  sudo apt-key add $(realpath ${REPO_DIR}/public.key)"
    log_info "Or (for newer apt):"
    log_info "  sudo cp $(realpath ${REPO_DIR}/public.key) /etc/apt/trusted.gpg.d/debonezian.asc"
}

# Sign Release file
sign_release() {
    local key_id="$1"
    local release_file="${DISTS_DIR}/${REPO_CODENAME}/Release"

    if [ ! -f "$release_file" ]; then
        log_error "Release file not found: $release_file"
        log_info "Run 'make repo' first to generate the repository"
        exit 1
    fi

    log_info "Signing Release file..."

    # Create detached signature (Release.gpg)
    gpg --default-key "$key_id" \
        --armor \
        --detach-sign \
        --output "${release_file}.gpg" \
        "$release_file"

    # Create inline signature (InRelease)
    gpg --default-key "$key_id" \
        --armor \
        --clearsign \
        --output "${DISTS_DIR}/${REPO_CODENAME}/InRelease" \
        "$release_file"

    log_info "Created Release.gpg"
    log_info "Created InRelease"
}

# Main function
main() {
    log_info "Debian Repository Signing"
    log_info ""

    check_gpg

    # Get GPG key
    key_id=$(get_gpg_key)

    if [ -z "$key_id" ]; then
        exit 0
    fi

    # Sign the release
    sign_release "$key_id"

    # Export public key
    export_public_key "$key_id"

    echo ""
    log_info "Repository signed successfully!"
}

main "$@"
