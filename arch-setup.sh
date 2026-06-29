#!/bin/bash
# =============================================================
#  Arch Linux Post-Chroot Setup Script
#  Selesaikan instalasi + install Hyprland & kebutuhan lengkap
#  Jalankan di dalam chroot: bash arch-setup.sh
# =============================================================

set -e  # stop jika ada error

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()    { echo -e "${CYAN}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# =============================================================
# 1. KONFIGURASI — ubah sesuai kebutuhan kamu
# =============================================================
HOSTNAME="archpc"
USERNAME="user"
TIMEZONE="Asia/Jakarta"       # WIB | Asia/Makassar = WITA | Asia/Jayapura = WIT
LOCALE="en_US.UTF-8"
KEYMAP="us"
EFI_PARTITION="/dev/sda1"     # partisi EFI kamu
INSTALL_PARU=true             # AUR helper

echo -e "${CYAN}"
echo "  ╔══════════════════════════════════════════╗"
echo "  ║   Arch Linux Setup — Hyprland Edition   ║"
echo "  ╚══════════════════════════════════════════╝"
echo -e "${NC}"

# =============================================================
# 2. TIMEZONE & HARDWARE CLOCK
# =============================================================
info "Mengatur timezone: $TIMEZONE"
ln -sf /usr/share/zoneinfo/$TIMEZONE /etc/localtime
hwclock --systohc
success "Timezone diatur"

# =============================================================
# 3. LOCALE
# =============================================================
info "Mengatur locale"
sed -i "s/#${LOCALE}/${LOCALE}/" /etc/locale.gen
locale-gen
echo "LANG=${LOCALE}" > /etc/locale.conf
echo "KEYMAP=${KEYMAP}" > /etc/vconsole.conf
success "Locale diatur"

# =============================================================
# 4. HOSTNAME
# =============================================================
info "Mengatur hostname: $HOSTNAME"
echo "$HOSTNAME" > /etc/hostname
cat > /etc/hosts <<EOF
127.0.0.1   localhost
::1         localhost
127.0.1.1   ${HOSTNAME}.localdomain ${HOSTNAME}
EOF
success "Hostname diatur"

# =============================================================
# 5. PASSWORD ROOT
# =============================================================
info "Set password untuk root:"
passwd root

# =============================================================
# 6. BUAT USER
# =============================================================
info "Membuat user: $USERNAME"
useradd -m -G wheel,audio,video,input,storage,network -s /bin/bash "$USERNAME"
info "Set password untuk user $USERNAME:"
passwd "$USERNAME"

# Aktifkan sudo untuk group wheel
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers
success "User $USERNAME dibuat"

# =============================================================
# 7. UPDATE PACMAN & INSTALL PAKET DASAR
# =============================================================
info "Update pacman & install kebutuhan dasar"

pacman -Syu --noconfirm

PKGS_BASE=(
    # System
    base-devel linux-headers dkms
    networkmanager network-manager-applet
    openssh git curl wget unzip zip p7zip
    man-db man-pages
    bash-completion
    reflector
    # Audio (PipeWire)
    pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber
    pavucontrol
    # Font
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-cjk noto-fonts-emoji
    ttf-liberation ttf-dejavu
    # File system tools
    ntfs-3g dosfstools exfatprogs e2fsprogs
    # Utilitas
    htop btop neofetch fastfetch
    vim nano
    # Bluetooth
    bluez bluez-utils
    # GPU (uncomment sesuai GPU kamu)
    # mesa vulkan-radeon libva-mesa-driver         # AMD
    # mesa vulkan-intel intel-media-driver         # Intel
    # nvidia nvidia-utils nvidia-settings          # NVIDIA (proprietary)
)

pacman -S --noconfirm "${PKGS_BASE[@]}"
success "Paket dasar terinstall"

# =============================================================
# 8. AKTIFKAN SERVICES
# =============================================================
info "Mengaktifkan services"
systemctl enable NetworkManager
systemctl enable bluetooth
systemctl enable sshd
success "Services diaktifkan"

# =============================================================
# 9. BOOTLOADER — GRUB (UEFI)
# =============================================================
info "Install GRUB bootloader"
pacman -S --noconfirm grub efibootmgr os-prober
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg
success "GRUB terinstall"

# =============================================================
# 10. INSTALL HYPRLAND & EKOSISTEM
# =============================================================
info "Install Hyprland & komponen Wayland"

PKGS_HYPRLAND=(
    # Hyprland core
    hyprland
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk

    # Display & session
    wayland wayland-utils
    qt5-wayland qt6-wayland
    polkit-kde-agent

    # Status bar
    waybar

    # Launcher
    rofi-wayland

    # Terminal
    kitty

    # Notifikasi
    dunst libnotify

    # Wallpaper
    hyprpaper

    # Screenshot
    grim slurp swappy

    # Screen lock
    swaylock swayidle

    # Clipboard
    wl-clipboard cliphist

    # File manager
    thunar thunar-archive-plugin thunar-volman
    gvfs gvfs-mtp
    file-roller

    # App lainnya
    firefox
    nautilus
    imv   # image viewer

    # Brightness & media keys
    brightnessctl
    playerctl
    pamixer

    # Theme & icon
    gtk3 gtk4
    papirus-icon-theme
    qt5ct qt6ct

    # XWayland (kompatibilitas app X11)
    xorg-xwayland
)

pacman -S --noconfirm "${PKGS_HYPRLAND[@]}"
success "Hyprland & ekosistem terinstall"

# =============================================================
# 11. BUAT KONFIGURASI HYPRLAND AWAL
# =============================================================
info "Membuat konfigurasi Hyprland awal untuk user $USERNAME"

HYPR_DIR="/home/$USERNAME/.config/hypr"
mkdir -p "$HYPR_DIR"

cat > "$HYPR_DIR/hyprland.conf" <<'HYPRCONF'
# ==============================================
#   Hyprland Config — Minimal Starter
# ==============================================

# Monitor (ubah sesuai setup kamu)
monitor=,preferred,auto,1

# Autostart
exec-once = waybar
exec-once = hyprpaper
exec-once = dunst
exec-once = /usr/lib/polkit-kde-authentication-agent-1
exec-once = wl-paste --type text --watch cliphist store
exec-once = wl-paste --type image --watch cliphist store

# Env vars
env = XCURSOR_SIZE,24
env = QT_QPA_PLATFORMTHEME,qt6ct

# Input
input {
    kb_layout = us
    follow_mouse = 1
    touchpad {
        natural_scroll = true
    }
}

# General
general {
    gaps_in = 5
    gaps_out = 10
    border_size = 2
    col.active_border = rgba(7aa2f7ee) rgba(c0caf5ee) 45deg
    col.inactive_border = rgba(595959aa)
    layout = dwindle
}

# Decoration
decoration {
    rounding = 10
    blur {
        enabled = true
        size = 6
        passes = 2
    }
    drop_shadow = true
    shadow_range = 10
    shadow_render_power = 3
    col.shadow = rgba(1a1a1aee)
}

# Animation
animations {
    enabled = true
    bezier = myBezier, 0.05, 0.9, 0.1, 1.05
    animation = windows, 1, 7, myBezier
    animation = windowsOut, 1, 7, default, popin 80%
    animation = border, 1, 10, default
    animation = fade, 1, 7, default
    animation = workspaces, 1, 6, default
}

# Layout
dwindle {
    pseudotile = true
    preserve_split = true
}

# Misc
misc {
    force_default_wallpaper = 0
}

# ==============================================
# KEYBINDS — Super = Windows/Meta key
# ==============================================
$mod = SUPER
$terminal = kitty
$fileManager = thunar
$launcher = rofi -show drun

bind = $mod, Return, exec, $terminal
bind = $mod, E, exec, $fileManager
bind = $mod, Space, exec, $launcher
bind = $mod, Q, killactive
bind = $mod SHIFT, Q, exit
bind = $mod, F, fullscreen
bind = $mod SHIFT, F, togglefloating
bind = $mod, P, pseudo

# Pindah fokus
bind = $mod, H, movefocus, l
bind = $mod, L, movefocus, r
bind = $mod, K, movefocus, u
bind = $mod, J, movefocus, d

# Pindah window
bind = $mod SHIFT, H, movewindow, l
bind = $mod SHIFT, L, movewindow, r
bind = $mod SHIFT, K, movewindow, u
bind = $mod SHIFT, J, movewindow, d

# Resize
binde = $mod CTRL, H, resizeactive, -40 0
binde = $mod CTRL, L, resizeactive, 40 0
binde = $mod CTRL, K, resizeactive, 0 -40
binde = $mod CTRL, J, resizeactive, 0 40

# Workspace 1-9
bind = $mod, 1, workspace, 1
bind = $mod, 2, workspace, 2
bind = $mod, 3, workspace, 3
bind = $mod, 4, workspace, 4
bind = $mod, 5, workspace, 5
bind = $mod SHIFT, 1, movetoworkspace, 1
bind = $mod SHIFT, 2, movetoworkspace, 2
bind = $mod SHIFT, 3, movetoworkspace, 3
bind = $mod SHIFT, 4, movetoworkspace, 4
bind = $mod SHIFT, 5, movetoworkspace, 5

# Screenshot
bind = , Print, exec, grim ~/Pictures/screenshot-$(date +%s).png
bind = SHIFT, Print, exec, grim -g "$(slurp)" ~/Pictures/screenshot-$(date +%s).png

# Volume & brightness
bind = , XF86AudioRaiseVolume, exec, pamixer -i 5
bind = , XF86AudioLowerVolume, exec, pamixer -d 5
bind = , XF86AudioMute, exec, pamixer -t
bind = , XF86MonBrightnessUp, exec, brightnessctl set 10%+
bind = , XF86MonBrightnessDown, exec, brightnessctl set 10%-

# Screen lock
bind = $mod, Backspace, exec, swaylock -f -c 000000

# Scroll antar workspace
bind = $mod, mouse_down, workspace, e+1
bind = $mod, mouse_up, workspace, e-1

# Drag & resize window dengan mouse
bindm = $mod, mouse:272, movewindow
bindm = $mod, mouse:273, resizewindow
HYPRCONF

# Buat folder Pictures untuk screenshot
mkdir -p "/home/$USERNAME/Pictures"

# Fix ownership
chown -R "$USERNAME:$USERNAME" "/home/$USERNAME/.config"
chown -R "$USERNAME:$USERNAME" "/home/$USERNAME/Pictures"

success "Konfigurasi Hyprland dibuat di $HYPR_DIR"

# =============================================================
# 12. INSTALL PARU (AUR Helper) — sebagai user
# =============================================================
if [ "$INSTALL_PARU" = true ]; then
    info "Install paru (AUR helper)"
    # Script ini akan dijalankan nanti oleh user setelah reboot
    cat > "/home/$USERNAME/install-paru.sh" <<'PARUSCRIPT'
#!/bin/bash
cd /tmp
git clone https://aur.archlinux.org/paru.git
cd paru
makepkg -si --noconfirm
cd ~
rm -rf /tmp/paru
echo "paru terinstall! Coba: paru -S hyprlock hypridle"
PARUSCRIPT
    chmod +x "/home/$USERNAME/install-paru.sh"
    chown "$USERNAME:$USERNAME" "/home/$USERNAME/install-paru.sh"
    warn "Paru harus diinstall sebagai user biasa (bukan root)."
    warn "Setelah reboot, login sebagai $USERNAME dan jalankan: bash ~/install-paru.sh"
fi

# =============================================================
# SELESAI
# =============================================================
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              INSTALASI SELESAI!                  ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${CYAN}Langkah selanjutnya:${NC}"
echo -e "  1. Keluar chroot  : ${YELLOW}exit${NC}"
echo -e "  2. Unmount        : ${YELLOW}umount -R /mnt${NC}"
echo -e "  3. Reboot         : ${YELLOW}reboot${NC}"
echo -e "  4. Login sebagai  : ${YELLOW}$USERNAME${NC}"
echo -e "  5. Install paru   : ${YELLOW}bash ~/install-paru.sh${NC}"
echo -e "  6. Start Hyprland : ${YELLOW}Hyprland${NC}  (ketik di TTY)"
echo ""
echo -e "  ${CYAN}Keybind penting:${NC}"
echo -e "  Super + Enter   → Terminal (kitty)"
echo -e "  Super + Space   → Launcher (rofi)"
echo -e "  Super + Q       → Tutup window"
echo -e "  Super + 1-5     → Ganti workspace"
echo -e "  Print           → Screenshot"
echo ""
warn "Jangan lupa uncomment driver GPU di bagian PKGS_BASE sesuai hardware kamu!"
warn "GPU AMD/Intel/NVIDIA masing-masing punya paket berbeda."
