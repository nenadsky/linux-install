## Fedora 45 Minimal KDE Plasma / GNOME Install

A guide and automated installation script to set up Fedora 45 Linux with either the **KDE Plasma** or **GNOME** Desktop Environment (DE) on top of a minimal Fedora installation. This gives you full control over installed packages and results in a cleaner, lighter, Wayland-native system compared to the official Fedora KDE Spin or Workstation editions.

I created this guide and script because the official Fedora desktop editions include many pre-installed applications and background services that most users never need. Rather than an extreme, unusable form of minimalism, the goal here is a lean, reliable desktop foundation without redundant software (such as multiple text editors, overlapping software centers, or unused PIM suites).

**Warning:**
If you are installing Fedora Linux on a physical machine, ensure that all important files are backed up externally before partitioning your drives. You follow these instructions and execute the script at your own risk, assuming full responsibility for verifying hardware compatibility and troubleshooting environment-specific configurations.

## Video Tutorial

Watch the step-by-step installation walkthrough demonstrating the minimal Fedora setup and desktop installation process:

[<img src="https://img.youtube.com/vi/Bxa8b8QSBVU/hqdefault.jpg" width="560" height="315"
/>](https://www.youtube.com/embed/Bxa8b8QSBVU)

## Resources & Requirements

* **Fedora Everything ISO:** Download the net-install image from the [Fedora Everything page](https://fedoraproject.org/misc/).

* **Boot Media:** Create a bootable USB drive following the official [Preparing Boot Media]([https://docs.fedoraproject.org/en-US/fedora/latest/preparing-boot-media/#sect-preparing-obtaining-images](https://docs.fedoraproject.org/en-US/quick-docs/creating-and-using-a-live-installation-image/#_restoring_the_usb_flash_drive)) guide.

* **Repository:** [nenadsky/linux-install (Fedora)](https://github.com/nenadsky/linux-install/tree/main/fedora)

* **Original Inspiration:** [Zer0CoolX/Fedora-KDE-Minimal-Install-Guide](https://github.com/Zer0CoolX/Fedora-KDE-Minimal-Install-Guide)

* **Internet Connection:** Required during and after installation, as the Everything ISO only contains the core installer and fetches selected packages over the network.

## 1. Install Fedora 45 Minimal Base System

1. Boot from your Fedora Everything installation media and select **Install Fedora**.

2. In the Anaconda installer, select your language and proceed to the **Installation Summary** screen:

   * **Localization:** Set your timezone, keyboard layout, and language support.

   * **Installation Destination:** Choose your target drive (Automatic partitioning or custom layout, with optional LUKS disk encryption).

   * **Network & Hostname:** Enable your Ethernet or Wi-Fi connection and optionally set a hostname.

     * *Hidden Wi-Fi Tip:* If Anaconda does not show your hidden SSID, click any visible protected Wi-Fi network, click **Cancel** on the password prompt, click **Configure** at the bottom right, enter your hidden SSID and security credentials, save, and toggle the Wi-Fi switch off and on.

   * **Software Selection:** On the left pane, select **Custom Operating System** (or **Minimal Install**) and leave all add-ons on the right pane unchecked.

3. Configure your **Root Account** and create your **User Account** (check **Make this user administrator** so your user has `sudo` privileges).

4. Click **Begin Installation**. Once completed, reboot into the minimal TTY text console and log in.

## 2. Automated Installation Script (`fedora-minimal.sh`)

Instead of manually typing long `dnf` commands and configuring services separately for virtual machines and physical laptops, the unified `fedora-minimal.sh` script handles the entire setup interactively for **Fedora 45**.

### Quick Start

Download or clone the repository, make the script executable, and run it with `sudo`:

```
chmod +x fedora-minimal.sh
sudo ./fedora-minimal.sh

```

Select **1** for **GNOME (Minimal Wayland)** or **2** for **KDE Plasma (Minimal Wayland + Plasma Login)**, and the script will automatically install the required packages, configure the display manager, and prompt for a reboot.

### How the Script Works (Block-by-Block Breakdown)

#### Block 1: Privilege & OS Verification

```
if [[ $EUID -ne 0 ]]; then
   echo "Error: Please run this script as root (e.g., sudo $0)"
   exit 1
fi

source /etc/os-release
if [[ "${ID:-}" != "fedora" ]]; then
    echo "Error: This script is intended exclusively for Fedora Linux."
    exit 1
fi

```

* **Purpose:** Uses `set -euo pipefail` at the top of the file so the script stops immediately if any command fails. Verifies that it is executed with `root` privileges and reads `/etc/os-release` to confirm the host OS is Fedora before making system changes.

#### Block 2: Interactive Desktop Selection (`GNOME` vs. `KDE Plasma`)

```
case "$DE_CHOICE" in
    1) DE_NAME="GNOME"; DM_SERVICE="gdm.service"; DE_PKGS=( ... ) ;;
    2) DE_NAME="KDE Plasma"; DM_SERVICE="plasmalogin.service"; DE_PKGS=( ... ) ;;
esac

```

* **Purpose:** Prompts you to choose between GNOME and KDE Plasma, dynamically assigning the right display manager service (`DM_SERVICE`) and desktop-specific package array (`DE_PKGS`):

  * **GNOME (`gdm.service`):** Installs `gnome-shell`, `mutter`, `gnome-session-wayland-session`, `gdm`, `gnome-control-center`, `gnome-terminal`, `nautilus`, `gvfs` / `gvfs-fuse` (for archives and external/network mounts), `gnome-keyring-pam` (automatic keyring unlock on login), Wayland desktop portals (`xdg-desktop-portal-gnome` and `-gtk`), Adwaita themes, and `cantarell-fonts`.

  * **KDE Plasma (`plasmalogin.service`):** Tailored for **Fedora 45**, which replaces legacy SDDM with the native Wayland **Plasma Login Manager** (`plasma-login-manager`). Includes `plasma-desktop`, `plasma-workspace`, `plasma-workspace-wayland`, `kwin-wayland`, `plasma-breeze`, `plasma-systemsettings`, `polkit-kde`, `xdg-desktop-portal-kde`, `qt6-qtwayland`, `plasma-nm` (network applet), `plasma-pa` (audio applet), `kscreen` (display scaling/multi-monitor), `konsole`, `dolphin`, and `kio-extras`.

#### Block 3: System Update & Common Foundation (`COMMON_PKGS`)

```
dnf upgrade -y --refresh
dnf install -y --setopt=install_weak_deps=False dnf5-plugins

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
)

```

* **Purpose:** Updates existing base packages and installs `dnf5-plugins` without weak dependencies. The `COMMON_PKGS` array provides essential components needed by both desktop environments when `install_weak_deps=False` is active:

  * **Graphics (`mesa-dri-drivers`, `mesa-libEGL`, `mesa-libGLES`):** Explicitly installs OpenGL ES (`libGLESv2.so.2`) and EGL libraries alongside Mesa DRI drivers. Without weak dependencies enabled, `kwin_wayland` will abort (`SIGABRT`) on startup if `libGLESv2` is missing.

  * **Audio & D-Bus (`pipewire`, `wireplumber`, `dbus-broker`):** Sets up modern PipeWire audio routing and the fast D-Bus message broker.

  * **Fonts & User Directories (`xdg-user-dirs`, `google-noto-sans-fonts`, `dejavu-sans-fonts`):** Creates standard home folders (`Desktop`, `Downloads`, etc.) on first login and prevents missing-glyph boxes in the login greeter and desktop UI.

#### Block 4: Automatic Virtual Machine vs. Physical Hardware Detection

```
if systemd-detect-virt --quiet; then
    IS_VM=true
    ENV_PKGS=( spice-vdagent qemu-guest-agent )
else
    ENV_PKGS=( NetworkManager-wifi wpa_supplicant fwupd mesa-vulkan-drivers libva linux-firmware ... )
fi

```

* **Purpose:** Uses `systemd-detect-virt` to automatically adapt the installation to your target environment:

  * **Inside a Virtual Machine (QEMU/KVM, VirtualBox, VMware):** Skips heavy hardware firmware (`linux-firmware`, saving \~500 MB), battery management, and Wi-Fi stacks, and instead installs `spice-vdagent` and `qemu-guest-agent` for clipboard sharing, automatic window resizing, and clean host shutdowns.

  * **On Physical Hardware (Laptop/Desktop):** Installs Wi-Fi support (`NetworkManager-wifi`, `wpa_supplicant`), `linux-firmware`, `fwupd` (UEFI/BIOS firmware updates), Vulkan/VA-API hardware acceleration (`mesa-vulkan-drivers`, `libva`), plus desktop-specific power and Bluetooth tools (`power-profiles-daemon` + `bluez` for GNOME; `powerdevil` + `bluedevil` for KDE Plasma).

#### Block 5: Minimal Package Installation (`install_weak_deps=False`)

```
dnf install -y --setopt=install_weak_deps=False \
    "${COMMON_PKGS[@]}" \
    "${DE_PKGS[@]}" \
    "${ENV_PKGS[@]}"

```

* **Purpose:** Combines all three arrays into a single DNF5 transaction with `--setopt=install_weak_deps=False`. This prevents DNF from pulling in hundreds of "recommended" bloatware packages while guaranteeing that every hard runtime requirement explicitly listed in the arrays is installed.

#### Block 6: Service Enablement & Graphical Boot Target

```
systemctl enable "$DM_SERVICE"
systemctl enable NetworkManager.service
systemctl enable dbus-broker.service
...
systemctl set-default graphical.target

```

* **Purpose:** Enables the chosen display manager (`gdm.service` or `plasmalogin.service`), activates VM guest agents (or `bluetooth.service`, `fstrim.timer`, and `power-profiles-daemon` on bare metal), switches systemd's default target from text mode (`multi-user.target`) to `graphical.target`, and offers an immediate reboot.

## 3. Optional Post-Install Extras

### Enable RPM Fusion (Free & Nonfree)

For proprietary codecs, NVIDIA drivers, or full `ffmpeg` support, enable the RPM Fusion repositories:

```
sudo dnf install -y \
  https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
  https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

```

### Enable Flathub (Flatpak)

If you prefer managing desktop applications via Flatpak:

```
sudo dnf install -y --setopt=install_weak_deps=False flatpak
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

```

### Wi-Fi Networking Note (Bare Metal)

If you install Fedora Minimal over a wired connection or USB tethering and need Intel Wi-Fi firmware afterward, install the matching firmware package for your card (for example):

```
sudo dnf install -y iwlwifi-mvm-firmware

```

### Helpful DNF5 Commands

* `dnf group list` — List all available environment and package groups.

* `dnf group info "<group-name>"` — Inspect mandatory, default, and optional packages inside a group.

* `dnf search <keyword>` — Search repositories for a package.

* `sudo dnf remove <pkg_name> --noautoremove` — Remove a specific package without removing other dependencies.
