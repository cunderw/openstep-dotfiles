# ~/.bashrc: interactive bash reads this file.
case ":$PATH:" in *:/usr/local/bin:*) ;; *) PATH=/usr/local/bin:/usr/local/sbin:$PATH ;; esac
export PATH

# Prompt: [exit code if not 0] user@host:dir (time)
#         $
# Colours need an ANSI terminal (StepTTY, ssh, telnet from the Mac). Terminal.app shows plain text.
__prompt() {
  local s=$?
  local r='\[\e[0m\]' red='\[\e[1;31m\]' grn='\[\e[1;32m\]' blu='\[\e[1;34m\]' dim='\[\e[2m\]'
  local u=$grn; [ "$EUID" = 0 ] && u=$red
  local e=; [ $s != 0 ] && e="${red}[$s]${r} "
  PS1="\n${e}${u}\u@\h${r}:${blu}\w${r} ${dim}\t${r}\n\\$ "
}
case "$TERM" in
  xterm*|vt100*|vt220*|ansi|screen*|linux) PROMPT_COMMAND=__prompt ;;
  *) PS1='\u@\h:\w\$ ' ;;
esac
