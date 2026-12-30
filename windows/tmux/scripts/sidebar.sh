#!/usr/bin/env bash
# Windows (psmux + Git Bash) port of nix-home/users/dylan/home/tmux-sidebar.sh:
# a narrow pane on the left listing this session's tabs, its Claude tabs (or
# every project's: the repo/all button) and projects. Click an entry to go
# there; hover a tab's icon for a close button. On or off for every session.
#   sidebar.sh toggle          open/close it everywhere (C-\)
#   sidebar.sh follow SESSION  hooks: move it to the current window
#   sidebar.sh render SESSION  the pane's own loop
# What differs from the Mac, because each psmux session is its own server:
# - on/off lives in a flag file; "global" options are set on each session.
# - ids (@1, %1) repeat between sessions, so targets are session:index[.%pane].
# - only join-pane can put a pane on the left (split-window ignores -b), and
#   resize-pane -x takes a percentage.
export LC_ALL=C.UTF-8 PATH="/usr/bin:$HOME/scoop/apps/psmux/current:$PATH"
set -u
cmd=$1 s=${2:-}
width=30
self=$(cygpath -m "$0")
bash_exe=$(cygpath -m "$HOME/scoop/apps/git/current/bin/bash.exe")
pwsh_exe=$HOME/scoop/shims/pwsh.exe

# TMUX_SIDEBAR_TEST=<socket> keeps test runs off the real sessions.
tmux() { command tmux.exe ${TMUX_SIDEBAR_TEST:+-L "$TMUX_SIDEBAR_TEST"} "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }
flag=$LOCALAPPDATA/tmux-sidebar${TMUX_SIDEBAR_TEST:-}
lock=$flag.lock-$s

# Same Claude test as tmux.conf.
grp='#{?#{||:#{@claude},#{m:*claude*,#{pane_current_command}}},claude,code}'

sessions() { tmux list-sessions -F '#{session_name}' | grep -v '^__'; }

# This session's sidebar pane: "<window index> <pane id> <panes in window>".
sidebar_pane() {
  tmux list-panes -s -t "$s" -F '#{@is_sidebar}|#{window_index}|#{pane_id}|#{window_panes}' |
    awk -F'|' '$1 == 1 { print $2, $3, $4; exit }' | grep .
}

# Put the pane (window index, pane id) on the left of window $3.
place() {
  local total
  if [ "$1" != "$3" ]; then tmux join-pane -d -h -b -s "$s:$1.$2" -t "$s:$3" || return; fi
  total=$(tmux display -p -t "$s" '#{window_width}')
  tmux resize-pane -t "$s:$3.$2" -x $(( ((width + 1) * 100 + total / 2) / total ))
}

follow() {
  local cur win pane panes
  # Hooks run in parallel, and making the pane fires them too: one at a time.
  find "$lock" -maxdepth 0 -mmin +1 -exec rmdir {} \; 2>/dev/null   # left by a crash
  mkdir "$lock" 2>/dev/null || return 0
  trap 'rmdir "$lock" 2>/dev/null' RETURN
  tmux set -t "$s" -g @sidebar 1
  tmux set -t "$s" -g status on      # tabs live in the sidebar meanwhile
  cur=$(tmux display -p -t "$s" '#{window_index}')
  if ! read -r win pane panes < <(sidebar_pane); then
    read -r win pane < <(tmux new-window -d -t "$s:" -n sidebar -P -F '#{window_index} #{pane_id}' "$bash_exe $self render $s")
    [ -n "${pane:-}" ] || return 1
    tmux set -p -t "$s:$win.$pane" @is_sidebar 1
    place "$win" "$pane" "$cur"
  elif [ "$panes" = 1 ]; then
    # Everything else in its window exited: don't keep that window alive.
    # Unlock first: this may be that pane's own render loop, which dies here.
    rmdir "$lock"
    tmux kill-pane -t "$s:$win.$pane"
  elif [ "$win" != "$cur" ]; then
    place "$win" "$pane" "$cur"
  fi
}

poke() { local pid; pid=$(tmux show -t "$s" -gqv @sidebar_pid); [ -n "$pid" ] && kill -USR1 "$pid" 2>/dev/null; }

case $cmd in
toggle)
  if [ -e "$flag" ]; then
    rm -f "$flag"
    for s in $(sessions); do
      tmux set -t "$s" -gu @sidebar
      tmux set -t "$s" -g status 2   # tmux.conf's two-line bar
      while read -r win pane _ < <(sidebar_pane); do tmux kill-pane -t "$s:$win.$pane" || break; done
      rmdir "$flag.lock-$s" 2>/dev/null
    done
  else
    : > "$flag"
    for s in $(sessions); do lock=$flag.lock-$s; follow; done
  fi
  ;;

follow)
  [ -e "$flag" ] && [[ $s != __* ]] || exit 0
  follow
  poke
  ;;

render)
  e=$'\e'
  rgb() { printf '%s[%s;2;%d;%d;%dm' "$e" "$2" "0x${1:0:2}" "0x${1:2:2}" "0x${1:4:2}"; }
  # catppuccin mocha
  text=$(rgb cdd6f4 38) dim=$(rgb 7f849c 38) faint=$(rgb 585b70 38) mauve=$(rgb cba6f7 38)
  blue=$(rgb 89b4fa 38) green=$(rgb a6e3a1 38) peach=$(rgb fab387 38) red=$(rgb f38ba8 38)
  sel=$(rgb 313244 48) raised=$(rgb 45475a 48) bold="$e[1m" reset="$e[0m"
  # Nerd Font icons, by code point so no tool can strip them
  printf -v i_folder '\uf07b'; printf -v i_folder_open '\uf07c'; printf -v i_vim '\ue62b'
  printf -v i_term '\uf120'; printf -v i_window '\uf2d0'; printf -v i_close '\uf057'

  # Hide the cursor; report clicks, the wheel and pointer motion in SGR form.
  printf '%s' "$e[?25l$e[?1003h$e[?1006h"
  trap 'printf "%s" "$e[?1003l$e[?1006l$e[?25h"' EXIT
  trap ':' USR1 WINCH                          # interrupts the read: redraw now
  tmux set -t "$s" -g @sidebar_pid $$

  # Project folders (the sessionizer's), re-read every 30s, not every draw.
  dirs=() dirs_at=-30
  load_dirs() {
    mapfile -t dirs < <({ [ -d ~/notes ] && echo ~/notes
                          find ~/work/repos ~/dev/repos ~/dev/apps -mindepth 1 -maxdepth 1 -type d 2>/dev/null; } | sort)
    dirs_at=$SECONDS
  }

  # Everything the sidebar shows, from one tmux call.
  fetch() {
    local tag a b c d f g h
    wins=() open=() cur='' attached=0
    while IFS='|' read -r tag a b c d f g h; do
      case $tag in
        cur) cur=$s:$a attached=$b ;;
        me) [ "$a" = 1 ] && COLUMNS=$b LINES=$c here=$s:$d alone=$f ;;
        win) wins+=("$a|$b|$c|$d|$f|$g|$h") ;;   # session|index|group|cmd|bell|name|title
        sess) [[ $a == __* ]] || open+=("$a") ;;
      esac
    done < <(tmux display -p -t "$s" 'cur|#{window_index}|#{session_attached}' \; \
                  list-panes -s -t "$s" -F 'me|#{@is_sidebar}|#{pane_width}|#{pane_height}|#{window_index}|#{window_panes}' \; \
                  list-windows -a -F "win|#{session_name}|#{window_index}|$grp|#{pane_current_command}|#{window_bell_flag}|#{window_name}|#{pane_title}" \; \
                  list-sessions -F 'sess|#{session_name}')
    all=; [ -e "$flag-all" ] && all=1
    (( SECONDS - dirs_at >= 30 )) && load_dirs
  }

  rows=()   # screen row (from 1) -> click target
  line() { out+="$1$reset$e[K"$'\n'; rows+=("${2:-}"); }

  # One entry: icon, name, optional right-hand note; highlighted if current.
  # A tab's icon turns into a red close button while the pointer is on it.
  entry() { # icon name note target
    local icon=$1 name=$2 note=$3 room pad gap bg= fg=$text
    [[ $4 == w:* ]] && (( ${#rows[@]} + 1 == hover )) && icon="$red$i_close"
    # 2 indent + icon + space + trailing space, and at least 1 before note
    room=$(( COLUMNS - 7 - ${#note} )); (( room < 2 )) && room=2
    (( ${#name} > room )) && name="${name:0:room-1}…"
    pad=$(( COLUMNS - 6 - ${#name} - ${#note} )); (( pad < 0 )) && pad=0
    printf -v gap '%*s' "$pad" ''   # no subshell: paint runs on every hover
    [ "$4" = "w:$cur" ] || [ "$4" = "s:$s" ] && bg=$sel fg=$text$bold
    line "$bg  $icon $fg$bg$name$reset$bg$gap$dim$note " "$4"
  }

  # Draw from the last fetch into one buffer, written in a single printf.
  paint() {
    local out="$e[H" w ws i g c bell name title icon note n=0 p d free shown
    rows=()
    line ''
    line "  $mauve$bold$i_folder $s"
    line ''
    line "  $faint${bold}TABS"
    for w in "${wins[@]}"; do
      IFS='|' read -r ws i g c bell name title <<<"$w"
      [ "$ws" = "$s" ] && [ "$g" = code ] || continue
      case $c in
        *vim*) icon="$blue$i_vim" ;;
        pwsh|powershell|bash|sh|zsh|fish) icon="$green$i_term" ;;
        *) icon="$dim$i_window" ;;
      esac
      entry "$icon" "$name" "" "w:$ws:$i"
    done
    line ''
    # CLAUDE header with a repo/all button: click to flip.
    if [ -n "$all" ]; then p="$sel$dim repo $raised$text$bold all $reset"
    else p="$raised$text$bold repo $reset$sel$dim all $reset"; fi
    line "  $faint${bold}CLAUDE$reset  $p" "toggle:claude"
    for w in "${wins[@]}"; do
      IFS='|' read -r ws i g c bell name title <<<"$w"
      [ "$g" = claude ] || continue
      [ -n "$all" ] || [ "$ws" = "$s" ] || continue
      n=$((n + 1))
      # Claude titles its pane "✳ Task" when idle and a spinner glyph while
      # working; the bell means it finished and wants you.
      name=${title#"${title%%[[:alnum:]]*}"}; [ -n "$name" ] || name=claude
      if [ "$bell" = 1 ]; then icon="$green●"
      elif [[ $title == ✳* ]]; then icon="$faint○"
      else icon="$peach◐"; fi
      note=; [ "$ws" = "$s" ] || note=$ws
      entry "$icon" "$name" "$note" "w:$ws:$i"
    done
    (( n )) || line "  ${faint}none · C-o opens one"

    # PROJECTS, pinned to the bottom: open sessions first, then the
    # sessionizer's folders, in the rows the lists above leave. The last row
    # stays empty: a newline there would scroll the pane.
    local projects=() more=0 total up=
    local -A isdir=()
    for d in "${dirs[@]}"; do p=${d##*/}; isdir[${p//./_}]=1; done
    for p in "${open[@]}"; do
      [ "$p" = main ] && continue
      if [ -n "${isdir[$p]:-}" ]; then icon="$mauve$i_folder_open"; else icon="$dim$i_term"; fi
      projects+=("s:$p|$icon|$p")
    done
    for d in "${dirs[@]}"; do
      p=${d##*/}; p=${p//./_}
      [[ $p == _* ]] && continue                      # hidden folders
      [[ " ${open[*]} " == *" $p "* ]] && continue    # already open
      projects+=("p:$d|$faint$i_folder|$p")
    done
    free=$(( LINES - ${#rows[@]} - 3 ))
    if (( free > 0 )); then
      total=${#projects[@]} shown=$total
      (( shown > free )) && { shown=$(( free - 1 )); more=1; }   # room for "+N more"
      (( poff > total - shown )) && poff=$(( total - shown ))
      (( poff < 0 )) && poff=0
      (( poff > 0 )) && up=" $dim↑$poff"
      while (( ${#rows[@]} < LINES - 3 - shown - more )); do line ''; done
      line ''
      line "  $faint${bold}PROJECTS$reset$up"
      for p in "${projects[@]:poff:shown}"; do
        IFS='|' read -r d icon name <<<"$p"
        entry "$icon" "$name" "" "$d"
      done
      (( more )) && line "  ${faint}+$(( total - poff - shown )) more · scroll or C-f"
    fi
    printf '%s' "$out$e[J"
  }

  # Switch the client to session $1. One switch-client can silently miss on
  # psmux (see sessionizer.ps1), so repeat until it has landed.
  go() {
    local tty n
    [ "$1" = "$s" ] && return
    tty=$(tmux list-clients -t "$s" -F '#{client_tty}' | head -1)
    for n in 1 2 3 4 5 6 7 8 9 10; do
      tmux switch-client -c "$tty" -t "$1"
      sleep 0.1
      tmux list-clients -t "$1" -F '#{client_tty}' | grep -q . && return
    done
  }

  hover=0 poff=0 COLUMNS=$width LINES=24 here= alone=   # hover: row under the pointer
  while :; do
    fetch; paint
    # Some ways of changing window fire no hook on psmux: catch up here.
    if [ -e "$flag" ] && [ -n "$here" ] && { [ "$here" != "$cur" ] || [ "$alone" = 1 ]; }; then follow; fi
    # Refresh every 2s for Claude's working/idle state; hardly at all in a
    # session nobody is looking at (attaching pokes it).
    wait=2; (( attached )) || wait=30
    while IFS= read -rsn1 -t "$wait" k; do
      [ "$k" = "$e" ] || continue
      seq=
      while IFS= read -rsn1 -t 0.05 c; do seq+=$c; [[ $c == [Mm] ]] && break; done
      # SGR mouse: [<button;x;y then M (press/move) or m (release)
      [[ $seq =~ ^\[\<([0-9]+)\;([0-9]+)\;([0-9]+)M$ ]] || continue
      b=${BASH_REMATCH[1]} x=${BASH_REMATCH[2]} y=${BASH_REMATCH[3]}
      case $b in
        35|32) (( y != hover )) && { hover=$y; paint; }; continue ;;   # pointer moved
        64) poff=$(( poff - 3 )); paint; continue ;;                    # wheel (paint clamps)
        65) poff=$(( poff + 3 )); paint; continue ;;
        0) ;;                                                           # left click
        *) continue ;;
      esac
      t=${rows[y - 1]:-}
      [ -n "$t" ] || continue
      tmux last-pane -t "$s"   # give focus back
      case $t in
        w:*) t=${t#w:}
             if (( x <= 4 )); then tmux kill-window -t "$t"   # the close button
             else tmux select-window -t "$t"; go "${t%:*}"; fi ;;
        toggle:claude) if [ -n "$all" ]; then rm -f "$flag-all"; else : > "$flag-all"; fi ;;
        s:*) go "${t#s:}" ;;   # open project
        p:*) # closed project: open it as C-f would (nvim, shell, Claude tabs)
          "$pwsh_exe" -NoLogo -NoProfile -File "$(cygpath -w "${self%/*}/sessionizer.ps1")" "$(cygpath -w "${t#p:}")" ;;
      esac
      break   # refetch after acting
    done
  done
  ;;
esac
