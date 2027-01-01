fish_add_path -gP ~/.local/bin
set -gx BUN_INSTALL ~/.bun
fish_add_path -gP $BUN_INSTALL/bin

# the rest is for a terminal; ringo-colors runs fish -c to set the colours
status is-interactive; or return

# colours: pywal16's colors.fish, set as universal variables by ringo-colors on each change, so every open fish
# takes them at once

function fish_greeting
    echo
    set -l current_time (date +"%-I:%M%P")
    set -l uptime_text (uptime -p | string replace -r '^up ' '')
    set -l kernel (uname -r)

    set_color -b black
    printf " "

    set_color brblack
    printf "it's  "
    set_color blue
    printf "%s  " $current_time
    set_color green
    printf "%s  " "$uptime_text"
    set_color magenta
    printf "%s " $kernel

    set_color normal
    echo
end

function fish_prompt
    echo

    set -l shell_path /bin/fish
    set -l user_name "$USER"
    set -l cwd (prompt_pwd)

    set_color -b black brwhite
    printf " %s " $shell_path

    set_color -b brblack brwhite
    printf " %s " $user_name

    set_color -b blue black
    printf " %s " $cwd

    set_color normal
    set_color blue
    printf " ❯ "

    set_color normal
end

if type -q bat
    set -gx MANROFFOPT -c
    set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
end

# conf.d/done.fish notifies when a command this long (ms) ends
set -g __done_min_cmd_duration 10000
set -g __done_notification_urgency_level low

# Functions needed for !! and !$ https://github.com/oh-my-fish/plugin-bang-bang
function __history_previous_command
    switch (commandline -t)
        case "!"
            commandline -t $history[1]
            commandline -f repaint
        case "*"
            commandline -i !
    end
end

function __history_previous_command_arguments
    switch (commandline -t)
        case "!"
            commandline -t ""
            commandline -f history-token-search-backward
        case "*"
            commandline -i '$'
    end
end
bind ! __history_previous_command
bind '$' __history_previous_command_arguments

# short commands: they expand as you type a space or Enter, so the real one shows before it runs
abbr -a i yay -S
abbr -a r yay -Rns
abbr -a s yay -Ss
abbr -a u yay -Syu
abbr -a cl yay -Yc
abbr -a gcl git clone
abbr -a v nvim
abbr -a ... cd ../..
abbr -a .... cd ../../..
abbr -a ..... cd ../../../..
abbr -a ...... cd ../../../../..
abbr -a history 'history --show-time="%F %T "'
abbr -a tarnow tar -acf
abbr -a untar tar -xvf
abbr -a jctl journalctl -p 3 -xb

if type -q eza
    alias ls='eza -al --color=always --group-directories-first --icons'
    alias la='eza -a --color=always --group-directories-first --icons'
    alias ll='eza -l --color=always --group-directories-first --icons'
    alias lt='eza -aT --color=always --group-directories-first --icons'
    alias l.="eza -a | grep -e '^\.'"
end

function backup --argument filename
    cp $filename $filename.bak
end

# copy DIR1 DIR2
function copy
    if test (count $argv) = 2; and test -d "$argv[1]"
        command cp -r (string trim -r -c / -- $argv[1]) $argv[2]
    else
        command cp $argv
    end
end

alias wget='wget -c'
alias dir='dir --color=auto'
alias vdir='vdir --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias psmem='ps auxf | sort -nr -k 4'
alias psmem10='ps auxf | sort -nr -k 4 | head -10'
alias hw='hwinfo --short'

# packages
alias update='sudo pacman -Syu'
alias cleanup='sudo pacman -Rns (pacman -Qtdq)' # orphans
alias fixpacman='sudo rm /var/lib/pacman/db.lck'
alias big="expac -H M '%m\t%n' | sort -h | nl" # by size
alias rip="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl" # the last installed
alias gitpkg='pacman -Q | grep -i "\-git" | wc -l'
alias grubup='sudo grub-mkconfig -o /boot/grub/grub.cfg'
type -q cachyos-rate-mirrors; and alias mirror='sudo cachyos-rate-mirrors'
# runs a script from the internet: read it first
alias sudachi='bash -c "$(curl -sL https://raw.githubusercontent.com/KabosuNeko/sudachi/main/sudachi.sh)"'

# 2: no agent answers; openssh's user socket has a fixed address, so every login finds the same one
ssh-add -l >/dev/null 2>&1
if test $status -eq 2
    set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket
    systemctl --user start ssh-agent.socket
end

ssh-add -l >/dev/null 2>&1
or ssh-add ~/.ssh/id_ed25519 >/dev/null 2>&1
