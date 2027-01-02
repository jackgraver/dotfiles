# Sourced by ~/.bashrc through ~/.bashrc.d. Each tool is skipped if it isn't installed.
[[ $- == *i* ]] || return 0

HISTSIZE=50000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize globstar

if command -v nvim >/dev/null; then
    export EDITOR=nvim VISUAL=nvim
fi

if command -v eza >/dev/null; then
    export EZA_COLORS="ex=35:di=37;1:uu=90:gu=90:da=90:ur=90:uw=90:ux=90:ue=90:gr=90:gw=90:gx=90:tr=90:tw=90:tx=90:sn=37:sb=90"
    alias ls='eza --group-directories-first --icons=auto'
    alias ll='ls -l --git'
    alias la='ll -a'
    alias lt='ls --tree --level=2'
fi

if command -v fzf >/dev/null; then
    export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border=rounded --info=inline-right \
--color=bg+:#242321,fg:#a3a19a,fg+:#e6e3dc,hl:#eeaee0,hl+:#eeaee0,prompt:#eeaee0,pointer:#eeaee0,marker:#eeaee0,info:#7a7871,border:#3d3c3a,header:#7a7871"
    if command -v fd >/dev/null; then
        export FZF_DEFAULT_COMMAND="fd --hidden --exclude .git"
        export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
        export FZF_ALT_C_COMMAND="$FZF_DEFAULT_COMMAND --type d"
    fi
    # Ctrl+R history, Ctrl+T files, Alt+C folders
    eval "$(fzf --bash)"
fi

# Bound here rather than in foot, so nvim and other programs still get the real Ctrl+V
if command -v wl-paste >/dev/null; then
    paste_at_prompt() {
        local text
        text=$(wl-paste --no-newline --type text 2>/dev/null) || return
        text=${text//$'\r'/}
        READLINE_LINE=${READLINE_LINE:0:READLINE_POINT}$text${READLINE_LINE:READLINE_POINT}
        READLINE_POINT=$((READLINE_POINT + ${#text}))
    }
    # Otherwise readline takes Ctrl+V back at every prompt
    bind 'set bind-tty-special-chars off'
    bind -x '"\C-v": paste_at_prompt'
fi

if command -v zoxide >/dev/null; then
    eval "$(zoxide init bash)"
fi

# Only in a shell foot opened itself, not in nested shells or over SSH
if [[ $(cat /proc/$PPID/comm 2>/dev/null) == foot ]] && command -v fastfetch >/dev/null; then
    fastfetch
fi
