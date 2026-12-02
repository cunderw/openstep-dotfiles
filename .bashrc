# ~/.bashrc: interactive bash reads this file.
case ":$PATH:" in *:/usr/local/bin:*) ;; *) PATH=/usr/local/bin:/usr/local/sbin:$PATH ;; esac
export PATH

# The rest is for interactive shells only (ssh and scp commands must print nothing).
case $- in *i*) ;; *) return ;; esac

# History: 10000 lines, no duplicates, no lines that start with a space.
# "history -a" in PROMPT_COMMAND writes each command at once, so parallel shells share history.
HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth
shopt -s histappend checkwinsize cmdhist

# GNU tools: use them when /usr/local/bin has them. Fall back to the OPENSTEP tools.
# Each test reads the first line of "--version". The OPENSTEP ls and grep print no GNU line.
# coreutils 5.0 prints "ls (coreutils) 5.0", without the word GNU.
case "`ls --version /dev/null 2>&1 | sed 1q`" in
  *GNU*|*coreutils*)
    alias ls='ls --color=auto'
    # dircolors 5.0 does not know TERM=xterm-256color and gives an empty LS_COLORS.
    # In that case, use the xterm colour set.
    if type dircolors >/dev/null 2>&1; then
      __dc=`dircolors -b`
      case $__dc in *"LS_COLORS='';"*) __dc=`TERM=xterm dircolors -b` ;; esac
      eval "$__dc"
      unset __dc
    fi ;;
  *) alias ls='ls -F' ;;
esac
case "`grep --version </dev/null 2>&1 | sed 1q`" in
  *GNU*) alias grep='grep --color=auto' ;;
esac
# The GNU tar package installs as gnutar. The OPENSTEP /bin/tar stays for scripts.
type gnutar >/dev/null 2>&1 && alias tar=gnutar
alias ll='ls -l'
alias la='ls -A'
alias ..='cd ..'
alias ...='cd ../..'

# Git branch for the prompt. __gitbranch reads .git/HEAD in each directory up to /.
# It never starts git, because a process start is slow in the guest.
# Without git in PATH the prompt shows no branch.
__have_git=
type git >/dev/null 2>&1 && __have_git=1
__gitbranch() {
  __gbs=
  local d=$PWD g h l
  while [ -n "$d" ]; do
    g=$d/.git
    if [ -d "$g" ]; then
      h=$g/HEAD
    elif [ -f "$g" ]; then
      # A worktree or a submodule: the file says "gitdir: PATH".
      read -r l < "$g" 2>/dev/null
      h=${l#gitdir: }
      case $h in /*) ;; *) h=$d/$h ;; esac
      h=$h/HEAD
    else
      d=${d%/*}
      continue
    fi
    if read -r l < "$h" 2>/dev/null; then
      case $l in
        "ref: refs/heads/"*) __gbs=" (${l#ref: refs/heads/})" ;;
        *) __gbs=" (${l:0:7})" ;;
      esac
    fi
    return
  done
}

# Prompt: [exit code if not 0] user@host:dir (git branch) time
#         $
# Colours need an ANSI terminal (StepTTY, ssh, telnet from the Mac). Terminal.app shows plain text.
# PS1 holds ${__gbs} as text. Bash expands it at each prompt, so a branch name cannot run code.
__prompt() {
  local s=$?
  __gbs=
  [ -n "$__have_git" ] && __gitbranch
  case "$TERM" in
    xterm*|vt100*|vt220*|ansi|screen*|linux)
      local r='\[\e[0m\]' red='\[\e[1;31m\]' grn='\[\e[1;32m\]' blu='\[\e[1;34m\]' dim='\[\e[2m\]' ylw='\[\e[33m\]'
      local u=$grn; [ "$EUID" = 0 ] && u=$red
      local e=; [ $s != 0 ] && e="${red}[$s]${r} "
      PS1="\n${e}${u}\u@\h${r}:${blu}\w${r}${ylw}\${__gbs}${r} ${dim}\t${r}\n\\$ " ;;
    *) PS1='\u@\h:\w${__gbs}\$ ' ;;
  esac
}
PROMPT_COMMAND='__prompt; history -a'

# bash-completion 1.3, the last release for bash 3.2. The fetch script (tools/fetch-bash-completion.sh)
# puts it in /usr/local/share/bash-completion. Without that directory, this part does nothing.
__bc=/usr/local/share/bash-completion
if [ -z "$BASH_COMPLETION" ] && [ -r $__bc/bash_completion ]; then
  # bash_completion calls "uname -s". OPENSTEP has no uname, so a temporary function answers.
  # OPENSTEP has a BSD userland, so it answers Darwin.
  type uname >/dev/null 2>&1 || uname() { echo Darwin; }
  BASH_COMPLETION=$__bc/bash_completion
  BASH_COMPLETION_DIR=$__bc/completions
  BASH_COMPLETION_COMPAT_DIR=$BASH_COMPLETION_DIR
  . $BASH_COMPLETION
  unset -f uname
fi
unset __bc

# bash-completion 1.3 has no git completion. Git ships its own file. Load it when git is present.
if [ -n "$__have_git" ]; then
  for __gc in /usr/local/share/git-core/contrib/completion/git-completion.bash \
              /usr/local/share/bash-completion/git-completion.bash; do
    if [ -r $__gc ]; then . $__gc; break; fi
  done
  unset __gc
fi

# Your own additions.
if [ -f ~/.bashrc.local ]; then . ~/.bashrc.local; fi
