#!/bin/bash

set -e

REPO="0FL01/AyuGramDesktop-flatpak"
TEMP_DIR=$(mktemp -d)

check_flatpak() {
    if ! command -v flatpak &> /dev/null; then
        echo "Flatpak is not installed. Installing..."
        
        SUDO=""
        if [ "$EUID" -ne 0 ]; then
            SUDO="sudo"
        fi
        
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            
            case "$ID" in
                fedora|rhel|centos|rocky|almalinux)
                    $SUDO dnf install -y flatpak
                    ;;
                ubuntu|debian|linuxmint|pop|mint)
                    $SUDO apt update
                    $SUDO apt install -y flatpak
                    ;;
                arch|manjaro|endeavouros|artix)
                    $SUDO pacman -S --noconfirm flatpak
                    ;;
                opensuse*|suse)
                    $SUDO zypper install -y flatpak
                    ;;
                alpine)
                    $SUDO apk add flatpak
                    ;;
                nixos)
                    echo "Error: On NixOS use configuration.nix to install flatpak"
                    echo "Add 'services.flatpak.enable = true;' to your configuration"
                    rm -rf "$TEMP_DIR"
                    exit 1
                    ;;
                void)
                    $SUDO xbps-install -S flatpak
                    ;;
                gentoo)
                    $SUDO emerge sys-apps/flatpak
                    ;;
                *)
                    echo "Your distribution is not supported, please contact @shareui"
                    rm -rf "$TEMP_DIR"
                    exit 1
                    ;;
            esac
            
            echo "Adding Flathub repository..."
            flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
            
            echo "Flatpak successfully installed!"
        else
            echo "Your distribution is not supported, please contact @shareui"
            rm -rf "$TEMP_DIR"
            exit 1
        fi
    else
        echo "Flatpak is already installed"
    fi
}

check_flatpak

echo "Fetching latest release information..."
LATEST_RELEASE=$(curl -s "https://api.github.com/repos/${REPO}/releases/latest")

DOWNLOAD_URL=$(echo "$LATEST_RELEASE" | grep -o 'https://.*\.flatpak' | head -n 1)

if [ -z "$DOWNLOAD_URL" ]; then
    echo "Error: Could not find .flatpak file in latest release"
    rm -rf "$TEMP_DIR"
    exit 1
fi

FILENAME=$(basename "$DOWNLOAD_URL")

echo "Downloading $FILENAME..."
curl -L -o "${TEMP_DIR}/${FILENAME}" "$DOWNLOAD_URL"

echo "Installing flatpak package..."
flatpak install -y "${TEMP_DIR}/${FILENAME}"

rm -rf "$TEMP_DIR"

echo "Installation completed successfully!"
