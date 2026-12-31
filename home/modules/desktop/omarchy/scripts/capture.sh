#!/usr/bin/bash
# Omasnap fullscreen covers only one monitor. Use grim for all outputs or
# for a specific Wayland toplevel, including the parts hidden by other windows.
set -euo pipefail
umask 077
export OMASNAP_SCREENSHOT_DIR="${OMASNAP_SCREENSHOT_DIR:-${OMARCHY_SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}}"

case "${1:-}" in
  all)
    image=$(mktemp --suffix=.png "${XDG_RUNTIME_DIR:?}/hypr-all.XXXXXXXX")
    trap 'rm -f -- "$image"' EXIT
    grim "$image"
    omasnap --file "$image"
    ;;
  window)
    # Hyprland 0.57 exposes the ext-foreign-toplevel-list identifier as stableId.
    if ! target=$(hyprctl -j activewindow | jq -er 'select(.mapped and .visible) | .stableId | select(type == "string" and length > 0)'); then
      omarchy-notification-send '没有可截图的活动窗口'
      exit 0
    fi
    mkdir -p -- "$OMASNAP_SCREENSHOT_DIR"
    image=$(mktemp --suffix=.png "$OMASNAP_SCREENSHOT_DIR/Screenshot_$(date +%Y-%m-%d_%H-%M-%S)_XXXXXX")
    if ! grim -T "$target" "$image"; then
      rm -f -- "$image"
      omarchy-notification-send '窗口截图失败'
      exit 1
    fi
    if wl-copy --type image/png < "$image"; then
      omarchy-notification-send '已保存并复制窗口截图' "${image##*/}"
    else
      omarchy-notification-send '已保存窗口截图，复制未成功' "${image##*/}"
    fi
    ;;
  *) exit 2 ;;
esac
