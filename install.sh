#!/bin/bash

packages=(
  nvidia-prime nvidia-open nvidia-utils
  ghostty tmux
  zsh starship eza zoxide
  nvim npm unzip ripgrep
  quickshell waybar awww mako
  upower power-profiles-daemon         # battery + power profile (bar, warning)
  pipewire-pulse wireplumber pavucontrol
  iwd bluez blueman
  brightnessctl playerctl cava
  libnotify jq
  wl-clipboard cliphist
  rofi rofi-emoji                      # rofi: fallback menus; rofi-emoji: the emoji list
  hyprlock hypridle hyprshot hyprsunset
  hyprpm cmake meson cpio pkgconf git
  brave-bin spotify-adblock
  vesktop-bin
  yazi fzf
  libreoffice-fresh
  stow nwg-look
  gruvbox-gtk-theme-git
  gruvbox-plus-icon-theme
  xcursor-simp1e-gruvbox-dark
  ttf-firacode-nerd inter-font
)

cd paru
makepkg -si
cd ..

paru -Syu --needed --noconfirm "${packages[@]}"

stow ghostty hypr mako nvim quickshell rofi tmux waybar yazi zsh

# Wi-Fi (iwd), Bluetooth and power profiles run as services
sudo systemctl enable --now iwd bluetooth power-profiles-daemon

# Hyprland plugins, built from source by hyprpm. It asks for sudo and to trust
# each repo; best run from inside Hyprland. The config works without them.
hyprpm update
hyprpm add https://github.com/yayuuu/hyprland-scroll-overview.git
hyprpm add https://github.com/aastrand/hyprland-macos-zoom.git
hyprpm add https://github.com/gfhdhytghd/hypr-edgehover
hyprpm enable scrolloverview   # SUPER + Z overview
hyprpm enable macos-zoom       # SUPER + back button + wheel: screen zoom
hyprpm enable hypr-edgehover

sudo cp FiraCodeNerdFont-BoldItalic.ttf /usr/share/fonts/
sudo cp FiraCodeNerdFont-Italic.ttf     /usr/share/fonts/

paru -Rns kitty dolphin

curl -fsSL https://claude.ai/install.sh | bash
curl -s "https://raw.githubusercontent.com/shvedes/discord-gruvbox/refs/heads/main/install.sh" | bash
