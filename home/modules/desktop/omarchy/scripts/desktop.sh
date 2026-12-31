#!/usr/bin/bash
# Invoked by Hyprland, only in response to a keypress.
set -euo pipefail
umask 077

# Keep the exact pre-toggle position or visibility even across session restarts.
toggle_surface() {
  local name=$1 default=$2 current restore
  shift 2
  local state="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
  mkdir -p -- "$state"
  exec 9>"$state/$name.lock"
  flock -n 9 || return 0
  current=$("$@")
  if [[ $current == off ]]; then
    restore=$default
    if [[ -s $state/$name.last ]]; then
      read -r restore < "$state/$name.last"
    fi
    case "$name/$restore" in
      dock/always|dock/first-app|dock/hidden|icons/left|icons/right) ;;
      *) restore=$default ;;
    esac
    "$@" "$restore"
  else
    printf '%s\n' "$current" > "$state/$name.last"
    "$@" off
  fi
}

# Use the same directories, order and pending selection as omarchy-theme-bg-next.
background() {
  local root="$HOME/.local/state/omarchy/current" theme current i n chosen
  local -a images
  theme=$(<"$root/theme.name")
  mapfile -d '' -t images < <(
    find -L "$HOME/.config/omarchy/backgrounds/$theme" "$root/theme/backgrounds" \
      -maxdepth 1 -type f -regextype posix-extended \
      -iregex '.*\.(jpg|jpeg|png|gif|bmp|webp|mp4|m4v|mov|webm|mkv|avi)' -print0 2>/dev/null | sort -z
  )
  n=${#images[@]}
  if (( n == 0 )); then
    omarchy-notification-send '当前主题没有可切换的壁纸'
    return
  fi
  current=$(omarchy-shell shell selectedBackground 2>/dev/null || true)
  if [[ -z $current ]]; then
    current=$(readlink "$root/background" 2>/dev/null || true)
  fi
  for (( i=0; i<n; ++i )); do
    [[ ${images[i]} != "$current" ]] || break
  done
  if [[ $1 == previous ]]; then
    chosen=$(( (i + n - 1) % n ))
  elif (( n > 1 && i < n )); then
    chosen=$(( (i + 1 + RANDOM % (n - 1)) % n ))
  else
    chosen=$(( RANDOM % n ))
  fi
  omarchy-theme-bg-set "${images[chosen]}"
}

stop_media() {
  if command -v playerctl >/dev/null; then
    exec playerctl stop
  fi
  # The Omarchy media IPC has Pause but no Stop. Avoid targeting an arbitrary
  # player if multiple apps own MPRIS names.
  local -a players
  mapfile -t players < <(busctl --user --no-pager --no-legend --acquired list |
    awk '$1 ~ /^org\.mpris\.MediaPlayer2\./ {print $1}')
  if (( ${#players[@]} == 1 )) && busctl --user --timeout=2s call "${players[0]}" \
    /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player Stop; then
    return
  fi
  omarchy-shell -q media pause
}

case "${1:-}" in
  dock) toggle_surface dock first-app omarchy-dock visibility ;;
  icons) toggle_surface icons left omarchy-desktop-icons ;;
  previous|random) background "$1" ;;
  stop) stop_media ;;
  logout)
    if zenity --question --default-cancel --title='退出桌面会话' \
      --text='退出会关闭当前会话的所有应用，请先保存工作。' \
      --ok-label='退出登录' --cancel-label='取消'; then
      exec omarchy-system logout
    fi
    ;;
  *) exit 2 ;;
esac
