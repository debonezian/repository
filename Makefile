.PHONY: all build clean clean-repo distclean sign help force
.SECONDARY:

# Configuration
REPO_DIR := $(CURDIR)/repo
REPO_CONF := $(CURDIR)/repo.conf
POOL_DIR := $(REPO_DIR)/pool/main
DISTS_DIR := $(REPO_DIR)/dists
RELEASE_FILE := $(DISTS_DIR)/debonezian/Release

# Find all package directories
PACKAGE_DIRS := $(shell find . -mindepth 2 -maxdepth 2 -name "build.sh" -type f -exec dirname {} \;)
PACKAGES := $(notdir $(PACKAGE_DIRS))

# Define build stamps for each package
BUILD_STAMPS := $(foreach pkg,$(PACKAGES),$(pkg)/.build-stamp)

# Collect all .deb files that should exist after builds
PACKAGE_DEBS := $(foreach pkg,$(PACKAGES),$(wildcard $(pkg)/results/*.deb))

# Default target
all: repo

help:
	@echo "Debian Repository Build System"
	@echo ""
	@echo "Targets:"
	@echo "  all         - Build all packages and generate repository (default)"
	@echo "  build       - Build all packages (incremental)"
	@echo "  repo        - Generate repository metadata"
	@echo "  sign        - Sign repository with GPG"
	@echo "  clean       - Clean all build artifacts"
	@echo "  clean-repo  - Clean repository directory"
	@echo "  distclean   - Clean everything"
	@echo "  force       - Force rebuild of all packages"
	@echo "  help        - Show this help message"
	@echo ""
	@echo "Packages found:"
	@$(foreach pkg,$(PACKAGES),echo "  - $(pkg)";)
	@echo ""
	@echo "Package-specific targets:"
	@$(foreach pkg,$(PACKAGES),echo "  $(pkg)       - Build only $(pkg)";)

# Build all packages
build: $(BUILD_STAMPS)

# Force rebuild all packages
force: clean build

# Pattern rule for building individual packages
%/.build-stamp: %/build.sh $(wildcard %/Dockerfile) $(wildcard %/source/**/*)
	@echo "===================================================="
	@echo "Building $*..."
	@echo "===================================================="
	@cd $* && ./build.sh
	@touch $@
	@echo ""

# Create individual package targets
.PHONY: $(PACKAGES)
$(PACKAGES): %: %/.build-stamp

# Generate repository metadata - depends on all build stamps
$(RELEASE_FILE): $(BUILD_STAMPS) generate-repo.sh repo.conf
	@echo "===================================================="
	@echo "Generating Debian repository metadata..."
	@echo "===================================================="
	@./generate-repo.sh

# Repository target
repo: $(RELEASE_FILE)

# Sign repository - depends on Release file
$(DISTS_DIR)/debonezian/Release.gpg $(DISTS_DIR)/debonezian/InRelease: $(RELEASE_FILE) sign-repo.sh
	@echo "===================================================="
	@echo "Signing repository..."
	@echo "===================================================="
	@./sign-repo.sh

# Sign target
sign: $(DISTS_DIR)/debonezian/Release.gpg

# Clean all build artifacts
clean:
	@echo "Cleaning build artifacts..."
	@$(foreach pkg,$(PACKAGES), \
		echo "  Cleaning $(pkg)..."; \
		rm -rf $(pkg)/results/*.deb $(pkg)/.build-stamp; \
	)
	@echo "Done!"

# Clean repository
clean-repo:
	@echo "Cleaning repository..."
	@rm -rf $(REPO_DIR)
	@echo "Done!"

# Clean everything
distclean: clean clean-repo
	@echo "All cleaned!"
