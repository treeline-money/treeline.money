#!/bin/bash
# Treeline CLI Installer
# Usage: curl -fsSL https://treeline.money/install.sh | sh
#
# Installs the Treeline CLI to ~/.treeline/bin/tl (no sudo required)

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

REPO="treeline-money/treeline"
INSTALL_DIR="$HOME/.treeline/bin"
BINARY_NAME="tl"

# Detect OS and architecture
detect_platform() {
    OS="$(uname -s)"
    ARCH="$(uname -m)"

    case "$OS" in
        Linux*)
            case "$ARCH" in
                x86_64)
                    PLATFORM="linux"
                    ARTIFACT="tl-linux-x64"
                    ;;
                *)
                    printf '%b\n' "${RED}Error: Unsupported architecture: $ARCH${NC}"
                    echo "Supported: x86_64"
                    exit 1
                    ;;
            esac
            ;;
        Darwin*)
            case "$ARCH" in
                arm64)
                    PLATFORM="macos"
                    ARTIFACT="tl-macos-arm64"
                    ;;
                x86_64)
                    PLATFORM="macos"
                    ARTIFACT="tl-macos-x64"
                    ;;
                *)
                    printf '%b\n' "${RED}Error: Unsupported architecture: $ARCH${NC}"
                    exit 1
                    ;;
            esac
            ;;
        MINGW*|MSYS*|CYGWIN*)
            printf '%b\n' "${YELLOW}For Windows, please use PowerShell:${NC}"
            echo "  irm https://treeline.money/install.ps1 | iex"
            exit 1
            ;;
        *)
            printf '%b\n' "${RED}Error: Unsupported operating system: $OS${NC}"
            echo "Supported: Linux, macOS"
            echo "For Windows, use: irm https://treeline.money/install.ps1 | iex"
            exit 1
            ;;
    esac
}

# Get latest release version
# GitHub sends this either over many lines or all on one, so only match the field itself
get_latest_version() {
    if command -v curl > /dev/null 2>&1; then
        VERSION=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
    elif command -v wget > /dev/null 2>&1; then
        VERSION=$(wget -qO- "https://api.github.com/repos/$REPO/releases/latest" | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
    else
        printf '%b\n' "${RED}Error: curl or wget is required${NC}"
        exit 1
    fi

    if [ -z "$VERSION" ]; then
        printf '%b\n' "${RED}Error: Could not determine latest version${NC}"
        exit 1
    fi
}

# Download and install
install() {
    printf '%b\n' "${GREEN}Installing Treeline CLI...${NC}"
    echo ""

    detect_platform
    get_latest_version

    echo "  Platform: $PLATFORM ($ARCH)"
    echo "  Version:  $VERSION"
    echo "  Install:  $INSTALL_DIR/$BINARY_NAME"
    echo ""

    # Create install directory
    mkdir -p "$INSTALL_DIR"

    # Download URL
    DOWNLOAD_URL="https://github.com/$REPO/releases/download/$VERSION/$ARTIFACT"

    printf '%b\n' "${YELLOW}Downloading...${NC}"

    # Download to temp location first
    TMP_FILE=$(mktemp)
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL "$DOWNLOAD_URL" -o "$TMP_FILE"
    else
        wget -q "$DOWNLOAD_URL" -O "$TMP_FILE"
    fi

    chmod +x "$TMP_FILE"

    # Install to ~/.treeline/bin (no sudo required)
    mv "$TMP_FILE" "$INSTALL_DIR/$BINARY_NAME"

    echo ""
    printf '%b\n' "${GREEN}Installed successfully to $INSTALL_DIR/$BINARY_NAME${NC}"

    # Add to PATH if not already there
    add_to_path

    echo ""
    echo "Run 'tl status' to get started."
}

# Add ~/.treeline/bin to PATH in shell config
add_to_path() {
    PATH_ENTRY='export PATH="$HOME/.treeline/bin:$PATH"'

    # Check if already in PATH
    if echo "$PATH" | grep -q "$HOME/.treeline/bin"; then
        return
    fi

    # Detect shell and config file
    SHELL_NAME=$(basename "$SHELL")
    case "$SHELL_NAME" in
        zsh)
            RC_FILE="$HOME/.zshrc"
            ;;
        bash)
            # macOS uses .bash_profile, Linux uses .bashrc
            if [ "$(uname -s)" = "Darwin" ]; then
                RC_FILE="$HOME/.bash_profile"
            else
                RC_FILE="$HOME/.bashrc"
            fi
            ;;
        *)
            RC_FILE="$HOME/.profile"
            ;;
    esac

    # Check if already in rc file
    if [ -f "$RC_FILE" ] && grep -q "/.treeline/bin" "$RC_FILE"; then
        printf '%b\n' "${GREEN}PATH already configured in $RC_FILE${NC}"
        return
    fi

    echo ""
    printf '%b\n' "${YELLOW}Adding to PATH in $RC_FILE...${NC}"

    # Add to rc file
    echo "" >> "$RC_FILE"
    echo "# Treeline CLI" >> "$RC_FILE"
    echo "$PATH_ENTRY" >> "$RC_FILE"

    printf '%b\n' "${GREEN}Added to PATH.${NC}"
    echo ""
    printf '%b\n' "${YELLOW}To use 'tl' now, run:${NC}"
    echo "  source $RC_FILE"
    echo ""
    echo "Or restart your terminal."
}

install
