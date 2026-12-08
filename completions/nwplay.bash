# bash completion for nwplay
_nwplay_names() {  # $1 = Servers | Profiles | Aliases
  nwplay -l 2>/dev/null | awk -v sec="$1" '
    /^[A-Za-z]/ { cur = ($1 == sec ":" || index($0, sec " (") == 1) ? 1 : 0; next }
    cur && NF { print $1 }'
}

_nwplay() {
  local cur=${COMP_WORDS[COMP_CWORD]} prev=${COMP_WORDS[COMP_CWORD-1]}
  case $prev in
    -s|--server)
      mapfile -t COMPREPLY < <(compgen -W "$(_nwplay_names Servers)" -- "$cur"); return ;;
    -u|--user|--dm-user)
      # support comma lists: complete the part after the last comma
      local head="" tail=$cur
      if [[ $prev != --dm-user && $cur == *,* ]]; then head=${cur%,*},; tail=${cur##*,}; fi
      local w; mapfile -t COMPREPLY < <(compgen -W "$(_nwplay_names Profiles; _nwplay_names Aliases)" -- "$tail")
      for w in "${!COMPREPLY[@]}"; do COMPREPLY[w]=$head${COMPREPLY[w]}; done
      return ;;
  esac
  mapfile -t COMPREPLY < <(compgen -W "-s --server -u --user --all --dm-user -n --dry-run -f --force --wait -l --list -V --version -h --help" -- "$cur")
}
complete -F _nwplay nwplay
