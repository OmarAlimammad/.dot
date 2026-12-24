eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

export EDITOR="nvim"
export PATH="$HOME/.local/bin:$PATH"

# History: saved to disk, shared between open terminals, no duplicates.
# (Without HISTFILE/SAVEHIST zsh forgets everything when the shell closes.)
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks extended_history

# Completion: arrow/tab through a menu, case-insensitive
autoload -Uz compinit && compinit -d ~/.cache/zcompdump
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# fzf in gruvbox: Ctrl-R history, Ctrl-T files, Alt-C cd
export FZF_DEFAULT_OPTS="--layout=reverse --border=sharp --height=40% \
  --color=bg:#282828,bg+:#3c3836,fg:#ebdbb2,fg+:#ebdbb2,hl:#d79921,hl+:#fabd2f \
  --color=info:#8ec07c,prompt:#689d6a,pointer:#fabd2f,marker:#fabd2f,spinner:#8ec07c,header:#928374,border:#504945"
source <(fzf --zsh)

alias minecraft="prime-run freesmlauncher & disown"
alias ls="eza --icons -la"
alias set-wallpaper="~/.config/hypr/scripts/set-wallpaper.sh"

# Keep last: highlighting must wrap the widgets defined above
source ~/.zsh/fsh/fast-syntax-highlighting.plugin.zsh   # a copy, in the dotfiles
