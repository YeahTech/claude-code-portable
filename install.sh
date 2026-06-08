#!/usr/bin/env bash
#
# Claude Code Portable Installer
# ===============================
# Installs Claude Code (v2.1.165) from a portable package.
# No Node.js, npm, or internet connection required.
#
# Usage:
#   chmod +x install.sh
#   ./install.sh
#
# The install script is designed to be run from within the extracted
# tarball directory, or from anywhere — it auto-detects the binary
# location relative to itself.

set -euo pipefail

CLAUDE_VERSION="2.1.165"
CLAUDE_BIN_NAME="claude"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

log_info()  { printf "${GREEN}[INFO]${NC} %s\n" "$*"; }
log_warn()  { printf "${YELLOW}[WARN]${NC} %s\n" "$*"; }
log_error() { printf "${RED}[ERROR]${NC} %s\n" "$*"; }
log_step()  { printf "${CYAN}==>${NC} %s\n" "$*"; }

# ---------------------------------------------------------------------------
# Detect install paths
# ---------------------------------------------------------------------------
INSTALL_BIN_DIR="${HOME}/.local/bin"
INSTALL_VERSION_DIR="${HOME}/.local/share/claude/versions"
INSTALL_TARGET="${INSTALL_VERSION_DIR}/${CLAUDE_VERSION}"
INSTALL_SYMLINK="${INSTALL_BIN_DIR}/${CLAUDE_BIN_NAME}"

# ---------------------------------------------------------------------------
# Find the binary to install
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "${SCRIPT_DIR}/claude" ]]; then
    SOURCE_BINARY="${SCRIPT_DIR}/claude"
elif [[ -f "${SCRIPT_DIR}/package/claude" ]]; then
    SOURCE_BINARY="${SCRIPT_DIR}/package/claude"
else
    log_error "Cannot find claude binary."
    log_error "Expected at: ${SCRIPT_DIR}/claude or ${SCRIPT_DIR}/package/claude"
    log_error "Make sure you run this script from the extracted tarball directory."
    exit 1
fi

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------
log_step "Claude Code v${CLAUDE_VERSION} Portable Installer"
echo ""

# Check architecture
ARCH="$(uname -m)"
if [[ "${ARCH}" != "x86_64" ]]; then
    log_error "This package is built for x86_64 Linux. Your architecture: ${ARCH}"
    log_error "Please download the correct package for your platform."
    exit 1
fi

# Check OS
if [[ "$(uname -s)" != "Linux" ]]; then
    log_error "This package is for Linux only. Your OS: $(uname -s)"
    exit 1
fi

# Check glibc (minimum 2.35 for this binary, but it should work on older too)
if command -v ldd &>/dev/null; then
    GLIBC_VER="$(ldd --version 2>&1 | head -1 | grep -oP '[\d]+\.[\d]+' | head -1 || echo "0")"
    log_info "Detected glibc ${GLIBC_VER}"
fi

# Check required system libraries
log_info "Checking system libraries..."
MISSING_LIBS=()
for lib in libc.so.6 librt.so.1 libpthread.so.0 libdl.so.2 libm.so.6; do
    if ! ldconfig -p 2>/dev/null | grep -q "${lib}"; then
        # Fallback: try ldd on /bin/sh
        if ! ldd /bin/sh 2>/dev/null | grep -q "${lib}"; then
            MISSING_LIBS+=("${lib}")
        fi
    fi
done

if [[ ${#MISSING_LIBS[@]} -gt 0 ]]; then
    log_warn "Some system libraries may be missing: ${MISSING_LIBS[*]}"
    log_warn "The binary may not run. Continuing anyway..."
fi

# ---------------------------------------------------------------------------
# Verify binary
# ---------------------------------------------------------------------------
log_info "Verifying binary..."
if [[ ! -x "${SOURCE_BINARY}" ]]; then
    chmod +x "${SOURCE_BINARY}"
fi

BINARY_SIZE="$(du -h "${SOURCE_BINARY}" | cut -f1)"
log_info "Binary size: ${BINARY_SIZE}"

if [[ ! -s "${SOURCE_BINARY}" ]]; then
    log_error "Binary is empty or corrupt."
    exit 1
fi

# ---------------------------------------------------------------------------
# Create directories
# ---------------------------------------------------------------------------
log_step "Creating directories..."

mkdir -p "${INSTALL_BIN_DIR}"
mkdir -p "${INSTALL_VERSION_DIR}"

# ---------------------------------------------------------------------------
# Install binary
# ---------------------------------------------------------------------------
log_step "Installing Claude Code v${CLAUDE_VERSION}..."

# Copy binary to versions directory
if [[ -f "${INSTALL_TARGET}" ]]; then
    log_warn "Version ${CLAUDE_VERSION} already exists at ${INSTALL_TARGET}"
    printf "Overwrite? [y/N] "
    read -r REPLY
    if [[ ! "${REPLY}" =~ ^[Yy]$ ]]; then
        log_info "Skipping binary copy, keeping existing."
    else
        cp -f "${SOURCE_BINARY}" "${INSTALL_TARGET}"
        chmod +x "${INSTALL_TARGET}"
        log_info "Binary updated."
    fi
else
    cp "${SOURCE_BINARY}" "${INSTALL_TARGET}"
    chmod +x "${INSTALL_TARGET}"
    log_info "Binary installed to ${INSTALL_TARGET}"
fi

# ---------------------------------------------------------------------------
# Create/update symlink
# ---------------------------------------------------------------------------
log_step "Creating symlink..."

if [[ -L "${INSTALL_SYMLINK}" ]]; then
    CURRENT_TARGET="$(readlink -f "${INSTALL_SYMLINK}")"
    if [[ "${CURRENT_TARGET}" == "$(readlink -f "${INSTALL_TARGET}")" ]]; then
        log_info "Symlink already points to correct binary."
    else
        rm -f "${INSTALL_SYMLINK}"
        ln -s "${INSTALL_TARGET}" "${INSTALL_SYMLINK}"
        log_info "Symlink updated: ${INSTALL_SYMLINK} -> ${INSTALL_TARGET}"
    fi
elif [[ -f "${INSTALL_SYMLINK}" ]]; then
    log_warn "${INSTALL_SYMLINK} exists and is not a symlink."
    printf "Replace with symlink? [y/N] "
    read -r REPLY
    if [[ "${REPLY}" =~ ^[Yy]$ ]]; then
        rm -f "${INSTALL_SYMLINK}"
        ln -s "${INSTALL_TARGET}" "${INSTALL_SYMLINK}"
        log_info "Symlink created."
    fi
else
    ln -s "${INSTALL_TARGET}" "${INSTALL_SYMLINK}"
    log_info "Symlink created: ${INSTALL_SYMLINK} -> ${INSTALL_TARGET}"
fi

# ---------------------------------------------------------------------------
# PATH configuration
# ---------------------------------------------------------------------------
log_step "Checking PATH..."

if echo "${PATH}" | tr ':' '\n' | grep -qxF "${INSTALL_BIN_DIR}"; then
    log_info "${INSTALL_BIN_DIR} is already in your PATH."
else
    log_warn "${INSTALL_BIN_DIR} is NOT in your PATH."
    echo ""
    echo "  Add the following to your shell config to use 'claude' directly:"
    echo ""
    echo "    export PATH=\"\${HOME}/.local/bin:\${PATH}\""
    echo ""
    echo "  For bash, add it to ~/.bashrc:"
    echo "    echo 'export PATH=\"\${HOME}/.local/bin:\${PATH}\"' >> ~/.bashrc"
    echo ""
    echo "  For zsh, add it to ~/.zshrc:"
    echo "    echo 'export PATH=\"\${HOME}/.local/bin:\${PATH}\"' >> ~/.zshrc"
    echo ""

    printf "Add to ~/.bashrc and ~/.zshrc automatically? [y/N] "
    read -r REPLY
    if [[ "${REPLY}" =~ ^[Yy]$ ]]; then
        for rc in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
            if [[ -f "${rc}" ]]; then
                if ! grep -q "${INSTALL_BIN_DIR}" "${rc}" 2>/dev/null; then
                    echo "" >> "${rc}"
                    echo "# Claude Code" >> "${rc}"
                    echo "export PATH=\"\${HOME}/.local/bin:\${PATH}\"" >> "${rc}"
                    log_info "Added to ${rc}"
                else
                    log_info "${rc} already has the PATH entry."
                fi
            fi
        done
    fi
fi

# ---------------------------------------------------------------------------
# Verify installation
# ---------------------------------------------------------------------------
log_step "Verifying installation..."

if "${INSTALL_TARGET}" --version &>/dev/null; then
    INSTALLED_VERSION="$("${INSTALL_TARGET}" --version 2>&1)"
    log_info "Installation successful! ${INSTALLED_VERSION}"
else
    log_error "Binary verification failed."
    log_error "Try running: ${INSTALL_TARGET} --version"
    exit 1
fi

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
echo ""
echo "=============================================="
printf "${GREEN}  Claude Code v${CLAUDE_VERSION} installed!${NC}\n"
echo "=============================================="
echo ""
echo "  Binary:   ${INSTALL_TARGET}"
echo "  Symlink:  ${INSTALL_SYMLINK}"
echo ""
echo "  Run with: claude"
echo ""
echo "  If 'claude' is not found, restart your shell or run:"
echo "    export PATH=\"\${HOME}/.local/bin:\${PATH}\""
echo ""
