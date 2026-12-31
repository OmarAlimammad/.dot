#!/usr/bin/env bash
# Fresh install: packages, the dotfiles (stow), services and Hyprland plugins.
# It builds on what archinstall installs, and doesn't repeat it:
#   profile          desktop, Hyprland: hyprland, xdg-desktop-portal-hyprland (screen
#                    sharing), grim (screenshots), slurp, uwsm, qt5/6-wayland, …
#   graphics driver  all open-source: mesa, intel-media-driver, vulkan-intel, …
#   greeter          ly
#   more packages    the noto fonts (noto-fonts-emoji for the emoji menu)
#   git clone <this repo> ~/.dot && ~/.dot/install.sh
# Safe to run again: it skips what's already done.
set -euo pipefail

DOT=$(cd "$(dirname "$0")" && pwd)
cd "$DOT"

packages=(
  hyprlock hypridle hyprsunset hyprpm
  nvidia-prime nvidia-open nvidia-utils # prime-run; not in archinstall's open-source drivers
  intel-media-driver                    # video decoding on Intel (LIBVA_DRIVER_NAME in env.lua)
  quickshell awww
  ghostty tmux
  zsh starship eza zoxide fzf
  neovim npm unzip ripgrep
  upower power-profiles-daemon          # battery + power profile (bar, warning)
  pipewire-pulse wireplumber sound-theme-freedesktop pavucontrol rtkit
  iwd bluez blueman
  keyd                                  # right Alt types c (system/etc/keyd)
  brightnessctl playerctl cava
  python htop                           # the system panel
  python-gobject                        # joining a Wi-Fi network (wifi-connect.py)
  libnotify jq ffmpeg                   # ffmpeg: clipboard thumbnails, screenshot crops
  wl-clipboard cliphist wl-clip-persist
  gpu-screen-recorder                   # screen recording (quickshell Record.qml)
  cmake meson cpio pkgconf git          # hyprpm builds the plugins with these
  github-cli                            # gh auth login, then git can push
  brave-bin spotify-adblock
  libatomic                             # Spotify needs it, but its package does not say so
  yazi
  libreoffice-fresh obs-studio
  stow nwg-look
  qt6ct                                 # Qt apps: gruvbox colours, icons, font
  gruvbox-gtk-theme-git
  gruvbox-plus-icon-theme
  xcursor-simp1e-gruvbox-dark
  ttf-firacode-nerd inter-font
)

# ── paru (AUR helper) ────────────────────────────────────────────────────────
sudo pacman -S --needed --noconfirm base-devel git
if ! command -v paru >/dev/null; then
  build=$(mktemp -d)
  git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$build/paru-bin"
  (cd "$build/paru-bin" && makepkg -si --noconfirm)
  rm -rf "$build"
fi

paru -Syu --needed --noconfirm "${packages[@]}"

# archinstall's Hyprland profile brings these; they aren't used here (and dunst
# would take the notifications over whenever quickshell isn't running)
for p in kitty dolphin dunst mako wofi; do
  if pacman -Qq "$p" >/dev/null 2>&1; then
    paru -Rns --noconfirm "$p" || echo "couldn't remove $p, going on"
  fi
done

# ── dotfiles ─────────────────────────────────────────────────────────────────
folded=(ghostty hypr nvim quickshell spotify tmux yazi zsh)  # whole folders become links
files_only=(apps brave fonts gtk qt)      # only the files: these folders hold other things too

backup="$HOME/.dot-backup-$(date +%Y%m%d-%H%M%S)"
move_aside() {                       # move_aside <path under $HOME>
  local target="$HOME/$1"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    mkdir -p "$backup/$(dirname "$1")"
    mv "$target" "$backup/$1"
    echo "moved ~/$1 to $backup/"
  fi
}

# Stow refuses to replace real files, so anything in the way is moved aside
# first (e.g. the hyprland.conf Hyprland writes on its first start).
shopt -s nullglob dotglob
for pkg in "${folded[@]}"; do
  # what the package links: its top-level entries, and each one in .config
  for entry in "$pkg"/*; do
    name=${entry#"$pkg"/}
    if [ "$name" = .config ]; then
      for sub in "$entry"/*; do move_aside ".config/${sub##*/}"; done
    else
      move_aside "$name"
    fi
  done
  stow --restow "$pkg"
done
shopt -u nullglob dotglob
for pkg in "${files_only[@]}"; do
  while IFS= read -r -d '' path; do
    move_aside "${path#"$pkg"/}"
  done < <(find "$pkg" \( -type f -o -type l \) -print0)
  stow --restow --no-folding "$pkg"
done

fc-cache -f "$HOME/.local/share/fonts"

# GTK 4 / libadwaita apps only take the theme from these files (nwg-look's way)
theme=/usr/share/themes/Gruvbox-Dark/gtk-4.0
mkdir -p "$HOME/.config/gtk-4.0"
for f in assets gtk.css gtk-dark.css; do ln -sfn "$theme/$f" "$HOME/.config/gtk-4.0/$f"; done

# GTK apps that read gsettings instead of settings.ini (needs a D-Bus session)
{
  gsettings set org.gnome.desktop.interface gtk-theme 'Gruvbox-Dark'
  gsettings set org.gnome.desktop.interface icon-theme 'Gruvbox-Plus-Dark'
  gsettings set org.gnome.desktop.interface cursor-theme 'Simp1e-Gruvbox-Dark'
  gsettings set org.gnome.desktop.interface font-name 'Inter 11'
  gsettings set org.gnome.desktop.interface monospace-font-name 'FiraCode Nerd Font 11'
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
} || echo "gsettings failed (no D-Bus session?): run this script again from inside Hyprland"

# What opens what (~/.config/mimeapps.list; not in the repo: programs rewrite it)
xdg-mime default brave-browser.desktop \
  video/{mp4,mpeg,ogg,quicktime,webm,x-matroska,x-msvideo} \
  audio/{aac,flac,mp4,mpeg,ogg,wav,webm,x-wav}
xdg-mime default nvim-ghostty.desktop \
  text/{plain,markdown,x-csrc,x-chdr,x-c++src,x-c++hdr,x-python,x-lua} \
  application/{json,x-shellscript}

# zsh is the login shell (ghostty and tmux just start the login shell)
if [ "$(getent passwd "$USER" | cut -d: -f7)" != /bin/zsh ]; then chsh -s /bin/zsh; fi

# ── system settings ──────────────────────────────────────────────────────────
# Copies, not links (they belong to root): right Alt as c (keyd), the power
# button does nothing (logind), iwd's own DHCP, SysRq off. Logind, iwd and
# sysctl pick them up at the next boot, so nothing drops while this runs.
while IFS= read -r -d '' path; do
  target=${path#system}
  if [ -e "$target" ] && ! sudo cmp -s "$path" "$target"; then
    mkdir -p "$backup/$(dirname "$target")"
    sudo cat "$target" > "$backup/$target"
    echo "copied the old $target to $backup/"
  fi
  sudo install -Dm644 "$path" "$target"
done < <(find system/etc -type f -print0)

# ── services ─────────────────────────────────────────────────────────────────
# Wi-Fi (iwd), Bluetooth, power profiles, the key remap and the weekly SSD trim
sudo systemctl enable --now iwd bluetooth power-profiles-daemon keyd fstrim.timer

# ── Hyprland plugins ─────────────────────────────────────────────────────────
# Built from source by hyprpm. It asks for sudo and to trust each repo; best
# run from inside Hyprland. The config works without them, so a failure here
# doesn't stop the script.
plugin() {                           # plugin <repo url> <plugin name>
  local repo=${1##*/} have
  repo=${repo%.git}
  # already there: hyprpm would refuse it, and one you disabled stays disabled
  have=$(hyprpm list 2>/dev/null) || true
  if [[ $have == *"Repository $repo "* ]]; then echo "$repo is already installed"; return; fi
  if ! { hyprpm add "$1" && hyprpm enable "$2"; }; then
    echo "$repo failed: run this script again from inside Hyprland"
  fi
}
if hyprpm update; then
  # the old overview (SUPER + SHIFT + Z)
  plugin https://github.com/yayuuu/hyprland-scroll-overview.git scrolloverview
  # SUPER + CTRL + wheel: screen zoom
  plugin https://github.com/aastrand/hyprland-macos-zoom.git macos-zoom
else
  echo "hyprpm update failed, no plugins: run this script again from inside Hyprland"
fi

curl -fsSL https://claude.ai/install.sh | bash
