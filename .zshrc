# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="fox"

plugins=(
    git
    archlinux
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# Check archlinux plugin commands here
# https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/archlinux

# Display Pokemon-colorscripts
# Project page: https://gitlab.com/phoneybadger/pokemon-colorscripts#on-other-distros-and-macos
#pokemon-colorscripts --no-title -s -r #without fastfetch
#pokemon-colorscripts --no-title -s -r | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 10 --logo-width 5 --logo -

# fastfetch - purple Arch logo to match terminal theme
# fastfetch -c $HOME/.config/fastfetch/config-purple.jsonc

# Set-up icons for files/directories in terminal using lsd
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias lla='ls -la'
alias lt='ls --tree'

# Set-up FZF key bindings (CTRL R for fuzzy history finder)
source <(fzf --zsh)

HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory

# opencode
export PATH=/home/seba/.opencode/bin:$PATH
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24
export HYPRCURSOR_THEME=Adwaita
export HYPRCURSOR_SIZE=24


export PATH="$HOME/.local/bin:$PATH"

# OpenFOAM 14 (commented out to keep non-OpenFOAM shells light; use `openfoam <command>`)
# If you want it in every shell, uncomment:
# [ -f "$HOME/OpenFOAM/OpenFOAM-v2512/etc/bashrc" ] && source "$HOME/OpenFOAM/OpenFOAM-v2512/etc/bashrc" >/dev/null 2>&1


# Added by Antigravity CLI installer
export PATH="/home/seba/.local/bin:$PATH"
