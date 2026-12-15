#!/usr/bin/env bash
# shellcheck source=/dev/null disable=SC2086
#=============================================================================
#     FileName : ffunc.sh
#       Author : marslo
#      Created : 2023-12-28 12:23:43
#   LastChange : 2026-12-14 20:31:09
#  Description : [f]zf [func]tion
#=============================================================================

# shellcheck disable=SC2155
declare HERE="$( cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P )"
# @credit: https://github.com/ppo/bash-colors
# @usage:  or copy & paste the `c()` function from:
#          https://github.com/ppo/bash-colors/blob/master/bash-colors.sh#L3
# shellcheck disable=SC2015
test -f "${HERE}/bash-colors.sh" && source "${HERE}/bash-colors.sh" || { c() { :; }; }

# /**************************************************************
#  ___        ___
#  / __)      / __)
# | |__ _____| |__
# |  __|___  )  __)
# | |   / __/| |
# |_|  (_____)_|
#
# **************************************************************/

# usage: eval "$( _load_fzf_context )"
#        ... | fzf "${fzfopt[@]}"
function _load_fzf_context() {
  local previewCmd="${HOME}/.marslo/bin/fzf-preview.sh {}"
  local -a fzfopt=( --exit-0
                    --height 50%
                    --multi --cycle
                    --layout=reverse
                    --no-border --no-input-border
                    --ansi
                    --keep-right
                    --preview "${previewCmd}"
                    --preview-window 'right,60%,nowrap,rounded,+0'
                    --bind 'ctrl-\:toggle-preview'
                    --bind 'ctrl-o:execute(bat {} > /dev/tty)'
                    --bind "${FZF_FOCUS_OFFSET}"
                  )

  typeset -p fzfopt
}

# usage: eval "$( _load_fd_context "$@" [ -r ignores ] [ -f|--file ] [ -d|--dir ] )"
#        fd . "${fdopt[@]}" | ...
function _load_fd_context() {
  local -a args=()
  local -a fdopt=()

  while test -n "$1"; do
    case "$1" in
      -r | --ignore ) shift;
                      if [[ -n "${1:-}" ]]; then
                        local -n _ref="$1"; shift ;
                        fdopt+=( --ignore-file "$HOME/.fdignore" )
                        for pattern in "${_ref[@]}"; do
                          fdopt+=( --exclude "${pattern}" )
                        done ;
                      fi    ;;
      -f | --file   ) fdopt+=( --type f ) ; shift ;;
      -d | --dir    ) fdopt+=( --type d ) ; shift ;;
      *             ) args+=( "$1" ); shift ;;
    esac
  done

  if [[ ! " ${fdopt[*]} ${args[*]} " =~ [[:space:]](--type[[:space:]=]|-t[[:space:]=a-zA-Z]) ]]; then
    fdopt+=( --type f )
  fi
  # --ignore-file "$HOME/.fdignore"
  fdopt+=( --hidden --follow --exclude .git --exclude node_modules )

  set -- "${args[@]}"
  [[ 0 -eq "$#" || ( -d "${1:-}" && ( "." == "$1" || "$1" == ./* ) ) ]] && fdopt+=( --strip-cwd-prefix )
  [[ "${HOME}" == "$PWD" || ( -d "${1:-}" && "${HOME}" == "$(realpath "${1:-}")" ) ]] && fdopt+=( --max-depth 3 )

  isWSL || fdopt+=( --exec-batch ls -td1 )
  typeset -p fdopt
}

# usage: ... | _tildePath | fzf "${fzfopt[@]}" "${tildeopt[@]}"
# prepend the `~/` form of each path as a display column: "<~/path>\t<full path>"
function _tildePath() {
  awk -v home="${HOME}/" '{ d = $0; if ( 1 == index(d, home) ) d = "~/" substr(d, length(home) + 1); print d "\t" $0 }'
}

# usage: eval "$( _load_tilde_context )"
#        ... | _tildePath | fzf "${fzfopt[@]}" "${tildeopt[@]}"
# fzf options for `_tildePath` input: show column 1 ( `~/` ), use column 2 ( full path ) for preview / ctrl-o / output
function _load_tilde_context() {
  local -a tildeopt=( --delimiter '\t' --with-nth 1 --accept-nth 2
                      --preview "${HOME}/.marslo/bin/fzf-preview.sh {2}"
                      --bind 'ctrl-o:execute(bat {2} > /dev/tty)'
                    )
  typeset -p tildeopt
}

# /**************************************************************
#   __     __              _   _ _ _ _
#  / _|___/ _|  ___   _  _| |_(_) (_) |_ _  _
# |  _|_ /  _| |___| | || |  _| | | |  _| || |
# |_| /__|_|          \_,_|\__|_|_|_|\__|\_, |
#                                        |__/
# **************************************************************/
# smart copy   : using `fzf` to list files and copy the content of selected file
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - if `copy` without parameter, then list file via `fzf` and copy the content
#     - "${COPY}"
#       - `pbcopy` in osx
#       - `/mnt/c/Windows/System32/clip.exe` in wsl
#   - otherwise copy the content of parameter `$1` via `pbcopy` or `clip.exe`
# shellcheck disable=SC2317
function copy() {                          # smart copy
  [[ -z "${COPY}" ]] && echo -e "$(c Rs)ERROR: 'copy' function NOT support :$(c) $(c Ri)$(uname -s)$(c)$(c Rs). EXIT..$(c)" && return;

  eval "$( _load_fd_context "$@" )"
  eval "$( _load_fzf_context     )"

  if [[ 0 -eq $# ]]; then
    file=$( fd . "${fdopt[@]}" | fzf "${fzfopt[@]}" ) &&
         "${COPY}" < "${file}" &&
         printf "$(c Wd)>>$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${file}"
  elif [[ 1 -eq $# ]] && [[ -d "$1" ]]; then
    local -a target=()
    [[ '.' = "${1}" ]] && target=("${1}") || target=('.' "${1}")
    file=$( fd "${target[@]}" "${fdopt[@]}" | fzf "${fzfopt[@]}" ) &&
         "${COPY}" < "${file}" &&
         printf "$(c Wd)>>$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${file}"
  else
    "${COPY}" < "$1" &&
       printf "$(c Wd)>>$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${1}"
  fi
}

# path copy    : using `fzf` to list files and copy the path of selected file
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function pc() {                            # path copy
  test -x "${COPY}" || { echo -e "$(c Rs)ERROR: '${COPY}' NOT found in PATH. EXIT..$(c)" && return; }
  local mode=''
  local nofzf=false
  local file=''
  local -a args=()
  function _trimhome() {
    local _path="${1:-}";
    _path="$(realpath "${_path}")";
    _path="${_path/#$HOME\//\~\/}";
    _path="${_path/\/System\/Volumes\/Data\//\/}";
    printf '%s' "${_path/#$HOME\//\~\/}";
  }

  while test $# -gt 0; do
    case "$1" in
      -p | --path | -d | --dir ) mode='--dir'  ; shift ;;
      -f | --file              ) mode='--file' ; shift ;;
      -n | --name | --no-fzf   ) nofzf=true    ; shift ;;
      --                       ) shift; args+=( "$@" ); break ;;
      *                        ) args+=( "$1" ) ; shift ;;
    esac
  done
  set -- "${args[@]}"

  # -n | --no-fzf: copy the realpath of the given path as-is, no fzf drill-in
  if ${nofzf}; then
    [[ 0 -eq $# ]] && { echo -e "$(c Rs)ERROR: '-n' requires a file|dir. EXIT..$(c)" && return; }
    [[ -e "$1" ]]  || { echo -e "$(c Rs)ERROR: '$1' does NOT exist. EXIT..$(c)" && return; }
    printf '%s' "$(_trimhome "$1")" | "${COPY}" && printf "$(c Wd)>> path of$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "$1"
    return
  fi

  eval "$( _load_fd_context "$@" ${mode:+"${mode}"} )"
  eval "$( _load_fzf_context )"

  if [[ 0 -eq $# ]]; then
    file=$({ [[ '--dir' = "${mode}" ]] && echo '.'; fd . "${fdopt[@]}"; } | fzf "${fzfopt[@]}") &&
         printf '%s' "$(_trimhome "${file}")" | "${COPY}" &&
         printf "$(c Wd)>> path of$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${file}"
  elif [[ 1 -eq $# ]] && [[ -d "$1" ]]; then
    local -a target=()
    [[ '.' = "${1}" ]] && target=("${1}") || target=('.' "${1}")
    file=$({ [[ '--dir' = "${mode}" ]] && echo "${1}"; fd "${target[@]}" "${fdopt[@]}"; } | fzf "${fzfopt[@]}") &&
         printf '%s' "$(_trimhome "${file}")" | "${COPY}" &&
         printf "$(c Wd)>> path of$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${file}"
  else
    printf '%s' "$(_trimhome "${1}")" | "${COPY}" && printf "$(c Wd)>> path of$(c) $(c Gis)%s$(c) $(c Wdi)has been copied ..$(c)" "${1}"
  fi
}

# smart open   : using `fzf` to list files and open the selected file with default application
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# shellcheck disable=SC2317
function open() {                          # smart open
  [[ "Darwin" != "$(uname -s)" ]] && echo -e "$(c Rs)ERROR: 'open' function currently only support macOS :$(c) $(c Ri)$(uanme -v)$(c)$(c Rs). EXIT..$(c)" && return;

  local ORG_OPEN=false
  local USAGE='USAGE'
  USAGE+="\n  $(c Cs)\$ open $(c 0G)[options] $(c 0Mi)[file|dir ...]$(c)"
  USAGE+="\n\nOPTIONS"
  USAGE+="\n  $(c G)-d$(c), $(c G)--no-fzf$(c)    open directory directly without fzf selection"
  USAGE+="\n  $(c C)-- $(c 0G)-h$(c), $(c 0G)--help$(c)   show this help message"
  USAGE+="\n\nEXAMPLES"
  USAGE+="\n  $(c Y)\$ open$(c)                       $(c 0Wdi)# list files via fzf and open the selected file$(c)"
  USAGE+="\n  $(c Y)\$ open $(c 0Mi)/path/to/dir$(c)          $(c 0Wdi)# list files in directory via fzf and open the selected file$(c)"
  USAGE+="\n  $(c Y)\$ open $(c 0Gi)--no-fzf $(c 0Mi)/path/to/dir$(c) $(c 0Wdi)# open the directory directly without fzf selection$(c)"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -d | --no-fzf ) ORG_OPEN=true     ; shift  ;;
      --            ) shift;
                      for arg in "$@"; do
                        case "${arg}" in
                          -h | --help ) echo -e "${USAGE}"; return ;;
                        esac
                      done; break   ;;
      -*            ) command open "$1" ; return ;;
      *             ) break                      ;;
    esac
  done

  "${ORG_OPEN:-false}" && { command open "$@"; return; }

  eval "$( _load_fd_context "$@" )"
  eval "$( _load_fzf_context     )"

  if [[ 0 -eq $# ]]; then
    local selected=$( fd . "${fdopt[@]}" | fzf --exit-0 "${fzfopt[@]}" )
    [[ -n "${selected}" ]] && echo "${selected}" | tr '\n' '\0' | xargs -0 command open
  elif [[ -d "${1:-}" ]]; then
    local -a target=()
    [[ '.' = "${1}" ]] && target=("${1}") || target=('.' "${1}")
    fd "${target[@]}" "${fdopt[@]}" | fzf --bind="enter:become(command open {+})" "${fzfopt[@]}";
  else
    command open "${@}"
  fi
}

# smart cat    : using bat by default for cat content, respect bat options
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - using `bat` by default if `command -v bat`
#     - using `-c` ( `c`at ) as 1st parameter, to force using `type -P cat` instead of `type -P bat`
#   - if `bat` without  parameter, then search file via `fzf` and shows via `bat`
#   - if `bat` with 1   parameter, and `$1` is directory, then search file via `fzf` from `$1` and shows via `bat`
#   - otherwise respect `bat` options, and shows via `bat`
#     - `-r|--line-range <N:M>` is set aside before the fd context parses the parameters, and passed to `bat` in every mode
# shellcheck disable=SC2046,SC2155
function cat() {                           # smart cat
  local -a CAT=()
  # shellcheck disable=SC2015
  command -v batchip >/dev/null && CAT=( "$(type -P batchip)" --theme='Nord' --color=always ) || {
    command -v bat >/dev/null   && CAT=( "$(type -P bat)" --theme='Nord' --color=always ) || CAT=( "$(type -P cat)" )
  }

  # force use cat
  [[ '-c' = "$1" ]] && { shift; $(type -P cat) "$@"; return; }
  # reading from pipe == [[ -p /dev/stdin ]]
  [[ ! -t 0      ]] && { "${CAT[@]}" "$@"; return; }

  # bat options set aside before the fd context parses "$@" ( `-r` is also `_load_fd_context -r <array>` ); extend the case for more
  local -a BAT_OPT=() FD_ARGS=()
  while [[ 0 -lt $# ]]; do
    case "$1" in
      -r | --line-range ) BAT_OPT+=( "${@:1:2}" ); shift $(( $# > 1 ? 2 : 1 )) ;;
      *                 ) FD_ARGS+=( "$1" ); shift ;;
    esac
  done
  set -- "${FD_ARGS[@]}"

  eval "$( _load_fd_context "$@" )"
  eval "$( _load_fzf_context     )"

  # reading from fd + fzf
  if [[ 0 -eq $# ]]; then
    local selected=$( fd . "${fdopt[@]}" | fzf --exit-0 "${fzfopt[@]}" )
    # using IFS to handle file name with space
    [[ -n "${selected}" ]] && echo "${selected}" | xargs -d '\n' "${CAT[@]}" "${BAT_OPT[@]}"
  elif [[ 1 -eq $# ]] && [[ -d $1 ]]; then
    local -a target=()
    [[ '.' = "${1}" ]] && target=("${1}") || target=('.' "${1}")
    fd "${target[@]}" "${fdopt[@]}" | fzf --bind="enter:become(${CAT[*]} ${BAT_OPT[*]} {+})" "${fzfopt[@]}";
  else
    "${CAT[@]}" "${BAT_OPT[@]}" "${@:1:$#-1}" "${@: -1}"
  fi
}

function fdInRC() {                        # [f]in[d] [in] [rc] files
  local -A ignoreList=(
    [rc]='ss/ log*/ backup*/ ansible-completion/ .archive/ archive/ locks/ *.png *.pem *.p12 *.pub *.lst *.log *.db'
    [config]='*.bak *.log *backup backup*/ auth.db-* versions.json *.db'
    [extra]='*.pem *.p12 *.png *.jpg *.jpeg *.gif *.svg *.zip *.tar *.gz *.bz2 *.xz *.7z *.rar'
  )

  function getValidDirs() {
    local p
    for p in "$@"; do [[ -d "${p}" ]] && printf '%s\0' "${p}"; done
  }

  # for rc folders
  local -a rcRawPaths=(
    "${HOME}"/.marslo
    "${HOME}"/.idlerc
    "${HOME}"/.ssh
    "${HOME}"/.jfrog
    "${HOME}"/.pip
    "${HOME}"/.groovy/themes
    "${HOME}"/.config/nvim
    "${HOME}"/.cht.sh
    "${HOME}"/.git-templates
    "${HOME}"/.config/bat/syntaxes
    "${HOME}"/.config/bat/themes
    "${HOME}"/.ctags.d
    "${HOME}"/.hammerspoon
    "${HOME}"/.cursor/rules
    "${HOME}"/.claude/rules
  )
  # ~/.config
  local -a cfgNames=( cheat github-copilot htop yamllint pip ncdu bat gh btop ruff )
  local -a rcPaths=() cfgRoots=()
  mapfile -d '' -t rcPaths  < <(getValidDirs "${rcRawPaths[@]}")
  mapfile -d '' -t cfgRoots < <(getValidDirs "${cfgNames[@]/#/$HOME/.config/}")
  local base='.*rc|.*profile|.*ignore|.*gitconfig|.*credentials|.yamllint.yaml|.cifs|.tmux.*conf|.ctags|.gitattributes'

  local doExtraIgnore=false
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -x|--extra-ignore ) doExtraIgnore=true ; shift ;;
      *                 ) break                      ;;
    esac
  done

  local -a fdopt=( --color=never --type f --hidden --follow --unrestricted --ignore-file "${HOME}/.fdignore" )

  # to build up exclude args safely ( --exclude a --exclude b ... )
  function buildExcludes() {
    local key="$1"
    local -a items=()
    read -r -a items <<< "${ignoreList[${key}]}"

    local it
    for it in "${items[@]}"; do
      printf '%s\0' --exclude "${it}"
    done
  }
  # excludes array ( to replace the eval )
  local -a exRc=() exCfg=() exExtra=()
  mapfile -d '' -t exRc   < <(buildExcludes rc)
  mapfile -d '' -t exCfg  < <(buildExcludes config)
  ${doExtraIgnore} && mapfile -d '' -t exExtra < <(buildExcludes extra)

  # GNU/BSD stat compatible
  local -a statCmd=()
  if stat --printf '%y|%n\n' /dev/null >/dev/null 2>&1; then
    statCmd=( stat --printf '%y | %n\n' )
  else
    statCmd=( stat -f '%Sm | %N' -t '%Y-%m-%d %H:%M:%S' )
  fi

  local -a extraFiles=( "${HOME}"/.gradle/gradle.properties "${HOME}"/.claude/CLAUDE.md )

  {
    # top-level rc-like files under $HOME
    fd --max-depth 1 "${base}" "${HOME}" --exclude '*archive*' "${fdopt[@]}" "${exExtra[@]}" --exec-batch "${statCmd[@]}";
    # rcPaths
    fd . "${rcPaths[@]}" "${fdopt[@]}" "${exRc[@]}" "${exExtra[@]}" --exec-batch "${statCmd[@]}";
    # ~/.config
    if (( ${#cfgRoots[@]} > 0 )); then
      fd . "${cfgRoots[@]}" --max-depth 1 "${fdopt[@]}" "${exCfg[@]}" "${exExtra[@]}" --exec-batch "${statCmd[@]}";
    fi;
    # standalone files outside top-level/rc/config dirs
    local f; for f in "${extraFiles[@]}"; do [[ -f "${f}" ]] && "${statCmd[@]}" "${f}"; done;
  } |
  sort -ru
}

# usage: fzfInPath <path> [<fzf-opts> ...] [stripcwd: <true|false>]
function fzfInPath() {                     # return file name via fzf in particular folder
  local path="${1:-.}"
  [[ $# -ge 1 ]] && shift                  # pop path from args ($@)

  eval "$( _load_fzf_context )"
  fzfopt+=( --header "filter in ${path} :" )

  [[ $# -ge 1 ]] && fzfopt+=( "$@" )

  local -a fdopt=( --type f --hidden --follow --unrestricted --ignore-file "$HOME/.fdignore" )
  [[ -d "${path}" && ( "${path}" == "." || "${path}" == ./* ) ]] && fdopt+=( --strip-cwd-prefix )
  isWSL || fdopt+=( --exec-batch ls -t )

  local -a target=()
  [[ '.' = "${path}" ]] && target=("${path}") || target=('.' "${path}")
  fd "${target[@]}" "${fdopt[@]}" | fzf "${fzfopt[@]}"
}

# runrc        : filter rc files from "${rcPaths}" and source the selected item(s)
#                same series: vimrc
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : default rcPaths: ~/.marslo ~/.config/nvim ~/.*rc ~/.*profile ~/.*ignore
# shellcheck disable=SC2046,SC1090
function runrc() {                         # runrc - source/[run] [rc] files
  local -a files=()
  local -a options=( --multi --cycle --marker='✓')
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -* ) options+=( "$1" "$2" ); shift 2 ;;
       * ) break                           ;;
    esac
  done

  eval "$( _load_fzf_context )"
  eval "$( _load_tilde_context )"

  mapfile -t files < <(
    fdInRC -x |
    sed -rn 's/^[^|]* \| (.+)$/\1/p' |
    _tildePath |
    fzf "${options[@]}" "${fzfopt[@]}" "${tildeopt[@]}" \
        --preview-window 'right,55%,nowrap,rounded,+15' \
        --bind "ctrl-y:execute-silent(printf '%s' {+1} | ${COPY})" \
        --header 'Press CTRL-Y to copy name into clipboard'
  )

  [[ ${#files[@]} -gt 0 ]] && {
    source "${files[@]}";
    printf "$(c Wd)>>$(c) $(c Mis)%s$(c) $(c Wdi)have been sourced ..$(c)\n" "${files[@]}"
  }
}

# fman - fzf list and preview for manpage
# @source      : https://github.com/junegunn/fzf/wiki/examples#fzf-man-pages-widget-for-zsh
# @description :
#   - CTRL-N/CTRL-P or SHIFT-↑/↓ for view preview content
#   - ENTER/Q to toggle maximize/normal preview window
#   - CTRL+O  to toggle tldr in preview window
#       - tlrc (rust client): `tldr --color always {1}`
#       - tldr (c client): `tldr --color {1}`
#       - tldr (node client): `tldr -t ocean {1}`
#   - CTRL+I  to toggle man in preview window
#   - CTRL+/  to toggle preview window hidden/show
#   - to respect fzf options by: `type -t _fzf_opts_completion >/dev/null 2>&1 && complete -F _fzf_opts_completion -o bashdefault -o default fman`
# shellcheck disable=SC2046
function fman() {                          # show [man] page with [f]zf
  unset MANPATH
  local option='-e '
  local manpage="echo {} | sed -rn 's/^([^\ ]+)\(([^)]+)\).*$/\2 \1/p'"
  local batman="${manpage} | xargs -r man | sed -r 's/\x1B\[(([0-9]+)(;[0-9]+)*)?[mGKHfJ]//g' | col -bx | bat --language=man --plain --paging always --color always --theme=ansi"
  # shellcheck disable=SC2155
  local tldrshow="echo {1} | sed -rn 's/^([^\ ]+)\(([^)]+)\).*$/\1/p' | xargs -r -t $(brew --prefix tlrc)/bin/tldr --color always --quiet"
  local chtshow="echo {1} | sed -rn 's/^([^\ ]+)\(([^)]+)\).*$/\1/p' | xargs -r -t cht.sh"

  while [[ $# -gt 0 ]]; do
    case "$1" in
          -* ) option+="$1 $2 "; shift 2 ;;
           * ) break                     ;;
    esac
  done

  # --color : #809e90, #7b8c56, #7e85ae
  man -k . 2>/dev/null |
  sort -u |
  grep --color=never -v -E '::' |
  awk -v cyan=$(tput setaf 6) -v blue=$(tput setaf 4) -v res=$(tput sgr0) -v bld=$(tput bold) '{ $1=cyan bld $1; $2=res blue $2;} 1' |
  fzf ${option:-} \
      -d ' ' \
      --nth 1 \
      --height 100% \
      --ansi \
      --no-multi \
      --tiebreak=begin \
      --prompt='ᓆ ‣ ' \
      --color='prompt:#80638c' \
      --preview-window 'up,70%,wrap,rounded,<50(up,85%,border-bottom)' \
      --preview "${batman}" \
      --bind 'ctrl-p:preview-up,ctrl-n:preview-down' \
      --bind "ctrl-o:+change-preview(${tldrshow})+change-prompt(ﳁ tldr > )" \
      --bind "ctrl-i:+change-preview(${batman})+change-prompt(ᓆ  man > )" \
      --bind "ctrl-t:+change-preview(${chtshow})+change-prompt(ᓆ  cht.sh > )" \
      --bind "enter:execute(${batman})+change-preview(${batman})+change-prompt(ᓆ > )" \
      --bind='ctrl-\:toggle-preview' \
      --header 'CTRL-N/P or SHIFT-↑/↓ to view preview contents; ENTER/Q to maximize/normal preview window' \
      --exit-0
}

# imgview      : fzf list and preview images
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - to respect fzf options by: `type -t _fzf_opts_completion >/dev/null 2>&1 && complete -F _fzf_opts_completion -o bashdefault -o default imgview`
#   - disable `gif` due to imgcat performance issue
# shellcheck disable=SC2215
function imgview() {                       # [view] [im]a[g]e via [imgcat](https://github.com/eddieantonio/imgcat)
  fd --unrestricted --type f --exclude .git --exclude node_modules -e png -e jpg -e jpeg -e gif -e xpm -e bmp -e webp -e tiff -e tif -e svg -e ico |
  fzf "$@" --height 100% \
           --keep-right \
           --layout=default \
           --preview "${HOME}/.marslo/bin/fzf-preview.sh {}" \
           --bind "ctrl-y:execute-silent(printf '%s' {+} | sed 's#^${HOME}/#~/#' | pbcopy)+abort" \
           --bind 'ctrl-\:change-preview-window(right:80%:nowrap|up:80%:nowrap)' \
           --header 'Press CTRL-Y to copy name into clipboard' \
           --preview-window 'up:80%:nowrap' \
           --exit-0 \
  >/dev/null || true
}

# https://github.com/junegunn/fzf/wiki/Examples#bookmarks
# shellcheck disable=SC2016
function b() {                             # chrome [b]ookmarks browser with jq
  local ghome="${HOME}/Library/Application Support/Google"
  local bookmark=''
  if [ "$(uname)" = "Darwin" ]; then
    if test -e "${ghome}/Chrome/Default/Bookmarks"; then
      bookmark="${ghome}/Chrome/Default/Bookmarks"
    elif test -e "${ghome}/Chrome Canary/Default/Bookmarks"; then
      bookmark="${ghome}/Chrome Canary/Default/Bookmarks"
    fi
    open=open
  else
    bookmark="$HOME/.config/google-chrome/Default/Bookmarks"
    open=xdg-open
  fi

  local template='
     def ancestors: while( . | length >= 2; del(.[-1,-2]) );
     . as $in | paths(.url?) as $key | $in | getpath($key) | {name,url, path: [$key[0:-2] | ancestors as $a | $in | getpath($a) | .name?] | reverse | join("/") } | .path + "/" + .name + "\t" + .url'

  urls=$( jq -r "${template}" < "${bookmark}" \
             | sed -E $'s/(.*)\t(.*)/\\1\t\x1b[36m\\2\x1b[m/g' \
             | fzf --ansi --wrap \
             | cut -d$'\t' -f2
        )
  # shellcheck disable=SC2046
  [[ -z "${urls}" ]] || "${open}" $(xargs -r <<< "${urls}")
}

# fmsh         : using `fzf` to connect mongodb with mongosh
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - --eval : eval db.collection.<COMMAND>
#   - --json : print json format
#   - -h, --help : show help message
# @usage       : $ fmsh [ --eval <COMMAND> ] [ --json ] [ -h | --help ]
# shellcheck disable=SC2155
function fmsh() {                          # connect [m]ongodb with mongo[sh] with [f]zf
  local -a command=()
  local -a evalCmd=()
  local jsonPrint=false
  local USAGE='USAGE'
  USAGE+="\n  $(c Cs)\$ fmsh $(c 0G)[options]$(c)"
  USAGE+="\n\nOPTIONS"
  USAGE+="\n  $(c G)--eval$(c) $(c 0Mi)<COMMAND>$(c)   run <COMMAND> against the selected database"
  USAGE+="\n  $(c G)--json$(c)             print the result as json"
  USAGE+="\n  $(c G)-h$(c), $(c G)--help$(c)         show this help message"
  USAGE+="\n\nEXAMPLES"
  USAGE+="\n  $(c Y)\$ fmsh$(c)                                  $(c 0Wdi)# pick a user@database via fzf and open mongosh$(c)"
  USAGE+="\n  $(c Y)\$ fmsh $(c 0Gi)--eval $(c 0Mi)'db.sheets.find()'$(c)        $(c 0Wdi)# run a command and exit$(c)"
  USAGE+="\n  $(c Y)\$ fmsh $(c 0Gi)--json --eval $(c 0Mi)'db.sheets.find()'$(c) $(c 0Wdi)# print as json$(c)"
  declare -A targets=(
                       ['username@database']='mongodb://192.168.0.1:27010|path/to/credential'
                       ['username@database']='mongodb://192.168.0.2:27011|path/to/credential'
                     )

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h | --help ) echo -e "${USAGE}" ; return   ;;
           --eval ) evalCmd=( "$2" )   ; shift 2  ;;
           --json ) jsonPrint=true     ; shift    ;;
                * ) break                         ;;
    esac
  done

  local db=$( printf "%s\n" "${!targets[@]}" | fzf )
  [[ -n "${db}" ]] || return 1                        # fzf cancelled
  local username="${db%%@*}"
  local database="${db##*@}"
  local url passPath
  IFS='|' read -r url passPath <<< "${targets[$db]}"

  command=( mongosh "${url}" )
  command+=( --username "${username}" --password "$(pass show ${passPath} | head -n1)" )
  command+=( --authenticationDatabase "${database}" )
  if [[ -n "${#evalCmd[@]}" ]]; then
    "${jsonPrint}" && command+=( --eval "db = db.getSiblingDB('${database}'); printjson( ${evalCmd} )" ) \
                   || command+=( --eval "db = db.getSiblingDB('${database}'); ${evalCmd}" )
  fi

  # shellcheck disable=SC2015
  "${jsonPrint}" && { "${command[@]}" | jq -r; } || "${command[@]}"
}

# fpw          : using `fzf` to copy password from pass store into clipboard
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @usage       : $ fpw [ -s | --show ]
function fpw() {                           # copy or show [p]ass[w]ord from pass store with [f]zf
  local passStoreDir="${PASSWORD_STORE_DIR:-$HOME/.password-store}"
  local passClipTime="${PASSWORD_STORE_CLIP_TIME:-45}"
  local show=false
  local clip=false
  local plugin=''

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -s | --show ) show=true ; shift ;;
      -c | --clip ) clip=true ; shift ;;
         --silent ) clip=true ; shift ;;
                * ) break               ;;
    esac
  done

  path=$( command fd . "${passStoreDir}" --extension gpg --color=never --type f --hidden --follow |
          xargs -I_ bash -c "sed -r \"s:${passStoreDir}/(.+).gpg:\\1:\" <<< _" |
          fzf --no-multi -1 \
              --sort --tac \
              --cycle \
              --exit-0 \
              --prompt 'pass> ' \
              --bind "ctrl-y:execute-silent(printf '%s' {+} | pbcopy)+abort" \
              --header 'Press CTRL-Y to copy name into clipboard' \
      )

  if command pass "${path}" | grep 'otpauth://' >/dev/null; then
    plugin="otp"
    show=true                                   # show otp by default
  fi

  if [[ -n "${clip}" ]]; then                   # `--clip` or `-c` is the highest priority
    "${clip}" && option='--clip' || option='show'
  else                                          # `--show` or `-s` is the secondary priority
    "${show}" && option='show'   || option='--clip'
  fi

  [[ -n "${path}" ]] &&
  if [[ 'show' = "${option}" ]]; then
    command pass ${plugin} ${option} "${path}"
  elif command pass ${plugin} ${option} "${path}" >/dev/null; then
    echo -e "$(c Wd)>> copied$(c) $(c Yi)${path}$(c) $(c Wd)to clipboard .. will clear in$(c) $(c Ydi)${passClipTime}$(c) $(c Wd)seconds ..$(c)"
  fi
}

function killps() {                        # [kill] [p]roces[s]
  (date; ps -ef) |
  fzf --bind='ctrl-r:reload(date; ps -ef)' \
      --header=$'Press CTRL-R to reload\n\n' --header-lines=2 \
      --preview='echo {}' --preview-window=down,3,wrap \
      --layout=reverse --height=80% |
  awk '{print $2}' |
  xargs -r kill -9
}

# jcli         : execute Jenkins CLI command
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function jcli() {                          # [j]enkins [cli]
  domain="$( echo 'jenkins-ip-sw-rel.domain.com' | fmt -1 | fzf --prompt 'domain> ')"
  cmd="java -jar ~/.jenkins/${domain}/jenkins-cli.jar -auth @$HOME/.jenkins/${domain}/auth -s http://${domain} "
  # bash -c "osascript -e \"tell application \\\"System Events\\\" to keystroke \\\"${cmd}\\\"\" &"
  _fzf_fill "${cmd}"
}

# /**************************************************************
#   __     __                               __ _ _
#  / _|___/ _|  ___   ___ _ __  ___ _ _    / _(_) |___
# |  _|_ /  _| |___| / _ \ '_ \/ -_) ' \  |  _| | / -_)
# |_| /__|_|         \___/ .__/\___|_||_| |_| |_|_\___|
#                        |_|
#
# **************************************************************/
# magic vim    : fzf list in recent modified order
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - if `nvim` installed using `nvim` instead of `vim`
#     • automatically: if file is vim encrypted, fallback to `vim`
#     • manually: using `-v` to force using `vim`
#   - if `vim` commands without parameters, then call fzf and using vim to open selected file
#   - if `vim` commands with parameters
#       • if single parameters and parameters is directory, then call fzf in target directory and using vim to open selected file
#       • otherwise call regular vim to open file(s)
#   - to respect fzf options by: `type -t _fzf_opts_completion >/dev/null 2>&1 && complete -F _fzf_opts_completion -o bashdefault -o default vim`
# shellcheck disable=SC2155
function vim() {                           # magic vim - fzf list in most recent modified order
  local orgv=false                         # force using vim instead of nvim - false by default
  local -a voption=()
  local -a ignores=(
    '*.pem' '*.p12' '*.tags'
    '*.png' '*.webp' '*.jpg' '*.jpeg' '*.gif' '*.svg' '*.ico' '*.pdf' '*.mp4' '*.mp3'
    '*.zip' '*.tar' '*.gz' '*.bz2' '*.xz' '*.7z' '*.rar'
    '*.o' '*.a' '*.so' '*.ko' '*.bin' '*.exe' '*.dll' '*.dylib'
    '*.pyc' '*.pyd' '*.pyo' '*.node' '*.class' '*.jar' '*.db' '*.sqlite' '*.sqlite3'
    'Music' '.target_book' '_book' 'OneDrive*'
  )

  while [[ $# -gt 0 ]]; do
    case "$1" in
                 -v ) orgv=true              ; shift   ;;
        -h | --help ) voption+=( "$1" )      ; shift   ;;
          --version ) voption+=( "$1" )      ; shift   ;;
                 -c ) voption+=( "$1" "$2" ) ; shift   ;;
      --startuptime ) voption+=( "$1" "$2" ) ; shift 2 ;;
                -Nu ) voption+=( "$1" "$2" ) ; shift 2 ;;
              --cmd ) voption+=( "$1" "$2" ) ; shift 2 ;;
                 -* ) fzfopt+=(  "$1" "$2" ) ; shift 2 ;;
                  * ) break                            ;;
    esac
  done

  eval "$( _load_fd_context "$@" -r ignores )"
  eval "$( _load_fzf_context )"

  local VIM="$(type -P vim)"
  command -v nvim >/dev/null && local NVIM="$(type -P nvim)"

  local _become="enter:become(if file {+} 2>/dev/null | grep -q 'Vim encrypted'; then ${VIM} {+}; else ${NVIM:-${VIM}} {+}; fi)"
  if [[ 0 -eq "$#" ]] && [[ 0 -eq "${#voption[@]}" ]]; then
    fd . "${fdopt[@]}" | fzf "${fzfopt[@]}" --bind="${_become}"
  elif [[ 1 -eq "$#" ]] && [[ -d "${1}" ]]; then
    [[ '.' = "${1}" ]] && finalTarget=("${1}") || finalTarget=('.' "${1}")
    fd "${finalTarget[@]}" "${fdopt[@]}" | fzf "${fzfopt[@]}" --bind="${_become}"
  else
    local _v="${VIM}"
    if ! "${orgv}" && [[ -n "${NVIM:-}" ]]; then
      _v="${NVIM:-${VIM}}"
      file "$@" 2>/dev/null | grep -q 'Vim encrypted' && _v="${VIM}"
    fi
    "${_v}" "${voption[@]}" "$@"
  fi
}

# v            : open files in ~/.vim_mru_files       # https://github.com/junegunn/fzf/wiki/Examples#v
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : list 10 most recently used files via fzf, and open by regular vim
function v() {                             # v - open files in ~/.vim_mru_files
  local file=$( rg --no-line-number -v '^#' ~/.vim_mru_files |
           while read -r line; do [ -f "${line/\~/$HOME}" ] && echo "${line}"; done |
           fzf-tmux -d -m -q "$*" -1
         ) &&
  vim ${file//\~/$HOME}
}

# vimr         : open files by [vim] in whole [r]epository
#                same series: [`cdr`](https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh#L411-L419)
#                similar with [`:Gfiles`](https://github.com/junegunn/fzf.vim?tab=readme-ov-file#commands)
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - if pwd inside the repo, then filter all files within current git repository via data modified and open by vim
#   - if pwd not inside the repo, then call `vim`
function vimr() {                          # vimr - open file(s) via [vim] in whole [r]epository
  local repodir
  # shellcheck disable=SC2155
  local VIM="$(type -P vim)"
  type -P nvim >/dev/null && VIM="$(type -P nvim)"

  local -a fdopt=( --type f --hidden --ignore-file "$HOME/.fdignore" )
  local -a ignores=(
    '*.pem' '*.p12'
    '*.png' '*.jpg' '*.jpeg' '*.gif' '*.svg'
    '*.zip' '*.tar' '*.gz' '*.bz2' '*.xz' '*.7z' '*.rar'
    'Music' '.target_book' '_book' 'OneDrive*'
  )
  while read -r pattern; do fdopt+=( --exclude "${pattern}" ); done <<< "$(printf '%s\n' "${ignores[@]}" | sort -u)"
  fdopt+=( --exec-batch ls -t )

  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    repodir="$( git rev-parse --show-toplevel )"
    local -a files=()
    mapfile -t files < <(
      fd . "${repodir}" "${fdopt[@]}" |
        sed "s|^${repodir}/||" |
        fzf --multi \
             --bind "ctrl-r:reload(fd . ${repodir} ${fdopt[*]@Q} | sed 's|^${repodir}/||')" \
             --preview "cd \"${repodir}\" && bat --color=always --line-range :500 {}" \
             --preview-window '60%:nowrap,+15' \
             --height 50% |
        awk -v prefix="${repodir}/" '{print prefix $0}'
    )
    [[ ${#files[@]} -gt 0 ]] && "${VIM}" "${files[@]}"
  else
    ${VIM}
  fi
}

# vimrc        : open rc files list from "${rcPaths}" to quick update/modify rc files
#                same series: runrc
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - default rcPaths: ~/.marslo ~/.config/nvim ~/.*rc ~/.*profile ~/.*ignore
#   - using nvim if `command -v nvim` is true
#   - using `-v` force using `command vim` instead of `command nvim`
# shellcheck disable=SC2155
function vimrc() {                         # vimrc - fzf list all rc files in data modified order
  local orgv=false                         # force using vim instead of nvim
  local VIM="$(type -P vim)"
  local -a foption=( --multi --cycle )

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -v ) orgv=true               ; shift   ;;
      -q ) foption+=(--query "$2") ; shift 2 ;;
       * ) break                             ;;
    esac
  done

  eval "$( _load_fzf_context )"
  eval "$( _load_tilde_context )"

  "${orgv}" || command -v nvim >/dev/null && VIM="$(type -P nvim)"
  fdInRC -x | sed -rn 's/^[^|]* \| (.+)$/\1/p' \
            | _tildePath \
            | fzf "${foption[@]}" "${fzfopt[@]}" "${tildeopt[@]}" \
                  --bind="enter:become(${VIM} {+2})" \
                  --preview-window 'right,55%,nowrap,rounded,+15' \
                  --bind "ctrl-y:execute-silent(printf '%s' {+1} | ${COPY})" \
                  --header 'Press CTRL-Y to copy name into clipboard'
}

# vimdiff      : magic vimdiff, using fzf list in recent modified order
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - if any of parameters is directory, then get file path via fzf in target path first
#   - if `vimdiff` commands without parameter , then compare files in `.` and `~/.marslo`
#   - if `vimdiff` commands with 1  parameter , then compare files in current path and `$1`
#   - if `vimdiff` commands with 2  parameters, then compare files in `$1` and `$2`
#   - otherwise ( if more than 2 parameters )  , then compare files in `${*: -2:1}` and `${*: -1}` with parameters of `${*: 1:$#-2}`
#   - to respect fzf options by: `type -t _fzf_opts_completion >/dev/null 2>&1 && complete -F _fzf_opts_completion -o bashdefault -o default vimdiff`
function vimdiff() {                       # smart vimdiff
  local lFile
  local rFile
  local -a var=()
  local -a options=()

  eval "$( _load_fzf_context )"
  fzfopt+=( --header 'filter in rc paths:' )

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --help ) options+=( "$1" )      ; shift   ;;
          -* ) options+=( "$1" "$2" ) ; shift 2 ;;
           * ) break                            ;;
    esac
  done
  fzfopt+=( "${options[@]}" )

  if [[ 0 -eq $# ]]; then
    lFile=$(fzfInPath '.' "${options[@]}")
    [[ -z "${lFile}" ]] && return 1
    rFile=$(fdInRC -x | sed -rn 's/^[^|]* \| (.+)$/\1/p' | fzf "${fzfopt[@]}" )
  elif [[ 1 -eq $# ]]; then
    lFile=$(fzfInPath '.' "${options[@]}")
    [[ -z "${lFile}" ]] && return 1
    [[ -d "$1"       ]] && rFile=$(fzfInPath "$1" "${options[@]}") || rFile="$1"
  elif [[ 2 -eq $# ]]; then
    [[ -d "$1"       ]] && lFile=$(fzfInPath "$1" "${options[@]}") || lFile="$1"
    [[ -z "${lFile}" ]] && return 1
    [[ -d "$2"       ]] && rFile=$(fzfInPath "$2" "${options[@]}") || rFile="$2"
  else
    var=( "${@:1:$#-2}" )
    [[ -d "${*: -2:1}" ]] && lFile=$(fzfInPath "${*: -2:1}") || lFile="${*: -2:1}"
    [[ -z "${lFile}"   ]] && return 1
    [[ -d "${*: -1}"   ]] && rFile=$(fzfInPath "${*: -1}")   || rFile="${*: -1}"
  fi

  if [[ -f "${lFile}" ]] && [[ -f "${rFile}" ]]; then
    local _v; _v="$(type -P vim)"
    ! file "${lFile}" "${rFile}" 2>/dev/null | grep -q 'Vim encrypted' && command -v nvim >/dev/null && _v="$(type -P nvim)"
    "${_v}" -d "${var[@]}" "${lFile}" "${rFile}"
  fi
}

# vd           : open vimdiff loaded files from ~/.vim_mru_files
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : list 10 most recently used files via fzf, and open by vimdiff
#   - if `vd` commands without parameter, list 10 most recently used files via fzf, and open selected files by vimdiff
#   - if `vd` commands with `-a` ( [q]uiet ) parameter, list 10 most recently used files via fzf and automatic select top 2, and open selected files by vimdiff
function vd() {                            # vd - open [v]im[d]iff loaded files from ~/.vim_mru_files
  [[ 1 -eq $# ]] && [[ '-q' = "$1" ]] && opt='--bind start:select+down+select+accept' || opt=''

  local -a files=()
  mapfile -t files < <(
    grep --color=none -v '^#' ~/.vim_mru_files |
     xargs -r -d'\n' -I_ bash -c "sed 's:\~:$HOME:' <<< _" |
     fzf --multi 3 --sync --cycle --reverse ${opt}
  )
  [[ ${#files[@]} -lt 2 ]] || vimdiff "${files[@]}"
}

# /**************************************************************
#   __     __                           _
#  / _|___/ _|  ___   _ _ ___ _ __  ___| |_ ___   _ _ _  _ _ _
# |  _|_ /  _| |___| | '_/ -_) '  \/ _ \  _/ -_) | '_| || | ' \
# |_| /__|_|         |_| \___|_|_|_\___/\__\___| |_|  \_,_|_||_|
#
# **************************************************************/
# knrun        : run shell command/script in k8s nodes
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @references  :
#   - exit in while loop by Ctrl-C: https://stackoverflow.com/a/58508884/2940319
#   - join array by delimiter: https://stackoverflow.com/a/17841619/2940319
#   - run ssh command in while loop: https://stackoverflow.com/a/1396070/2940319
# [k]ubernets [n]odes [run] - run commands in k8s nodes
function knrun() {                        # [k]ubernetes [n]odes [run]
  function joinBy { local d=${-} f=${2-}; if shift 2; then printf %s "$f" "${@/#/$d}"; fi; }
  function sq()   { local s=$1; printf "'%s'" "${s//\'/\'\"\'\"\'}"; }
  local -a selector=()
  local -a scriptArgs=()
  local nodes=''
  local cmd=''
  local path=''
  local verbose=false
  local dind=false
  local armcc=false
  local kconfig="${HOME}/iMarslo/job/devops/env/linux/dc5-ssdfw8/.kube/config"
  local reproject=false
  local hhost=true
  local rhost=false
  local phost=false
  local online=true
  local quiet=false

  # shellcheck disable=SC2155
  local usage="$(c Cs)knrun$(c) - $(c Csi)k$(c)ubernets $(c Csi)n$(c)odes $(c Csi)run$(c): to run commands in k8s nodes
  \nSYNOPSIS
    $(c Cs)\$ knrun $(c 0Gi)[ OPTIONS ] $(c 0Wi)[$(c) $(c 0Ys)--$(c) $(c 0Ci)--script-args $(c 0Wi)]$(c)
  \nOPTIONS
    $(c G)-c$(c), $(c G)--cmd $(c 0Mi)'<CMD>'$(c)      : specify the command to run in selected nodes.
    $(c G)-f$(c), $(c G)--file $(c 0Mi)'<SCRIPT>'$(c)  : specify the local bash script file path to run in selected nodes.
    $(c Ys)--$(c 0Ci) --args$(c)              : the $(c 0Mi)<SCRIPT>$(c) arguments. all arguments after $(c Ys)--$(c) will be passed to the $(c 0Mi)<SCRIPT>$(c).

    $(c G)-l$(c), $(c G)--armcc$(c)            : filter nodes with armcc tags.
    $(c G)-d$(c), $(c G)--dind$(c)             : filter nodes with dind tags.
    $(c G)-o$(c), $(c G)--offline$(c)          : include nodes with NotReady status.
    $(c G)-p$(c), $(c G)--personal$(c)         : select personal host(s).
    $(c G)--no-hhost$(c)             : exclude hhost(s) from selection.
    $(c G)--re$(c)                   : use re project kubeconfig and selector.

    $(c G)-v$(c), $(c G)--verbose$(c)          : enable verbose output.
    $(c G)-q$(c), $(c G)--quiet$(c)            : suppress output except errors.
    $(c G)-h$(c), $(c G)--help$(c)             : show this help message and exit.
    $(c G)-e$(c), $(c G)--examples$(c)         : show usage examples and exit.
  \nEXAMPLES
    $(c Yi)run \`$(c 0Cs)\$ knrun $(c 0Gi)--examples$(c 0Yi)\` to see usage examples$(c)
  "

  # shellcheck disable=SC2155
  local examples="""
  $(c Wdi)# to run commands \`uname -a\` in selected nodes$(c)
  $(c Cs)\$ knrun $(c 0Gi)--cmd $(c 0Mi)\"uname -a\" $(c 0Gi)[ --verbose ]$(c)

  $(c Wdi)# to run local bash script in selected nodes ( filter via armcc tags )$(c)
  $(c Cs)\$ knrun $(c 0Gi)--armcc --file $(c 0Mi)\"/path/to/script.sh\" $(c 0Gi)[ --verbose ]$(c)

  $(c Wdi)# to run local bash script in selected nodes ( filter via armcc tags ) with script arguments$(c)
  $(c Cs)\$ knrun $(c 0Gi)--armcc --file $(c 0Mi)\"/path/to/script.sh\" $(c 0Gi)[ --verbose ] $(c 0Ys)--$(c 0Ci) --args ...$(c)

  $(c Wdi)# to clean up all dangling images in selected nodes ( filter via dind tags )$(c)
  $(c Cs)\$ knrun $(c 0Gi)--dind -c $(c 0Mi)\"docker images -f dangling=true -q | uniq | xargs -r docker rmi -f\" $(c 0Gi)-v$(c)

  $(c Wdi)# to clean up all docker images which tag contains '4.1.1' ( filter via dind tags )$(c)
  $(c Cs)\$ knrun $(c 0Gi)--dind -c $(c 0Mi)\"docker images --format '{{.Repository}}:{{.Tag}}\\\t{{.ID}}' | command grep '4\.1\.1' | awk '{print \\\\\\\\\\\$NF}'\" $(c 0Gi)-v$(c)
  """

  # while test -n "$1"; do
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -c | --cmd      ) cmd="${2}"                           ; shift 2  ;;
      -v | --verbose  ) verbose=true                         ; shift    ;;
      -d | --dind     ) dind=true                            ; shift    ;;
      -l | --armcc    ) armcc=true                           ; shift    ;;
      -f | --file     ) path="${2}"                          ; shift 2  ;;
      -o | --offline  ) online=false                         ; shift    ;;
      --re            ) reproject=true                       ; shift    ;;
      -p | --personal ) phost=true                           ; shift    ;;
      --no-hhost      ) hhost=false                          ; shift    ;;
      --real-host     ) rhost=true                           ; shift    ;;
      -q | --quiet    ) quiet=true                           ; shift    ;;
      -h | --help     ) echo -e "${usage}"                   ; return   ;;
      -e | --examples ) echo -e "${examples}"                ; return   ;;
      --              ) shift ; scriptArgs=( "$@" )          ; break    ;;
      *               ) echo "Invalid option $1. try -h" >&2 ; return 1 ;;
    esac
  done

  [[ -z "${cmd}" && -z "${path}"    ]] && echo -e "$(c Rs)ERROR$(c): $(c G)\`-c/--cmd\`$(c) or $(c G)\`-f/--file\`$(c) is mandatory. check more options via $(c Yi)\`-h\`$(c) or $(c Yi)\`--help\`$(c). EXIT ..." >&2 && return 2;
  [[ -n "${path}" && ! -f "${path}" ]] && echo -e "$(c Rs)ERROR$(c): script file $(c G)${path}$(c) not found. EXIT ..." >&2 && return 2;

  # shellcheck disable=SC2086
  if "${hhost}" && "${reproject}"; then
    nodes=$( echo server-{01..26} jenkins | fmt -1 | fzf --prompt "hostname >" )
  elif "${phost}"; then
    nodes=$( echo sj4dl360n4u20 | fmt -1 | fzf --prompt "hostname >" )
  else
    if "${reproject}"; then
      kconfig="${HOME}/.config/.kube/config"
      selector+=('node-role.kubernetes.io/worker=worker')
    else
      "${dind}"  && selector+=('devops.domain/docker.builder=true')
      "${armcc}" && selector+=('devops.domain/armcc=available')
    fi
    [[ 0 -ne ${#selector[@]} ]] && k8sOpt="--selector $(joinBy ',' "${selector[@]}")" || k8sOpt=''

    local jqOpt=''
    "${online}" &&
      jqOpt='.items[] | select(.spec.taints|not) | select(.status.conditions[].reason=="KubeletReady" and .status.conditions[].status=="True") | .metadata.name' ||
      jqOpt='.items[] | select(.status.conditions[].reason=="KubeletReady") | .metadata.name'

    nodes=$( kubecolor --kubeconfig "${kconfig}" get nodes ${k8sOpt} -o json |
                jq -r "${jqOpt}" |
                sort --version-sort |
                fzf --prompt "hostname >"
           )
  fi

  if "${phost}"; then
    username='marslo'
  else
    "${reproject}" && username='jenkins' || username='devops'
  fi

  function runRemote() {
    local rType="$1"; shift
    local rTarget="$1"; shift
    local -a sshBase=()
    test "${rType}" == '<' && sshBase=(ssh -q "${username}@${_node}") || sshBase=(ssh -T "${username}@${_node}")

    # remoteStr = bash -s [-- args ...]
    local remoteStr='bash -s'
    if ((${#scriptArgs[@]})); then
      remoteStr+=' --'
      local a
      for a in "${scriptArgs[@]}"; do
        printf -v remoteStr '%s %q' "$remoteStr" "$a"
      done
    fi

    # verbose
    if "${verbose}"; then
      printf "$(c Wdi)>> %s:$(c) $(c Wi)" '[DEBUG]'
      printf '%q ' "${sshBase[@]}"
      printf '%s ' "$(sq "${remoteStr}")"
      printf '%s ' "${rType}"
      printf "%s$(c)\n" "$(sq "${rTarget}")"
    fi

    # execute
    # shellcheck disable=SC2015
    if test "${rType}" == '<'; then
      "${sshBase[@]}" "${remoteStr}" < "${rTarget}"
    else
      "${sshBase[@]}" "${remoteStr}" <<< "${rTarget}"
    fi
  }

  if [[ -n ${nodes} ]]; then
    (
      trap exit SIGINT SIGTERM; while read -r _node; do
        "${rhost}"   && _node="$(ssh -n "${username}"@"${_node}" \"hostname\")"
        ! "${quiet}" && printf "\n$(c Wd)>>$(c) $(c Ys)%s$(c) $(c Wd)<<$(c)\n" "${_node}"
        if [[ -n "${path}" ]]; then
          runRemote '<'   "${path}"
        else
          runRemote '<<<' "${cmd}"
        fi
      done <<< "${nodes}"
    )
    return $?
  fi
}

# /**************************************************************
#   __     __                            _
#  / _|___/ _|  ___   _ __  ___ _  _ _ _| |_
# |  _|_ /  _| |___| | '  \/ _ \ || | ' \  _|
# |_| /__|_|         |_|_|_\___/\_,_|_||_\__|
#
# **************************************************************/
# checkMountPoint : check if the local mount point is mounted
# @author         : marslo
# @source         : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @usage          : checkMountPoint </mnt/mountpoint>
# @return         : 0 - mounted, 1 - not mounted
function checkMountPoint() { mount | grep -qE "//[^\ ]+\son\s${1}.+"; echo $?; }

# key = opaque alias ( any unique token ); value = '<prefix>|<host>:/<export>'
declare -gA MOUNT_POINT=( [1]='/mnt|1.2.3.4:/path/to/devops'
                          [2]='/data|hostname:/path/to/target$'
                        )

# mountPrefix <key> : echo local prefix ( before '|' ) · mountSpec <key> : echo host:/export ( after '|' )
function mountPrefix() { local v="${MOUNT_POINT[${1:-__none__}]}"; printf '%s' "${v%%|*}"; }
function mountSpec()   { local v="${MOUNT_POINT[${1:-__none__}]}"; printf '%s' "${v#*|}";  }

# aliasOfShare <share> : echo the MOUNT_POINT key whose export share name == $1
#                        ( e.g. pbu_sdk_stor → 1 ); return 1 when none matches
function aliasOfShare() {
  local want="${1}" a spec sh
  for a in "${!MOUNT_POINT[@]}"; do
    spec="$( mountSpec "${a}" )"                  # /mnt|host:/pbu_sdk_stor → host:/pbu_sdk_stor
    sh="${spec#*:}"; sh="${sh//[\/$]/}"           # host:/pbu_sdk_stor → pbu_sdk_stor
    test "${want}" = "${sh}" && { printf '%s' "${a}"; return 0; }
  done
  return 1
}

# doMount      : process mount in WSL ( mount -t cifs ) or OSX ( mount -t smbfs )
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @references  :
#   - [mount_cifs](https://askubuntu.com/a/1411378/92979)
#   - [mount_cifs with credentials](https://serverfault.com/a/367942/129815)
#   - [mount.smbfs](https://apple.stackexchange.com/a/699/254265)
# @usage       : doMount <host> <path> [verbose (true|false)]
# shellcheck disable=SC2155
function doMount() {
  local mpoint
  local host="${1}"
  local path="${2}"
  local verbose="${3}"

  local _pw; _pw="$( pass show marslo 2>/dev/null | tail -1 )"
  mpoint="${host}${path}"

  local _mpoint
  if isOSX; then _mpoint="//marslo:${_pw}@${host}${path}";
  elif isWSL || isLinux; then _mpoint="//${host}${path}"; fi

  local share="${path//[\/$]/}"                    # /isoc_platform_devops$ → isoc_platform_devops
  local _key; _key="$( aliasOfShare "${share}" )"  # reverse map: real share → alias key
  local prefix; prefix="$( mountPrefix "${_key}" )"; prefix="${prefix:-/mnt}"
  path="${prefix}/${share}"

  if df -h | grep -q "${host}" >/dev/null; then
    local _path="$( df -h | command grep --color=never "${host}" | awk '{print $NF}' )"
    echo -e "$(c Wdi)~~>$(c) $(c Mi)${host}${path}$(c) $(c Wdi)has been mounted to$(c) $(c Mi)${_path}$(c) $(c Wdi)already ...$(c)"; return
  fi

  if test 'false' = "${verbose}"; then
    # shellcheck disable=SC2015
    test -z "${mpoint}" \
      && { echo -e "$(c Wdi)~~>$(c) $(c Mi)${mpoint:-mount point}$(c) $(c Wdi)cannot be empty. exit ...$(c)" && return; } \
      || { echo -e "$(c Wdi)~~> try mounting$(c) $(c Mi)//${mpoint}$(c) $(c Wdi)to$(c) $(c Mi)${path}$(c) $(c Wdi)...$(c)"; }
  fi

  test -d "${path}" || mkdir -p "${path}"
  if isOSX; then
    mount -t smbfs -o -d=755,-f=755 "${_mpoint}" "${path}"
  elif isWSL || isLinux; then
    test -f '/usr/sbin/mount.cifs' || { echo -e "$(c Bi)>> install cifs-utils first :$(c) $(c Gi)sudo apt install cifs-utils$(c) $(c Bi)...$(c)" && return; }
    test -f "$HOME/.cifs"          || { echo -e "$(c Bi)>> setup \`~/.cifs\` first ...$(c)" && return; }
    local _output=$( sudo mount -t cifs "${_mpoint}" "${path}" -o credentials="${HOME}/.cifs" -vvv 2>&1 )
    test 'true' = "${verbose}" && echo -e "$(c Wdi)>> [DEBUG] : ${_output} ..$(c)"
  fi

  if test '1' = "$(checkMountPoint "${mpoint}")"; then
     test 'false' = "${verbose}" || echo -e "$(c Wdi)~~>$(c) $(c Mi)//${mpoint}$(c) $(c Wdi)->$(c) $(c Mi)${path}$(c) $(c Wdi)has been mounted successfully ...$(c)"
     cd "${path}" || return
  fi
}

# getMounted   : get mounted point and path
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function getMounted() {
  local -n _out="$1"
  # or via:
  #   mount -t nfs,cifs,smbfs | awk '{print $1}' | sed -rn 's:^//([^@/]*@)?([^/]+).*:\2:p' | paste -sd '|'
  while read -r _ip _path; do
    _out["${_ip}"]="${_path}"
  done < <(mount -t nfs,cifs,smbfs | awk '{print $1}' | sed -rn 's:^//([^@/]*@)?([^/]+)/([^\$%]*)(%24)?/?$:\2 \3:p')
}

# fmount       : using fzf to select mount point and mount it
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @usage       : fmount [--auto] [--debug] [--silent]
function fmount() {                        # fmount - [mount] with [f]zf
  local -a points=()
  local _k
  for _k in "${!MOUNT_POINT[@]}"; do points+=( "$( mountSpec "${_k}" )" ); done
  local host
  local path
  local mpoint
  local -a fzfopt=()
  local verbose=false

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --auto       ) fzfopt+=( --reverse --bind start:+accept ) ; shift   ;;
      -v | --debug ) verbose=true                               ; shift   ;;
      --silent     ) verbose=false                              ; shift   ;;
      -q | --query ) fzfopt+=( --query "$2"  )                  ; shift 2 ;;
      *            ) echo -e "$(c Rs)ERROR$(c): Invalid option '$1' ..." >&2 ; return 1 ;;
    esac
  done

  declare -A mounted=()
  getMounted mounted
  [[ "${#mounted[@]}" -gt 0 ]] && pattern=$(IFS='|'; echo "${mounted[*]}") || pattern='^$'

  mpoint=$( printf "%s\n" "${points[@]}" |
            awk -v pattern="${pattern}" '$0 !~ pattern' |
            fzf --prompt='󰉖 ' "${fzfopt[@]}"
          )

  if [[ -z "${mpoint}" ]]; then
    ${verbose} && echo -e "$(c Wdi)~~> no mount point been selected ...$(c)"
    return
  fi

  while read -r host path; do
    doMount "${host}" "${path}" "${verbose}"
  done< <( printf "%s\n" "${mpoint}" | sed -rn 's!^([^:]+):(.+)$!\1 \2!p' )
}

# fumount      : using fzf to select mount point and umount it
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# shellcheck disable=SC2155
function fumount() {                       # fumount - [umount] with [f]zf
  local mpoint=''
  local mpoints=''
  local force=false

  while test $# -gt 0; do
    case "$1" in
      -f ) force=true ; shift ;;
       * ) break              ;;
    esac
  done

  function dpath() {
    rpath="${1:?path is required}"
    local prefix='/System/Volumes/Data'
    printf '%s\n' "${rpath#"${prefix}"}"
  }

  # force for macOS only
  test 'Darwin' = "$(uname)" && "${force}" && force=true

  mpoints="$( mount | sed -rn 's://[^\ ]+\son\s([^\ ]+).*:\1:p' | wc -l )"
  test 0 -eq "${mpoints}" && { echo -e "$(c Wdi)~~> no mount point in current environment ...$(c)" && return; }

  mpoint=$(
    mount |
    sed -rn 's://[^\ ]+\son\s([^\ ]+).*:\1:p' |
    # col1=display, col2=real
    while read -r real; do printf '%s\t%s\n' "$(dpath "${real}")" "${real}"; done |
    fzf --prompt='󰉖 ' -m --delimiter='\t' --with-nth=1 |
    cut -f2
  )
  test -z "${mpoint}" && { echo -e "$(c Wdi)~~> no mount point is selected to be umount ...$(c)" && return; }

  while read -r _mpoint; do
    if test '0' = "$(checkMountPoint "${_mpoint}")"; then
      echo -e "$(c Wdi)~~>$(c) $( "${force}" && printf "$(c Yi)%s$(c) " "force")$(c Wdi)umounting$(c) $(c Mi)$(dpath "${mpoint}")$(c) $(c Wdi)...$(c)"
      if "${force}"; then
        test "${PWD}" = "$(dpath "${_mpoint}")" && cd "${HOME}" || true
        diskutil unmountDisk force "${_mpoint}"
      else
        umount "${_mpoint}"
      fi
      test '0' = "$(checkMountPoint "${_mpoint}")" \
        && echo -e "$(c Wdi)~~>$(c) $(c Yi)$(dpath "${_mpoint}")$(c) $(c Wdi)umount failed ...$(c)" \
        || echo -e "$(c Wdi)~~>$(c) $(c Gi)$(dpath "${_mpoint}")$(c) $(c Wdi)umount successfully ...$(c)"
    else
      echo -e "$(c Wdi)~~>$(c) $(c Mi)$(dpath "${_mpoint}")$(c) $(c Wdi)is not exit. exit ...$(c)"
      return
    fi
  done < <( printf '%s\n' "${mpoint}" )
}

# inMounted    : check if the mount point is mounted by IP or Path in the array of mounted points
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @usage       : inMounted <key|value>
function inMounted() {
  local query="$1"
  declare -A mounted
  getMounted mounted

  # check key
  test -n "${mounted[$query]+_}" && return 0
  # check value
  for val in "${mounted[@]}"; do test "${val}" = "${query}" && return 0; done
  return 1
}

# /**************************************************************
#   __     __                    _                    _   _
#  / _|___/ _|  ___   __ _ ___  | |_ ___   _ __  __ _| |_| |_
# |  _|_ /  _| |___| / _` / _ \ |  _/ _ \ | '_ \/ _` |  _| ' \
# |_| /__|_|         \__, \___/  \__\___/ | .__/\__,_|\__|_||_|
#                    |___/                |_|
#
# **************************************************************/
# goto         : goto to selected git repo path
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function goto() {
  local path="${1:-${HOME}/iMarslo/job/code}"
  local repo=''
  local CLIPBOARD=''

  type -P pbcopy >/dev/null 2>&1 && CLIPBOARD="pbcopy"
  type -P xclip >/dev/null 2>&1  && CLIPBOARD="xclip -selection clipboard"
  type -P xsel >/dev/null 2>&1   && CLIPBOARD="xsel -b"

  # shellcheck disable=SC2155
  local showPager=$(git config pager.show || echo "cat")
  local gheader="printf \"\033[0;3;37m\$ git -C %s show -s\033[0m\n\n\" \"\$(echo {2} | sed \"s|${path}/||\")\""
  local gpreview="git -C {2} show --color=always --date=local -m HEAD ${showPager:+| ${showPager} --color=always} | less -+F -R"

  local -x gpreviewS="git -C {2} show --color=always --date=local -s HEAD ${showPager:+| ${showPager} --color=always}"
  local -x plogs="git -C {2} --no-pager log --color --graph --pretty=tformat:'%C(6)%h%C(reset) -%C(yellow)%d%C(reset) %s %C(green)(%cr) %C(blue)<%an>%C(reset)' --abbrev-commit --date=relative"
  # shellcheck disable=SC2016
  local -x openWebUrl='
    url=$(git -C "$1" config --get remote.origin.url)
    if [[ -n "$url" ]]; then
      web=$(echo "$url" | sed -E "s|^git@([^:]+):|https://\1/|; s|^ssh://git@([^/]+)/|https://\1/|; s|\.git$||")
      open "${web}"
    fi
  '

  # filter repos by owner via `GHE_GOTO_OWNER`; fallback to `GHE_LAB_OWNER`; multiple owners separated by `|`, `,` or space, e.g. `GHE_GOTO_OWNER='OWNER_1|OWNER_2'`
  local owner="${GHE_GOTO_OWNER:-${GHE_LAB_OWNER:-OWNER}}"
  local -a owners=()
  read -ra owners <<< "${owner//[|,]/ }"

  local list=''
  list=$(
    fd --color=never --hidden --no-ignore --type f --exclude '*sandbox*' --exclude '*archive*' --exclude '*poc*' --full-path '\.git/config$' "${path}" \
       --exec-batch rg --color=never --fixed-strings -l "${owners[@]/#/--regexp=}" --regexp='marslo_' 2>/dev/null |
    xargs -r ls -t |
    sed 's|/\.git/config$||' |
    awk -F/ '{printf "%s\t%s\n", $NF, $0}'
  )

  if [[ -z "${list}" ]]; then
    echo -e "$(c Ri)WARNING:$(c) no matched repo found under $(c Yi)${path}$(c)" >&2
    return 1
  fi

  repo=$(
    printf '%s\n' "${list}" |
    fzf --delimiter '\t' \
        --with-nth=1 \
        --height 50% \
        --no-multi \
        --prompt='folder> ' \
        --preview "${gheader}; ${gpreviewS}" \
        --preview-window=right,65%,nofollow --preview-label-pos='bottom' \
        --footer=$'Ctrl-O: view commit / Ctrl-\: change preview\nAlt-u: open github  / Ctrl-Y: copy path' \
        --bind "ctrl-o:execute(bash -c \"${gpreview}\")+change-preview(${gpreviewS})+change-prompt(repo> )" \
        --bind "ctrl-y:execute-silent(printf \"%s\" {2} | sed 's#^${HOME}/#~/#' | eval ${CLIPBOARD})" \
        --bind 'ctrl-]:change-preview-window:up,60%|hidden|right,55%' \
        --bind "alt-u:execute-silent(bash -c \"\${openWebUrl}\" _ {2})" \
        --bind "ctrl-\:transform:[[ \$FZF_PREVIEW_LABEL == *log* ]] \
                  && echo \"change-preview[\${gpreviewS}]+change-preview-label([ show ])\" \
                  || echo \"change-preview[\${plogs}]+change-preview-label([ log ])\"
               " |
    cut -f2
  )

  test -d "${repo}" && { cd "${repo}" || return; }
}

# gogo         : go to selected mount path
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function gogo() {                          # another `goto`
  # last month as `yy.MM`, anchored on day 01; GNU `date -d`, fallback to BSD `date -v`
  local lastMonth
  lastMonth="$( command date -d "$(command date +%Y-%m-01) -1 month" +%y.%m 2>/dev/null || command date -v1d -v-1m +%y.%m )"

  # relative share paths; local prefix ( /mnt | /data ) is prepended per share from the MOUNT_POINT prefix field, so the menu shows full paths DRY
  local -a rels=( 'devops/work'
                  'devops/work/path'
                  "devops/work/path/${lastMonth}"
                  'platform/releases'
                  'platform/releases/path'
                )

  local rel share key prefix menu=''
  for rel in "${rels[@]}"; do
    share="${rel%%/*}"
    key="$( aliasOfShare "${share}" )"
    prefix="$( mountPrefix "${key}" )"; prefix="${prefix:-/mnt}"
    menu+="${prefix}/${rel}"$'\n'
  done

  local path=''
  path=$( printf '%s' "${menu}" | LC_ALL=C command sort -u | fzf --no-multi --scheme=path --tac --height 30% --min-height 5 )
  test -n "${path}" || return

  # selected line is already the full local path → it IS the destination
  local dest="${path}"
  # share = 2nd path segment ( /mnt/pbu_sdk_stor/... → pbu_sdk_stor )
  local rest="${path#/}"; rest="${rest#*/}"; share="${rest%%/*}"
  key="$( aliasOfShare "${share}" )"
  test -n "${key}" || { echo -e "$(c Ri)ERROR:$(c) unknown share $(c Yi)${share}$(c) ..." >&2; return 1; }
  local spec; spec="$( mountSpec "${key}" )"

  # mount on demand via doMount directly ( no fzf round-trip ), then poll the real target dir until it settles ( smb mount lands asynchronously )
  if test ! -d "${dest}"; then
    doMount "${spec%%:*}" "${spec#*:}" false
    local i=0
    while test ! -d "${dest}" && test "${i}" -lt 20; do
      sleep 0.5
      i=$(( i + 1 ))
    done
  fi

  test -d "${dest}" || {
    echo -e "$(c Ri)ERROR:$(c) $(c Yi)${dest}$(c) $(c Ri)is not reachable. exit ...$(c)" >&2
    return 1
  }
  cd "${dest}" || return
}

# shellcheck disable=SC2034,SC2316
function cdp() {                           # cdp - [c][d] to selected [p]arent directory
  local declare dirs=()
  getParentDirs() {
    if [[ -d "${1}" ]]; then dirs+=("$1"); else return; fi
    if [[ "${1}" == '/' ]]; then
      for _dir in "${dirs[@]}"; do echo $_dir; done
    else
      # shellcheck disable=SC2046
      getParentDirs $(dirname "$1")
    fi
  }
  # shellcheck disable=SC2155,SC2046
  local DIR=$( getParentDirs $(realpath "${1:-$PWD}") | fzf-tmux --tac )
  cd "${DIR}" || return
}

function cdd() {                           # cdd - [c][d] to selected sub [d]irectory
  local dir=''
  # shellcheck disable=SC2164
  dir=$(fd --type d --hidden --ignore-file ~/.fdignore | fzf --no-multi -0) && cd "${dir}"
}

function cdr() {                           # cdr - [c][d] to selected [r]epo directory - same series: `vimr`
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Not in a git repository"
    return 1
  fi

  local repodir=''
  repodir="$(git rev-parse --show-toplevel)"
  selection=$(
    {
      if [[ "${PWD}" != "${repodir}" ]]; then
        echo ".."
        echo "<root>"
      fi

      fd . "${repodir}" --type d --hidden --ignore-file ~/.fdignore --color=never | sed "s|^${repodir}/||"
    } | fzf --no-multi --exit-0 --prompt ' ' --height 40% --layout=reverse
  )
  case "${selection}" in
    "" )       return                                 ;;
    "<root>" ) cd "${repodir}" || exit 1              ;;
    ".." )     cd ..                                  ;;
    * )        cd "${repodir}/${selection}" || exit 1 ;;
  esac
}

function cdf() {                           # [c][d] into the directory of the selected [f]ile
  local file
  local dir
  if [[ -n "$1" ]]; then
    file="$1"
    cd "$(dirname "${file}")" || return
  else
    # shellcheck disable=SC2164
    file=$(fzf --multi --query "$1") && dir=$(dirname "${file}") && { cd "${dir}" || return; }
  fi
}

# references:
# - https://github.com/junegunn/fzf/blob/master/ADVANCED.md#using-fzf-as-the-secondary-filter
# - https://github.com/junegunn/fzf/issues/3572#issuecomment-1887735150
# shellcheck disable=SC2154
function fif() {                           # [f]ind-[i]n-[f]ile
  if [ ! "$#" -gt 0 ]; then
    bash "${iRCHOME}"/bin/rfv
  elif [[ 1 -eq "$#" && -d "${1:-}" ]]; then
    bash "${iRCHOME}"/bin/rfv --path "$1"
  else
    $(type -P rg) --files-with-matches --no-messages --hidden --follow --smart-case "$1" |
    fzf --height 80% \
        --bind 'ctrl-p:preview-up,ctrl-n:preview-down' \
        --bind "enter:become($(type -P vim) {+})" \
        --header 'CTRL-N/CTRL-P or CTRL-↑/CTRL-↓ to view contents' \
        --preview "bat --color=always --style=plain {} |
                   rg --no-line-number --colors 'match:bg:yellow' --ignore-case --pretty --context 10 \"$1\" ||
                   rg --no-line-number --ignore-case --pretty --context 10 \"$1\" {} \
                  "
  fi
}

# /**************************************************************
#   __     __
#  / _|___/ _|  ___   ___ _ ___ __ __ ____ _ _ _
# |  _|_ /  _| |___| / -_) ' \ V / \ V / _` | '_|
# |_| /__|_|         \___|_||_\_/   \_/\__,_|_|
#
# **************************************************************/

# eclr         : environment variable clear, support multiple select
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : list all environment variable via `fzf`, and unset selected items
# @alternative : `$ unset ,,<TAB>`
# @dependency  : https://github.com/ppo/bash-colors/blob/master/bash-colors.sh (v0.3.0)
# shellcheck disable=SC2016
function eclr() {                          # [e]nvironment variable [c][l]ea[r]
  while read -r _env; do
    echo -e "$(c Ys)>> unset ${_env}$(c)\n$(c Wdi).. $(eval echo \$${_env})$(c)"
    unset "${_env}"
  done < <( env |
            sed -r 's/^([a-zA-Z0-9_-]+)=.*$/\1/' |
            fzf -1 \
                --exit-0 \
                --layout default \
                --no-sort \
                --multi \
                --height '50%' \
                --prompt 'env> ' \
                --preview-window 'top,30%,wrap,rounded' \
                --preview 'source ~/.marslo/bin/bash-colors.sh; _env={}; printf "$(c Gs)%s=%s$(c)\n" "${_env}" "${!_env}"' \
                --header 'TAB to select multiple items'
          )
}

# penv         : print environment variable, support multiple select
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @dependency  : https://github.com/ppo/bash-colors/blob/master/bash-colors.sh (v0.3.0)
# @description : list all environment variable via `fzf`, and print values for selected items
#   - to copy via `-c`
#     - "${COPY}"
#       - `pbcopy` in osx
#       - `/mnt/c/Windows/System32/clip.exe` in wsl
#   - to respect fzf options via `type -t _fzf_opts_completion >/dev/null 2>&1 && complete -F _fzf_opts_completion -o bashdefault -o default penv`
# shellcheck disable=SC2215,SC2016
function penv() {                          # [p]rint [env]ironment variable
  local option
  local -a array

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -c ) option+="$1 "   ; shift   ;;
      -* ) option+="$1 $2 "; shift 2 ;;
       * ) break                     ;;
    esac
  done

  option+='-1 --exit-0 --sort --multi --cycle'
  _echo_values() { echo -e "$(c Ys)>> $1$(c)\n$(c Wi).. $(eval echo \$$1)$(c)"; }

  while read -r _env; do
    _echo_values $_env
    array+=( "${_env}=$(eval echo \$${_env})" )
  done < <( env |
            sed -r 's/^([a-zA-Z0-9_-]+)=.*$/\1/' |
            fzf ${option//-c\ /} \
                --layout default \
                --prompt 'env> ' \
                --height '50%' \
                --preview-window 'top,50%,wrap,rounded' \
                --preview 'source ~/.marslo/bin/bash-colors.sh; _env={}; printf "$(c Gs)%s=%s$(c)\n" "${_env}" "${!_env}"' \
                --header 'TAB/SHIFT-TAB to select multiple items, CTRL-D to deselect-all, CTRL-S to select-all'
          )
  [[ "${option}" == *-c\ * ]] && [[ -n "${COPY}" ]] && "${COPY}" < <( printf '%s\n' "${array[@]}" | head -c-1 )
}

# mkclr        : compilation environment variable clear, support multiple select
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : list compilation environment variable via `fzf`, and unset for selected items
# shellcheck disable=SC2016
function mkclr() {                         # [m]a[k]e environment variable [c][l]ea[r]
  while read -r _env; do
    echo -e "$(c Ys)>> unset ${_env}$(c)\n$(c Wdi).. $(eval echo \$${_env})$(c)"
    unset "${_env}"
  done < <( echo 'LDFLAGS CFLAGS CPPFLAGS PKG_CONFIG_PATH LIBRARY_PATH LD_LIBRARY_PATH' |
                  fmt -1 |
                  fzf -1 --exit-0 \
                         --layout default \
                         --no-sort \
                         --multi \
                         --cycle \
                         --prompt 'env> ' \
                         --height '50%' \
                         --preview-window 'top,50%,wrap,rounded' \
                         --preview 'source ~/.marslo/bin/bash-colors.sh; _env={}; printf "$(c Gs)%s=%s$(c)\n" "${_env}" "${!_env}"' \
                         --header 'TAB/SHIFT-TAB to select multiple items, CTRL-D to deselect-all, CTRL-S to select-all'
          )
  # echo -e "\n$(c Wdi)[TIP]>> to list all env via $(c)$(c Wdiu)\$ env | sed -rn 's/^([a-zA-Z0-9]+)=.*$/\1/p'$(c)"
}

# mkexp        : compilation environment variable export, support multiple select
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : list compilation environment variable via `fzf`, and export selected items
#   - if parameter is [ -f | --full ], then load full tool paths
# shellcheck disable=SC1090,SC2155
function mkexp() {                         # [m]a[k]e environment variable [e][x][p]ort
  local usage="$(c Cs)mkexp$(c) - $(c Csi)m$(c)a$(c Csi)k$(c)e environment $(c Csi)exp$(c)ort"
  usage+="\nSYNOPSIS\n  $(c Cs)\$ mkexp $(c 0Gi)[ -h, --help ] [ -f, --full ]$(c)"
  if [[ 1 -eq $# ]]; then
    if [[ '-h' = "$1" ]] || [[ '--help' = "$1" ]]; then
      echo -e "${usage}"
      return
    elif [[ '-f' = "$1" ]] || [[ '--full' = "$1" ]]; then
      source ~/.marslo/.imac
    fi
  fi

  LDFLAGS="${LDFLAGS:-}"
  test -d "${HOMEBREW_PREFIX}"      && LDFLAGS+=" -L${HOMEBREW_PREFIX}/lib"
  test -d '/usr/local/opt/readline' && LDFLAGS+=' -L/usr/local/opt/readline/lib'
  test -d "${OPENLDAP_HOME}"        && LDFLAGS+=" -L${OPENLDAP_HOME}/lib"
  test -d "${CURL_OPENSSL_HOME}"    && LDFLAGS+=" -L${CURL_OPENSSL_HOME}/lib"
  test -d "${BINUTILS}"             && LDFLAGS+=" -L${BINUTILS}/lib"
  test -d "${PYTHON_HOME}"          && LDFLAGS+=" -L${PYTHON_HOME}/lib"
  test -d "${RUBY_HOME}"            && LDFLAGS+=" -L${RUBY_HOME}/lib"
  test -d "${TCLTK_HOME}"           && LDFLAGS+=" -L${TCLTK_HOME}/lib"
  test -d "${SQLITE_HOME}"          && LDFLAGS+=" -L${SQLITE_HOME}/lib"
  test -d "${OPENSSL_HOME}"         && LDFLAGS+=" -L${OPENSSL_HOME}/lib"
  test -d "${NODE_HOME}"            && LDFLAGS+=" -L${NODE_HOME}/lib"                       # ${NODE_HOME}/libexec/lib for node@12
  test -d "${LIBRESSL_HOME}"        && LDFLAGS+=" -L${LIBRESSL_HOME}/lib"
  test -d "${ICU4C_711}"            && LDFLAGS+=" -L${ICU4C_711}/lib"
  test -d "${EXPAT_HOME}"           && LDFLAGS+=" -L${EXPAT_HOME}/lib"
  test -d "${NCURSES_HOME}"         && LDFLAGS+=" -L${NCURSES_HOME}/lib"
  test -d "${LIBICONV_HOME}"        && LDFLAGS+=" -L${LIBICONV_HOME}/lib"
  test -d "${ZLIB_HOME}"            && LDFLAGS+=" -L${ZLIB_HOME}/lib"
  test -d "${LLVM_HOME}"            && LDFLAGS+=" -L${LLVM_HOME}/lib"
  test -d "${LLVM_HOME}"            && LDFLAGS+=" -L${LLVM_HOME}/lib/c++ -Wl,-rpath,${LLVM_HOME}/lib/c++"  # for c++
  test -d "${LIBXML2_HOME}"         && LDFLAGS+=" -L${LIBXML2_HOME}/lib"
  LDFLAGS=$( echo "${LDFLAGS}" | tr ' ' '\n' | uniq | sed '/^$/d' | paste -s -d' ' )

  CFLAGS="${CFLAGS:-}"
  CFLAGS+=" -I/usr/local/include"
  test -d "${TCLTK_HOME}" && CFLAGS+=" -I${TCLTK_HOME}/include"
  CFLAGS=$( echo "${CFLAGS}" | tr ' ' '\n' | uniq | sed '/^$/d' | paste -s -d' ' )

  CPPFLAGS="${CPPFLAGS:-}"
  test -d "${HOMEBREW_PREFIX}"      && CPPFLAGS+=" -I${HOMEBREW_PREFIX}/include"
  test -d "${JAVA_HOME}"            && CPPFLAGS+=" -I${JAVA_HOME}/include"
  test -d "${OPENLDAP_HOME}"        && CPPFLAGS+=" -I${OPENLDAP_HOME}/include"
  test -d "${CURL_OPENSSL_HOME}"    && CPPFLAGS+=" -I${CURL_OPENSSL_HOME}/include"
  test -d "${BINUTILS}"             && CPPFLAGS+=" -I${BINUTILS}/include"
  test -d "${SQLITE_HOME}"          && CPPFLAGS+=" -I${SQLITE_HOME}/include"
  test -d '/usr/local/opt/readline' && CPPFLAGS+=' -I/usr/local/opt/readline/include'
  test -d "${OPENSSL_HOME}"         && CPPFLAGS+=" -I${OPENSSL_HOME}/include"
  test -d "${NODE_HOME}"            && CPPFLAGS+=" -I${NODE_HOME}/include"
  test -d "${LIBRESSL_HOME}"        && CPPFLAGS+=" -I${LIBRESSL_HOME}/include"
  test -d "${TCLTK_HOME}"           && CPPFLAGS+=" -I${TCLTK_HOME}/include"
  test -d "${RUBY_HOME}"            && CPPFLAGS+=" -I${RUBY_HOME}/include"
  test -d "${ICU4C_711}"            && CPPFLAGS+=" -I${ICU4C_711}/include"
  test -d "${LLVM_HOME}"            && CPPFLAGS+=" -I${LLVM_HOME}/include"
  test -d "${LIBICONV_HOME}"        && CPPFLAGS+=" -I${LIBICONV_HOME}/include"
  test -d "${EXPAT_HOME}"           && CPPFLAGS+=" -I${EXPAT_HOME}/include"
  test -d "${NCURSES_HOME}"         && CPPFLAGS+=" -I${NCURSES_HOME}/include"
  test -d "${ZLIB_HOME}"            && CPPFLAGS+=" -I${ZLIB_HOME}/include"
  test -d "${LIBXML2_HOME}"         && CPPFLAGS+=" -I${LIBXML2_HOME}/include"
  CPPFLAGS=$( echo "${CPPFLAGS}" | tr ' ' '\n' | uniq | sed '/^$/d' | paste -s -d' ' )

  PKG_CONFIG_PATH=${PKG_CONFIG_PATH:-}
  PKG_CONFIG_PATH+=":${HOMEBREW_PREFIX}/lib/pkgconfig"
  test -d "${CURL_OPENSSL_HOME}"   && PKG_CONFIG_PATH+=":${CURL_OPENSSL_HOME}/lib/pkgconfig"
  test -d "${TCLTK_HOME}"          && PKG_CONFIG_PATH+=":${TCLTK_HOME}/lib/pkgconfig"
  test -d "${HOMEBREW_CONFIG_DIR}" && PKG_CONFIG_PATH+=":${HOMEBREW_CONFIG_DIR}/pkgconfig/14"
  test -d "${SQLITE_HOME}"         && PKG_CONFIG_PATH+=":${SQLITE_HOME}/lib/pkgconfig"
  test -d "${OPENSSL_HOME}"        && PKG_CONFIG_PATH+=":${OPENSSL_HOME}/lib/pkgconfig"
  test -d "${PYTHON_HOME}"         && PKG_CONFIG_PATH+=":${PYTHON_HOME}/lib/pkgconfig"
  test -d "${RUBY_HOME}"           && PKG_CONFIG_PATH+=":${RUBY_HOME}/lib/pkgconfig"
  test -d "${LIBRESSL_HOME}"       && PKG_CONFIG_PATH+=":${LIBRESSL_HOME}/lib/pkgconfig"
  test -d "${ICU4C_711}"           && PKG_CONFIG_PATH+=":${ICU4C_711}/lib/pkgconfig"
  test -d "${EXPAT_HOME}"          && PKG_CONFIG_PATH+=":${EXPAT_HOME}/lib/pkgconfig"
  test -d "${NCURSES_HOME}"        && PKG_CONFIG_PATH+=":${NCURSES_HOME}/lib/pkgconfig"
  test -d "${ZLIB_HOME}"           && PKG_CONFIG_PATH+=":${ZLIB_HOME}/lib/pkgconfig"
  test -d "${LIBXML2_HOME}"        && PKG_CONFIG_PATH+=":${LIBXML2_HOME}/lib/pkgconfig"
  PKG_CONFIG_PATH=$( echo "${PKG_CONFIG_PATH}" | tr ':' '\n' | uniq | sed '/^$/d' | paste -s -d: )

  LIBRARY_PATH="${HOMEBREW_PREFIX}/lib"
  test -d "${LIBICONV_HOME}" && LIBRARY_PATH+=":${LIBICONV_HOME}/lib"
  LIBRARY_PATH=$( echo "${LIBRARY_PATH}" | tr ':' '\n' | uniq | sed '/^$/d' | paste -s -d: )

  LD_LIBRARY_PATH=/usr/local/lib
  LD_LIBRARY_PATH=$( echo "${LD_LIBRARY_PATH}" | tr ':' '\n' | uniq | sed '/^$/d' | paste -s -d: )

  while read -r _env; do
    export "${_env?}"
    echo -e "$(c Ys)>> ${_env}$(c)\n$(c Wi).. $(eval echo \$${_env})$(c)"
  done < <( echo 'LDFLAGS CFLAGS CPPFLAGS PKG_CONFIG_PATH LIBRARY_PATH LD_LIBRARY_PATH' |
                  fmt -1 |
                  fzf -1 --exit-0 \
                         --no-sort \
                         --multi \
                         --cycle \
                         --prompt 'env> ' \
                         --header 'TAB/SHIFT-TAB to select multiple items, CTRL-D to deselect-all, CTRL-S to select-all'
          )
}


# avpw         : select and export the environment variable for ansible vault
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# shellcheck disable=SC2155
function avpw() {                          # [a]nsible [v]ault [p]ass[w]ord
  local _file=$(fd . ~/.marslo/.vault --type f --max-depth 1 --color never | xargs -I%% bash -c "name=\$(basename %%); echo \${name%.*}" | fzf)
  [[ -n "${_file}" ]] &&
    export ANSIBLE_VAULT_PASSWORD_FILE="$HOME/.marslo/.vault/${_file}.txt" &&
    echo -e "$(c Wd)>>$(c) $(c Gis)${_file}$(c) $(c Wdi)has been exported ..$(c)" &&
    penv -q ANSIBLE_VAULT_PASSWORD_FILE
}

# etheme       : to set the eza theme
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
function etheme() {                        # [e]za [theme]
  local _eza_themes="$HOME/.config/eza/eza-themes/themes"
  # clone if necessary
  test -d "${_eza_themes}" || {
    echo -e "\033[0;3;36mdownloading eza themes...\033[0m"
    mkdir -p "$(dirname ${_eza_themes})" || { echo "Failed to create directory '${_eza_themes}'"; return 1; }
    git clone https://github.com/eza-community/eza-themes.git "$(dirname ${_eza_themes})"
  }

  # shellcheck disable=SC2016
  local _BAT_CMD=$(type -P batchip || type -P batcat || type -P bat)
  # shellcheck disable=SC2016
  local _theme=$(
    fd -e yml --base-directory "${_eza_themes}" -t f -x basename {} .yml |
    fzf --no-multi --cycle --height 60% \
        --preview "$HOME/.marslo/bin/fzf-preview.sh ${_eza_themes}/{}.yml" \
        --preview-window 'right:65%,rounded' \
        --footer 'Ctrl-O: view contents' \
        --bind "ctrl-o:execute(${_BAT_CMD:-bat} --theme='Nord' --style=numbers '${_eza_themes}/{}.yml')" \
        --bind 'click-footer:transform:
                 [[ $FZF_CLICK_FOOTER_WORD =~ Ctrl ]] && echo "trigger(${FZF_CLICK_FOOTER_WORD%:})"
               '
        # --header 'CTRL-O to view contents' --header-first --header-border=inline \
  )

  test -z "${_theme:-}" && return 1

  # shellcheck disable=SC2016
  {
    test -f "${EZA_CONFIG_DIR}/custom.yml" && type -P yq >/dev/null 2>&1 && \
    test -L "${EZA_CONFIG_DIR}/theme.yml"  && unlink "${EZA_CONFIG_DIR}/theme.yml"
    { echo '---'; yq eval-all '. as $item ireduce ({}; . * $item)' "${_eza_themes}/${_theme}.yml" "${EZA_CONFIG_DIR}/custom.yml"; } > "${EZA_CONFIG_DIR}/theme.yml" && \
    echo -e "$(c Wd)>>$(c) $(c Gis)${_theme}$(c) and $(c Mis)custom.yml$(c) have been merged and set as eza theme ..$(c)"
  } || {
    test -f "${EZA_CONFIG_DIR}/custom.yml" && echo -e "$(c Wdi)[WARN]>>$(c) \`yq\` is not installed, custom configuration will be ignored ...$(c)"
    ln -sf "${_eza_themes}/${_theme}.yml" "${EZA_CONFIG_DIR}/theme.yml"
    echo -e "$(c Wd)>>$(c) $(c Gis)${_theme}$(c) $(c Wdi)has been linked as eza theme ..$(c)"
  }
}

# /**************************************************************
#   __     __         _        _                      _
#  / _|___/ _|  ___  | |___  _| |__  ___ _ _ _ _  ___| |_ ___ ___
# |  _|_ /  _| |___| | / / || | '_ \/ -_) '_| ' \/ -_)  _/ -_|_-<
# |_| /__|_|         |_\_\\_,_|_.__/\___|_| |_||_\___|\__\___/__/
#
# **************************************************************/

# kns          : kubectl set default namespace, show pods and sts in preview window dynamically
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : using `fzf` to list all available namespaces and use the selected namespace as default
# @usage       : $ kns [-st] [pods | sts | ...]
# [k]ubectl [n]ame[s]pace
function kns() {                           # [k]ubectl [n]ame[s]pace
  local outputSt
  local resources

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --st | -st ) outputSt='true' ; shift 1 ;;
               * ) break                     ;;
    esac
  done

  resources=$*
  namespace=$(command kubectl config view --minify -o jsonpath='{..namespace}')
  context=$(command kubectl config current-context | sed 's/-context$//')
  newns=$(echo 'namespace_1 namespace_2 namespace_3 namespace_4' |
                fmt -1 |
                rg --color=always --colors match:fg:142 --passthru "^${namespace}$" |
                fzf -1 -0 \
                    --no-sort \
                    --no-multi \
                    --layout default \
                    --ansi \
                    --height 60% \
                    --prompt "${namespace}@${context} > " \
                    --bind "ctrl-y:execute-silent(printf '%s' {+} | pbcopy)" \
                    --preview-window up,60%,follow,rounded \
                    --preview "kubecolor --force-colors --namespace {+} get ${resources:-pods,sts} 2>&1 \
                              | grep -vE 'metrics\\.k8s\\.io/v1beta1.*unable to handle the request'" \
                    --header 'Press CTRL-Y to copy namespace name into clipboard'
         )

  if [[ -n "${newns}" ]]; then
    echo -e "\033[1;33m~~> ${newns}\033[0m"
    kubectl config set-context --current --namespace "${newns}"
    exitcode=$?
    kubecolor config get-contexts
    [[ 'true' = "${outputSt:-}" ]] &&
      echo -e "\n\033[1;33m~~> status:\033[0m" &&
      kubecolor -n "${newns}" get pods,sts,cm
  fi
  return ${exitcode:-0}
}

# kpo          : kubectl show pods status and container logs in current namespace
# @inspired    : https://github.com/junegunn/fzf/blob/master/ADVANCED.md#log-tailing
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : using `fzf` to list all available pods in current namespace, and show pod and container logs
# @usage       : $ kst po,sts,cm
# [k]ubectl show provided resources [s][t]atus
# shellcheck disable=SC2016
function kpo() {
  : | command="kubectl get pods --namespace $(command kubectl config view --minify -o jsonpath='{..namespace}')" fzf \
    --info=inline --header-lines=1 \
    --layout default \
    --height 70% \
    --prompt "$(kubectl config view --minify -o jsonpath='{..namespace}')@$(kubectl config current-context | sed 's/-context$//')> " \
    --bind 'start:reload:$command' \
    --bind 'ctrl-r:reload:$command' \
    --preview-window up,70%,follow,rounded  \
    --preview 'kubecolor --force-colors logs --follow --all-containers --tail=500 {1}' "$@"
    # --header $'╱ CTRL-R (reload) ╱\n' \
}

# _can_i       : kubectl check permission (auth can-i) for pods component
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : check whether given action is allowed in given namespaces; if namespace not provide, using default namespace
function _can_i() {
  local namespace
  namespace=$(command kubectl config view --minify -o jsonpath='{..namespace}')

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n | --namespace ) namespace="$2" ; shift 2 ;;
                     * ) break                    ;;
    esac
  done

  [[ 0 = "$#" ]] && echo -e "$(c Rs)>> ERROR: must provide action to check with$(c)\n\nUSAGE$(c Gis)\n\t\$ $0 list pod\n\t\$ $0 -n <namespace> create deploy$(c)" && return
  checker=$*
  r="$(kubectl auth can-i ${checker} -n ${namespace})";
  [[ 'yes' = "${r}" ]] && r="$(c Gs)${r}$(c)" || r="$(c Rs)${r}$(c)";
  echo -e "${r}";
}

# kcani        : kubectl check permission (auth can-i)
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : check whether an action is allowed in given namespaces. support multiple selection
# [k]ubectl [can]-[i]
function kcani() {                         # [k]ubectl [can]-[i]
  local namespaces=''
  local actions='list get watch create update delete'
  local components='sts deploy secrets configmap ingressroute ingressroutetcp'

  namespaces=$( echo 'sms-fw-devops-ci sfw-vega sfw-alpine sfw-stellaris sfw-ste sfw-titania sfw-lynx sfw-lion sfw-nevox storage-ff sms-fw' |
                      rg --color=always --colors match:fg:142 --passthru "${namespace}" |
                      fmt -1 |
                      fzf -1 -0 --no-sort --prompt='namespace> ' \
                          --bind "ctrl-y:execute-silent(printf '%s' {+} | pbcopy)+abort" \
                          --header 'Press CTRL-Y to copy name into clipboard'
             )
  [[ -z "${namespaces}" ]] && echo -e "$(c Rs)ERROR: select at least one namespace !$(c)" && return

  while read -r namespace; do
    echo -e "\n>> $(c Ys)${namespace}$(c)"
    kpcani ${namespace}                  # for pods component

    for _c in ${components}; do
      local res=''
      echo -e ".. $(c Ms)${_c}$(c) :"
      for _a in ${actions}; do
        r=$(_can_i -n "${namespace}" "${_a}" "${_c}")
        res+="${r} ";
      done;                                # in actions
      echo -e "${actions}\n${res}" | "${COLUMN}" -t | sed 's/^/\t/g'
    done;                                  # in components

  done< <(echo "${namespaces}" | fmt -1)
}

# kpcani       : kubectl check permission (auth can-i) for pods component
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description : check whether certain action is allowed in given namespaces
# [k]ubectl [p]od [can]-[i]
function kpcani() {                        # [k]ubectl [p]od [can]-[i]
  local components='pods'
  declare -A pactions
  pactions=(
             ['0_get']="get ${components}"
             ['1_get/exec']="get ${components}/exec"
             ['2_get/sub/exec']="get ${components} --subresource=exec"
             ['2_get/sub/log']="get ${components} --subresource=log"
             ['3_list']="list ${components}"
             ['4_create']="create ${components}"
             ['5_create/exec']="create ${components}/exec"
             ['6_get/sub/exec']="get ${components} --subresource=exec"
           )

  while read -r pnamespace; do
    local headers=''
    local pres=''
    while read -r _a; do
      headers+="$(sed -rn 's/^[0-9]+_(.+)$/\1/p' <<< ${_a}) "
      r=$(_can_i -n "${pnamespace}" "${pactions[${_a}]}")
      pres+="${r} "
    done < <( for _act in "${!pactions[@]}"; do echo "${_act}"; done | sort -h )
    echo -e ".. $(c Ms)pods$(c) :"
    echo -e "${headers}\n${pres}" | "${COLUMN}" -t | sed 's/^/\t/g'
  done< <(echo "$*" | fmt -1)
}

# /**************************************************************
#   __     __            _         _
#  / _|___/ _|  ___   __| |___  __| |_____ _ _
# |  _|_ /  _| |___| / _` / _ \/ _| / / -_) '_|
# |_| /__|_|         \__,_\___/\__|_\_\___|_|
#
# **************************************************************/

# drclr        : docker remote clean images via keywords in tags
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @references  :
#   - exit in while loop by Ctrl-C: https://stackoverflow.com/a/58508884/2940319; https://gist.github.com/iangreenleaf/279849
# @Environment Variable:
#   - ARTIFACTORY_DOMAIN : the private artifactory url
# [d]ocker [r]emote [c][l]ea[r]
function drclr() {                        # [d]ocker [r]emote [c][l]ea[r]
  local username='devops'
  local hostname="${ARTIFACTORY_DOMAIN:-artifactory.domain.com}"
  local registry='storage-ff-devops-docker'
  local delete=false
  local dangling=false
  local show=true
  local dind=false
  local name=''
  local tag=''
  local cmd=''
  # shellcheck disable=SC2155
  local usage="
  $(c Cs)drclr$(c) - $(c Cis)d$(c)ocker $(c Cis)r$(c)emote $(c Cis)c$(c)$(c Cis)l$(c)ea$(c Cs)r$(c)

  SYNOPSIS
    $(c Cs)\$ drclr $(c 0Gi)[ OPTIONS ]$(c)

  OPTIONS
    $(c G)-c$(c), $(c G)--show$(c)                : show matched docker images; default action
    $(c G)-d$(c), $(c G)--delete$(c)              : delete matched docker images
    $(c G)-dl$(c), $(c G)--dangling$(c)           : delete dangling docker images
    $(c G)-t$(c), $(c G)--tag $(c 0Mi)<TAG>$(c)           : specify docker image tag to be matched
    $(c G)-n$(c), $(c G)--name $(c 0Mi)<NAME_PATTERN>$(c) : specify docker image name pattern to be matched; support wildcard $(c Gi)\`*\`$(c)
    $(c G)-r$(c), $(c G)--registry $(c 0Mi)<REGISTRY>$(c) : specify docker registry; $(c Wi)default is \`storage-ff-devops-docker\`$(c)
    $(c G)--dind$(c)                    : indicate the remote server is docker-in-docker builder node
    $(c G)-h$(c), $(c G)--help$(c)                : show this help message

  EXAMPLES
    $(c Wdi)# show docker images with pattern of \`HOSTNAME/docker-local/marslo/*\` with tag of \`v1.0.0\`$(c)
    $(c Cs)\$ drclr $(c 0Gi)-t $(c 0Mi)'v1.0.0' $(c 0Gi)-r $(c 0Mi)'docker-local' $(c 0Gi)-n $(c 0Mi)'marslo/*'$(c)

    $(c Wdi)# delete docker images with pattern of \`HOSTNAME/docker-local/marslo/*\` with tag of \`v1.0.0\`$(c)
    $(c Cs)\$ drclr $(c 0Gi)-t $(c 0Mi)'v1.0.0' $(c 0Gi)-r $(c 0Mi)'docker-local' $(c 0Gi)-n $(c 0Mi)'marslo/*' $(c 0Gi)-d$(c)
  "

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -c  | --show     ) show=true          ;  shift   ;;
      -dl | --dangling ) dangling=true      ;  shift   ;;
      -d  | --delete   ) delete=true        ;  shift   ;;
      -t  | --tag      ) tag="$2"           ;  shift 2 ;;
      -n  | --name     ) name="$2"          ;  shift 2 ;;
      -r  | --registry ) registry="$2"      ;  shift 2 ;;
      --dind           ) dind=true          ;  shift   ;;
      -h  | --help     ) echo -e "${usage}" ;  return  ;;
      *                ) break                         ;;
    esac
  done

  if "${dangling}"; then
    name='--filter dangling=true'
    extraFormat='{{.Repository}}\\t'
    extraCmd=''
  else
    test -z "${tag}"  && echo -e "$(c Rs)ERROR$(c): \`tag\` cannot be empty. check more options via \`-h\` or \`--help\`. EXIT ..." && return;
    test -n "${name}" && name="${hostname}/${registry}/${name}"
    "${show}" && extraCmd=" | column -t | grep --fixed-string -e ${tag}" || extraCmd=''
    extraFormat=''
  fi

  cmd="docker images ${name} --format \\\"${extraFormat}{{.Tag}}\\t{{.ID}}\\\" ${extraCmd}"
  "${delete}" && cmd+=" | awk '{print \\\$NF}' | uniq | xargs -r docker rmi -f"

  "${dind}" && k8sOpt='-l devops.domain/docker.builder=true' || k8sOpt=''
  hostnames=$( kubecolor --kubeconfig ~/.kube/config get nodes ${k8sOpt} -o json |
              jq -r '.items[] | select(.spec.taints|not) | select(.status.conditions[].reason=="KubeletReady" and .status.conditions[].status=="True") | .metadata.name' |
              fzf --cycle --exit-0 --prompt "hostname > "
         )

  if [[ -n ${hostnames} ]]; then
    trap exit SIGINT SIGTERM; while read -r _hostname; do
      echo -e "$(c Wd)>>$(c) $(c Gis)${_hostname}$(c) $(c Wd)<<$(c)"
      eval "ssh -n ${username}@${_hostname} \"${cmd}\""
      eval "ssh -n ${username}@${_hostname} \"docker images --filter dangling=true -q | xargs -r docker rmi -f\""
    done <<< "${hostnames}"
  fi
}

# ddi          : delete docker images via keywords in tags in remote server
# @author      : marslo
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @references  :
#   - exit in while loop by Ctrl-C: https://stackoverflow.com/a/58508884/2940319
#   - join array by delimiter: https://stackoverflow.com/a/17841619/2940319
# [d]elete [d]ocker [i]mages
function ddi() {                          # [d]elete [d]ocker [i]mages
  function joinBy { local d=${1:-} f=${2:-}; if shift 2; then printf %s "$f" "${@/#/$d}"; fi; }
  declare -a tags=()
  local nodes=''
  local cmd=''
  local removal=false
  local dangling=true
  local verbose=false
  local dryrun=false
  local dind=false

  # shellcheck disable=SC2155
  local usage="$(c Cs)ddi$(c) - $(c Csi)d$(c)elete $(c Csi)d$(c)ocker $(c Csi)i$(c)mage: remove docker images in remote server
  \nSYNOPSIS
    $(c Cs)\$ ddi $(c 0Gi)[ OPTIONS ]$(c)
  \nOPTIONS
    $(c G)-t, --tags $(c 0Mi)<tag>$(c)   : specify docker image tags to be removed or checked; support multiple tags
    $(c G)-r, --removal$(c)      : enable removal mode; if not provided, only show matched images
    $(c G)-v, --verbose$(c)      : enable verbose mode for debug
    $(c G)-d, --dind$(c)         : target docker.builder nodes only in k8s cluster
    $(c G)--dangling$(c)         : remove dangling images as well (default)
    $(c G)--no-dangling$(c)      : do not remove dangling images

    $(c G)--dryrun$(c)           : show the images that would be removed without actual deletion
    $(c G)-h, --help$(c)         : show this help message
  \nEXAMPLES
    $(c Wdi)# remove docker images with multiple tags as well as dangling images$(c)
    $(c Cs)\$ ddi $(c 0Gi)-t $(c 0Mi)'4.1.0' $(c 0Gi)-t $(c 0Mi)'3.1.0' $(c 0Gi)-r --verbose$(c)

    $(c Wdi)# remove docker images with multiple tags with dryrun mode$(c)
    $(c Cs)\$ ddi $(c 0Gi)-t $(c 0Mi)'4.1.0' $(c 0Gi)-t $(c 0Mi)'22.04' $(c 0Gi)--dryrun$(c)

    $(c Wdi)# check or remove by docker tags in docker.builder servers only$(c)
    $(c Cs)\$ ddi $(c 0Gi)-t $(c 0Mi)'4.1.0' $(c 0Gi)-t $(c 0Mi)'22.04' $(c 0Gi)--dind [ -r | --removal ] [ -v | --verbose ]$(c)
  "

  while test -n "$1"; do
    case "$1" in
      -t | --tags    ) tags+=("$2")                         ;  shift 2  ;;
      -r | --removal ) removal=true                         ;  shift    ;;
      -v | --verbose ) verbose=true                         ;  shift    ;;
      -d | --dind    ) dind=true                            ;  shift    ;;
      --dangling     ) dangling=true                        ;  shift    ;;
      --no-dangling  ) dangling=false                       ;  shift    ;;
      --dryrun       ) dryrun=true                          ;  shift    ;;
      -h | --help    ) echo -e "${usage}"                   ;  return   ;;
      *              ) echo "Invalid option $1. try -h" >&2 ;  return 1 ;;
    esac
  done

  test ${#tags[@]} -eq 0 && echo -e "$(c Ris)ERROR$(c)$(c Wi): \`-t / --tags\` cannot be empty. check more options via \`-h\` or \`--help\`. EXIT ...$(c)" && return 2;

  for val in "${tags[@]}"; do grepOpt+="-e '${val//./\\.}' "; done
  format="\\\"{{.Tag}}\\\\t{{.ID}}\\\""
  cmd+="docker images --format \"${format}\" | command grep ${grepOpt}"
  if "${removal}"; then
    cmd+=" | awk '{print \\\$NF}' | uniq | xargs -r docker rmi -f"
    "${dangling}" && cmd+=" ; docker images -f dangling=true -q | uniq | xargs -r docker rmi -f"
  fi
  # reset cmd if dryrun is true
  if "${dryrun}"; then
    format="\\\"{{.Repository}}\\\\\\t{{.Tag}}\\\\\\t{{.ID}}\\\""
    cmd="docker images --format \"${format}\" | awk -v VAR=\\\"$(joinBy '|' "${tags[@]}")\\\" '\\\$2 ~ VAR'"
    "${dangling}" && cmd+="; docker images -f dangling=true --format \"${format}\""
  fi

  "${dind}" && k8sOpt='-l devops.domain/docker.builder=true' || k8sOpt=''
  # shellcheck disable=SC2086
  nodes=$( kubecolor --kubeconfig ~/.kube/config get nodes ${k8sOpt} -o json |
              jq -r '.items[] | select(.spec.taints|not) | select(.status.conditions[].reason=="KubeletReady" and .status.conditions[].status=="True") | .metadata.name' |
              fzf --prompt "hostname >"
         )
  if test -n ${nodes}; then
    trap exit SIGINT SIGTERM; while read -r _node; do
      echo -e "$(c Wd)>>$(c) $(c Ys)${_node}$(c) $(c Wd)<<$(c)"
      sshCmd="ssh devops@${_node} \"${cmd}\""
      if "${verbose}"; then
        echo -ne "$(c Wdi)>> [DEBUG]:$(c) $(c Wi)"
        echo -n "${sshCmd}"
        echo -e "$(c)"
      fi
      "${removal}" || sshCmd+=""" | awk '{ printf \"\033[36;3m%s\033[0m\t\033[32m%s\033[0m\t\033[35;3m%s\033[0m\n\", \$1, \$2, \$3 }' | column -t"""
      eval "${sshCmd}"
    done <<< "${nodes}"
  fi
}

# /**************************************************************
#   __     __                   _   _
#  / _|___/ _|  ___   _ __ _  _| |_| |_  ___ _ _
# |  _|_ /  _| |___| | '_ \ || |  _| ' \/ _ \ ' \
# |_| /__|_|         | .__/\_, |\__|_||_\___/_||_|
#                    |_|   |__/
# **************************************************************/

# activate venv : using `fzf` to list and activate python venv
# @author      : marslo
# @inspired    : https://seb.jambor.dev/posts/improving-shell-workflows-with-fzf/#virtual-env
# @source      : https://github.com/marslo/dotfiles/blob/main/.marslo/bin/ffunc.sh
# @description :
#   - -c | --create : create a new venv with given name
#   - -d | --delete : delete a venv from fzf list
# @usage       : $ avenv [ -d | --delete ]
#                        [ -c | --create <name> ] [ --auto ]
# shellcheck disable=SC2155
function avenv() {                         # [a]ctivate [venv] - activate/create/delete python venv
  local _venv=''
  local _del=false
  local _auto=false
  local usage="
  $(c Cs)avenv$(c) - $(c Csi)a$(c)ctivate $(c Csi)venv$(c): to create/active/delete python virtual environment
  \nSYNOPSIS
    $(c sY)\$ avenv $(c 0Gi)[ OPTIONS ]$(c)
  \nOPTIONS
    $(c G)-d, --delete$(c)        : delete existing venv
    $(c G)-c, --create $(c 0Mi)<NAME>$(c) : create new venv with given name. if name is not provided, use current folder name automatically
    $(c G)--auto$(c)              : create new venv with name of current folder name automatically
    $(c G)-h, --help$(c)          : show this help message
  \nEXAMPLES
    $(c Wdi)# activate existing venv$(c)
    $(c G)\$ avenv$(c)

    $(c Wdi)# create new venv with name \`marslo\` and activate it$(c)
    $(c G)\$ avenv -c $(c 0Mi)marslo$(c) | $(c G)\$ avenv --create $(c 0Mi)marslo$(c)

    $(c Wdi)# create new venv with name of current folder name and activate it automatically$(c)
    $(c G)\$ avenv -c --auto$(c) | $(c G)\$ avenv --create$(c)

    $(c Wdi)# delete existing venv$(c)
    $(c G)\$ avenv -d$(c) | $(c G)\$ avenv --delete$(c)
  "

  function activeVenv() {
    test -n "$1" &&
      source "$HOME/.venv/$1/bin/activate" &&
      echo -e "$(c Wd)>> $(c 0Wdi)venv $(c 0Gis)$1 $(c 0Wdi)has been activated ..$(c)"
  }

  function deleteVenv() {
    # read -r -p "Do you want to delete venv $1 ( Y/N ) ? " answer
    printf "$(c Wi)Do you want to delete venv$(c) $(c Ms)%s$(c) $(c Wi)( Y/N ) ?$(c) " "$1"
    read -r answer
    if [[ "${answer}" != "${answer#[Yy]}" ]]; then
      test -n "${VIRTUAL_ENV}" && test "$1" = "${VIRTUAL_ENV##*/}" &&
      deactivate &&
      echo -e "$(c Wd)>> $(c 0Ys)[NOTE] $(c 0Wdi)venv $(c 0Mis)$1 $(c 0Wdi)has been deactivated ..$(c)"
      command rm -rf "$HOME/.venv/$1" &&
      echo -e "$(c Wd)>> $(c 0Wdi)venv $(c 0Mis)~/.venv/$1 $(c 0Wdi)has been deleted ..$(c)"
    fi
  }

  function createVenv() {
    if test $# -eq 2 && "$2"; then
      _newvenv=${1:-"${PWD##*/}"}
    else
      _newvenv="$1"
    fi

    if command ls --color=never "$HOME/.venv" | grep -qE "^${_newvenv}$"; then
      echo -e "$(c Wd)>> $(c Ys)[NOTE] $(c 0Gis)${_newvenv} $(c 0Wdi)already exists. activating ..$(c)"
    else
      echo -e "$(c Wd)>> $(c 0Wdi)creating $(c 0Gis)~/.venv/${_newvenv}$(c) ..$(c)"
      command python3 -m venv ~/.venv/${_newvenv}
      echo -e "$(c Wd)>> $(c 0Gis)${_newvenv} $(c 0Wdi)has been created ..$(c)"
    fi
  }

  while test $# -gt 0; do
    case "$1" in
      --auto        ) _auto=true; _venv="${PWD##*/}"; shift   ;;
      -d | --delete ) _del=true; shift                        ;;
      -c | --create ) if [[ -n "${2:-}" && "${2}" != -* ]]; then
                        _venv="$2"; shift 2;
                      else
                        _venv="${PWD##*/}"; _auto=true; shift ;
                      fi                                      ;;
      -h | --help   ) echo -e "${usage}" ; return             ;;
      *             ) echo "Invalid option $1" >&2 ; return 1 ;;
    esac
  done

  if "${_del}"; then
    _venv=$(command ls --color=never "$HOME/.venv" | fzf)
    if [[ -n "${_venv}" ]]; then
      for _var in ${_venv}; do deleteVenv "${_var}"; done
    fi
  elif test -n "${_venv:-}"; then
    createVenv "${_venv}" "${_auto}"
    activeVenv "${_venv}"
    echo -e "$(c Wd)>> $(c 0Wid)upgrade $(c 0Cis)pip $(c 0Wdi)if necessary ..$(c)"
    python3 -m pip install --upgrade --no-user pip
    echo -e "$(c Wd)>> $(c 0Wid)install pip package $(c 0Cis)pynvim $(c 0Wdi)for nvim ..$(c)"
    python3 -m pip install --upgrade --no-user pynvim
    echo -e "$(c Wd)>> $(c 0Wid)install pip package $(c 0Cis)pylint $(c 0Wdi) ..$(c)"
    python3 -m pip install --upgrade --no-user pylint
    if test -f ./requirements.txt; then
      echo -e "$(c Wd)>> $(c 0Wid)install $(c 0Cis)./requirements.txt $(c 0Wdi)automatically ..$(c)"
      command python3 -m pip install -r ./requirements.txt
    fi
  else
    _venv=$(command ls --color=never "${HOME}/.venv" | fzf --no-border --no-input-border --layout=reverse)
    activeVenv "${_venv}"
  fi
}

# vim:tabstop=2:softtabstop=2:shiftwidth=2:expandtab:filetype=sh:foldmethod=indent:
