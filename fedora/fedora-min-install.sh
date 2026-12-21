#!/usr/bin/env bash
set -euo pipefail

# 1. Check for root privileges and verify OS
if [[ $EUID -ne 0 ]]; then
   echo "Error: Please run this script as root (e.g., sudo $0)"
   exit 1
fi

source /etc/os-release
if [[ "${ID:-}" != "fedora" ]]; then
    echo "Error: This script is intended exclusively for Fedora Linux."
    exit 1
fi

# 2. Interactive desktop environment selection
echo "=================================================="
echo "  Fedora ${VERSION_ID:-45} - Minimal Installation"
echo "=================================================="
echo "Select a desktop environment:"
echo "  1) GNOME (Minimal Wayland)"
echo "  2) KDE Plasma (Minimal Wayland + Plasma Login)"
echo "  0) Exit"
echo "--------------------------------------------------"
read -rp "Your choice [1-2]: " DE_CHOICE

case "$DE_CHOICE" in
    1)
        DE_NAME="GNOME"
        DM_SERVICE="gdm.service"
        DE_PKGS=(
            gnome-shell
            mutter
            gnome-session-wayland-session
            gdm
            gnome-control-center
            gnome-terminal
            nautilus
            gvfs
            gvfs-fuse
            gnome-keyring
            gnome-keyring-pam
            xdg-desktop-portal-gnome
            xdg-desktop-portal-gtk
            xdg-user-dirs-gtk
            adwaita-icon-theme
            gnome-themes-extra
            cantarell-fonts
            gnome-calculator
            gnome-disk-utility
            gnome-system-monitor
            gnome-software
            gnome-tweaks
            evince
            eog
            eog-plugins
            gedit
            file-roller
        )
        ;;
    2)
        DE_NAME="KDE Plasma"
        DM_SERVICE="plasmalogin.service"
        DE_PKGS=(
            plasma-desktop
            plasma-workspace
            plasma-workspace-wayland
            kwin-wayland
            plasma-login-manager
            plasma-breeze
            plasma-systemsettings
            polkit-kde
            xdg-desktop-portal-kde
            qt6-qtwayland
            plasma-nm
            plasma-pa
            kscreen
            konsole
            dolphin
            kio-extras
            plasma-discover
            plasma-discover-notifier
            plasma-discover-packagekit
            plasma-discover-flatpak 
            plasma-systemmonitor
            kde-partitionmanager
            kde-print-manager
            dolphin
            konsole
            okular
            gwenview
            spectacle
            kate
            ark
        )
        ;;
    0)
        echo "Installation cancelled."
        exit 0
        ;;
    *)
        echo "Invalid choice. Please run the script again and enter 1 or 2."
        exit 1
        ;;
esac

echo ""
echo "==> Selected environment: $DE_NAME"
echo "==> Updating base system and DNF5 plugins..."
dnf upgrade -y --refresh
dnf install -y --setopt=install_weak_deps=False dnf5-plugins

# 3. Common system, audio, font, and graphics packages
COMMON_PKGS=(
    xdg-user-dirs
    mesa-dri-drivers
    mesa-libEGL
    mesa-libGLES
    dbus-broker
    pipewire
    pipewire-pulseaudio
    pipewire-alsa
    wireplumber
    google-noto-sans-fonts
    dejavu-sans-fonts
    firefox
    fuse
    bash-completion
    htop
    dnf-plugins-core
    libreoffice
    libreoffice-gtk3
    tkdnd
    fastfetch
    cups
    @development-tools
)

# 4. Automatic environment detection (Virtual Machine vs Physical Hardware)
ENV_PKGS=()
IS_VM=false

if systemd-detect-virt --quiet; then
    IS_VM=true
    VIRT_TYPE=$(systemd-detect-virt)
    echo "==> Virtual machine detected ($VIRT_TYPE). Preparing VM packages..."
    ENV_PKGS=(
        spice-vdagent
        qemu-guest-agent
    )
else
    echo "==> Physical hardware detected. Preparing laptop/desktop drivers and tools..."
    ENV_PKGS=(
        NetworkManager-wifi
        wpa_supplicant
        fwupd
        mesa-vulkan-drivers
        libva
        linux-firmware
    )
    if [[ "$DE_NAME" == "GNOME" ]]; then
        ENV_PKGS+=(power-profiles-daemon bluez)
    else
        ENV_PKGS+=(powerdevil bluedevil)
    fi
fi

# 5. Install all selected packages without weak dependencies
echo "==> Installing packages (install_weak_deps=False)..."
dnf install -y --setopt=install_weak_deps=False \
    "${COMMON_PKGS[@]}" \
    "${DE_PKGS[@]}" \
    "${ENV_PKGS[@]}"

# 6. Configure system services
echo "==> Configuring system services..."
systemctl enable "$DM_SERVICE"
systemctl enable NetworkManager.service
systemctl enable dbus-broker.service

if [[ "$IS_VM" == true ]]; then
    systemctl enable qemu-guest-agent.service
    systemctl enable spice-vdagentd.service 2>/dev/null || true
else
    systemctl enable bluetooth.service 2>/dev/null || true
    systemctl enable fstrim.timer
    if [[ "$DE_NAME" == "GNOME" ]]; then
        systemctl enable power-profiles-daemon.service 2>/dev/null || true
    fi
fi

systemctl set-default graphical.target

echo ""
echo "=================================================="
echo "  Installation ($DE_NAME) completed successfully!"
echo "=================================================="
read -rp "Would you like to reboot the system now? (y/N): " REBOOT_CHOICE
if [[ "${REBOOT_CHOICE,,}" == "y" ]]; then
    reboot
fi
