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
REPO_SUITE="${REPO_SUITE:-stable}"
REPO_COMPONENTS="${REPO_COMPONENTS:-main}"
REPO_ARCHITECTURES="${REPO_ARCHITECTURES:-amd64 arm64 riscv64}"
REPO_DESCRIPTION="${REPO_DESCRIPTION:-Debonezian Custom Debian Repository}"
REPO_ORIGIN="${REPO_ORIGIN:-Debonezian}"
REPO_LABEL="${REPO_LABEL:-Debonezian}"

REPO_DIR="${SCRIPT_DIR}/repo"
POOL_DIR="${REPO_DIR}/pool/main"
DISTS_DIR="${REPO_DIR}/dists"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" >&2
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Create repository directory structure
create_repo_structure() {
    log_info "Creating repository directory structure..."

    mkdir -p "${POOL_DIR}"

    for arch in ${REPO_ARCHITECTURES}; do
        mkdir -p "${DISTS_DIR}/${REPO_CODENAME}/main/binary-${arch}"
    done

    # Also create source directory
    mkdir -p "${DISTS_DIR}/${REPO_CODENAME}/main/source"
}

# Copy all .deb files to pool
copy_packages_to_pool() {
    log_info "Copying packages to pool..."

    local count=0

    # Find all .deb files in results directories
    while IFS= read -r deb_file; do
        if [ -f "$deb_file" ]; then
            log_info "  Adding $(basename "$deb_file")"
            cp "$deb_file" "${POOL_DIR}/"
            ((count++))
        fi
    done < <(find "${SCRIPT_DIR}" -path "*/results/*.deb" -type f)

    if [ $count -eq 0 ]; then
        log_warn "No .deb files found in any package results directories"
        log_info "Run 'make build' first to build packages"
        return 1
    fi

    log_info "Copied ${count} package(s) to pool"
}

# Generate Packages file for each architecture
generate_packages_files() {
    log_info "Generating Packages files..."

    for arch in ${REPO_ARCHITECTURES}; do
        local packages_file="${DISTS_DIR}/${REPO_CODENAME}/main/binary-${arch}/Packages"
        local packages_gz="${packages_file}.gz"
        local packages_xz="${packages_file}.xz"

        log_info "  Generating Packages file for ${arch}..."

        # Generate Packages file using dpkg-scanpackages
        # Note: This will include all packages, but apt will filter by architecture
        (cd "${REPO_DIR}" && dpkg-scanpackages --arch "${arch}" pool/ /dev/null 2>/dev/null > "${packages_file}" || true)

        # Check if any packages were found for this architecture
        if [ ! -s "${packages_file}" ]; then
            log_warn "    No packages found for ${arch}, creating empty Packages file"
            touch "${packages_file}"
        fi

        # Compress Packages file
        gzip -9 -k -f "${packages_file}"
        xz -9 -k -f "${packages_file}"

        log_info "    Created: binary-${arch}/Packages"
        log_info "    Created: binary-${arch}/Packages.gz"
        log_info "    Created: binary-${arch}/Packages.xz"
    done
}

# Generate Release file
generate_release_file() {
    log_info "Generating Release file..."

    local release_file="${DISTS_DIR}/${REPO_CODENAME}/Release"

    cat > "${release_file}" <<EOF
Origin: ${REPO_ORIGIN}
Label: ${REPO_LABEL}
Suite: ${REPO_SUITE}
Codename: ${REPO_CODENAME}
Architectures: ${REPO_ARCHITECTURES}
Components: ${REPO_COMPONENTS}
Description: ${REPO_DESCRIPTION}
Date: $(date -R -u)
EOF

    # Generate checksums for all files in dists
    log_info "Generating checksums..."

    # MD5Sum
    echo "MD5Sum:" >> "${release_file}"
    (cd "${DISTS_DIR}/${REPO_CODENAME}" && find . -type f ! -name "Release*" -exec md5sum {} \; | sed 's/\.\///' | awk '{print " " $1 " " $2 " " $3}') >> "${release_file}"

    # SHA1
    echo "SHA1:" >> "${release_file}"
    (cd "${DISTS_DIR}/${REPO_CODENAME}" && find . -type f ! -name "Release*" -exec sha1sum {} \; | sed 's/\.\///' | awk '{print " " $1 " " $2 " " $3}') >> "${release_file}"

    # SHA256
    echo "SHA256:" >> "${release_file}"
    (cd "${DISTS_DIR}/${REPO_CODENAME}" && find . -type f ! -name "Release*" -exec sha256sum {} \; | sed 's/\.\///' | awk '{print " " $1 " " $2 " " $3}') >> "${release_file}"

    log_info "Created Release file"
}

# Generate repository configuration file for users
generate_sources_list() {
    log_info "Generating sources.list example..."

    cat > "${REPO_DIR}/debonezian.list" <<EOF
# Debonezian Repository
# Add this file to /etc/apt/sources.list.d/

deb [arch=${REPO_ARCHITECTURES// /,}] file://$(realpath ${REPO_DIR}) ${REPO_CODENAME} ${REPO_COMPONENTS}
EOF

    log_info "Created debonezian.list"
}

# Main function
main() {
    log_info "Debian Repository Generator"
    log_info "Repository: ${REPO_CODENAME}"
    log_info "Architectures: ${REPO_ARCHITECTURES}"
    log_info ""

    # Check for required tools
    for tool in dpkg-scanpackages gzip xz; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "Required tool '$tool' not found. Please install it."
            exit 1
        fi
    done

    create_repo_structure
    copy_packages_to_pool || exit 1
    generate_packages_files
    generate_release_file
    generate_sources_list

    echo ""
    log_info "Repository generated successfully at: ${REPO_DIR}"
    log_info ""
    log_info "To use this repository locally:"
    log_info "  sudo cp ${REPO_DIR}/debonezian.list /etc/apt/sources.list.d/"
    log_info "  sudo apt update"
    log_info ""
    log_info "To sign the repository, run: make sign"
}

main "$@"
