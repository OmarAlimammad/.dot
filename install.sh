#!/bin/bash

packages=(
  nvidia-prime nvidia-open nvidia-utils
  ghostty tmux
  zsh starship eza zoxide
  nvim npm unzip ripgrep
  hyprland xdg-desktop-portal-hyprland
  waybar awww mako
  playerctl jq wl-clipboard libnotify
  bluez blueman
  brightnessctl
  pavucontrol
  rofi rofi-emoji cliphist
  hyprlock hypridle hyprshot hyprsunset
  brave-bin
  vesktop-bin
  yazi fzf
  libreoffice-fresh
  stow nwg-look
  gruvbox-gtk-theme-git
  gruvbox-plus-icon-theme
  xcursor-simp1e-gruvbox-dark
  ttf-firacode-nerd inter-font
)

paru -Syu --needed --noconfirm "${packages[@]}"

stow ghostty hypr mako nvim rofi tmux waybar yazi zsh

curl -s "https://raw.githubusercontent.com/shvedes/discord-gruvbox/refs/heads/main/install.sh" | bash
