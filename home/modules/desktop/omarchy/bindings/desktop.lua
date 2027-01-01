-- Keep Omarchy's shell, media OSD and launchers behind the Niri shortcuts.
local slash = require("default.hypr.keyboard").key("SLASH")
local scripts = require("default.hypr.paths").config_home .. "/hypr/scripts/"
local desktop = "bash " .. o.shell_quote(scripts .. "desktop.sh") .. " "
local capture = "bash " .. o.shell_quote(scripts .. "capture.sh") .. " "

-- Applications. Super+Return already follows the selected terminal.
o.rebind("SUPER + ALT + RETURN", "Floating terminal", "kitty --class float-term -o background_opacity=0.60")
o.rebind("SUPER + E", "File manager", o.cmd_present("nautilus") and { launch = "nautilus" } or { omarchy = "files" })
o.rebind("SUPER + B", "Browser", { omarchy = "browser" })
o.rebind("SUPER + T", "Telegram", { launch = o.cmd_present("Telegram") and "Telegram" or "telegram-desktop" })
o.rebind("SUPER + S", "System monitor", o.cmd_present("missioncenter") and { launch = "missioncenter" } or { tui = "btop" })
o.rebind("SUPER + SHIFT + E", "Editor", { omarchy = "editor" })

local function optional_app(key, name, program)
  local action = "command -v " .. program .. " >/dev/null && exec omarchy-launch-app -- " .. program
    .. " || omarchy-notification-send " .. o.shell_quote(name) .. " '未找到程序 " .. program .. "，已保留快捷键。'"
  o.rebind(key, name, action)
end
optional_app("SUPER + O", "OBS Studio", "obs")
optional_app("SUPER + P", "KeePassXC", "keepassxc")

-- Recover the two Omarchy actions that used to occupy O and S.
o.rebind("SUPER + CTRL + ALT + O", "Pop window out (float & pin)", "omarchy-hyprland-window-pop")
o.rebind("SUPER + CTRL + ALT + U", "Toggle scratchpad", hl.dsp.workspace.toggle_special("scratchpad"))

-- Super+Shift+Space, Super+Ctrl+A/E/V/W already operate the bar, audio,
-- emoji, clipboard and background picker in the stock bindings.
o.rebind("SUPER + SPACE", "Application launcher", { menu = "apps" })
o.rebind("SUPER + " .. slash, "Omarchy menu", { menu = "root" })
o.rebind("SUPER + CTRL + SPACE", "Quick controls", { menu = "toggle" })
o.rebind("SUPER + CTRL + comma", "Settings", { menu = "setup" })
o.rebind("SUPER + ALT + SPACE", "Toggle dock", desktop .. "dock")
o.rebind("SUPER + SHIFT + " .. slash, "Keybindings", { menu = "learn.keybindings" })
o.rebind("SUPER + CTRL + ALT + " .. slash, "Monitor scaling up", "omarchy-hyprland-monitor-scaling up")
o.rebind("SUPER + CTRL + ALT + K", "Tmux keybindings", "omarchy-menu-tmux-keybindings")
hl.unbind("SUPER + SHIFT + CTRL + SPACE") -- Theme menu remains on Super+Ctrl+T.

o.rebind("SUPER + N", "Notification history", { ipc = "notifications.showHistory" })
o.rebind("SUPER + SHIFT + N", "Dismiss current notification", { ipc = "notifications.dismissOne" })
o.rebind("SUPER + CTRL + SHIFT + N", "Toggle do not disturb", { ipc = "notifications.toggleDnd" })
o.rebind("SUPER + ALT + N", "Invoke latest notification", { ipc = "notifications.invokeLast" })
o.rebind("SUPER + CTRL + ALT + N", "Control notifications with keyboard", { ipc = "notifications.keyboard" })
hl.unbind("SUPER + ALT + comma")
hl.unbind("SUPER + CTRL + ALT + comma")

-- Session controls. Only an explicit confirmation can request logout.
hl.unbind("CTRL + ALT + DELETE")
o.rebind("SUPER + SHIFT + Q", "Confirm logout", desktop .. "logout")
o.rebind("SUPER + CTRL + Delete", "Session menu", { menu = "system" })
o.rebind("SUPER + SHIFT + Delete", "Toggle laptop display", "omarchy-hyprland-monitor-internal toggle")
o.rebind("SUPER + ESCAPE", "Lock system", "omarchy-system-lock", { dont_inhibit = true })
o.rebind("SUPER + CTRL + ESCAPE", "Toggle application shortcut grabs", function()
  local disabled = not hl.get_config("binds.disable_keybind_grabbing")
  hl.config({ binds = { disable_keybind_grabbing = disabled } })
  local message = disabled and "已恢复桌面快捷键，应用暂时无法接管" or "已允许应用接管快捷键"
  hl.exec_cmd("omarchy-notification-send --transient " .. o.shell_quote(message))
end, { dont_inhibit = true })
o.rebind("SUPER + SHIFT + P", "Turn off displays", function()
  -- Let the initiating keystroke finish before turning the displays off.
  hl.timer(function()
    hl.dispatch(hl.dsp.dpms({ action = "disable" }))
  end, { timeout = 500, type = "oneshot" })
end)

-- Keep Workshop playback separate from the standard wallpaper picker.
o.rebind("SUPER + SHIFT + W", "Next background", "omarchy-theme-bg-next")
o.rebind("SUPER + ALT + SHIFT + W", "Previous background", desktop .. "previous")
o.rebind("SUPER + CTRL + SHIFT + W", "Random background", desktop .. "random")
o.rebind("SUPER + CTRL + ALT + W", "Wallpaper Engine", { panel = "lbarto12.omarchy-wpe" })
o.rebind("SUPER + CTRL + ALT + D", "Toggle desktop icons", desktop .. "icons")
o.rebind("SUPER + CTRL + SHIFT + T", "Toggle light and dark mode",
  "omarchy-theme-mode toggle || omarchy-notification-send '无法切换明暗模式，请检查当前主题是否支持两种模式。'")
o.rebind("SUPER + CTRL + ALT + SHIFT + W", "Toggle weather", "omarchy-notification-weather")
o.rebind("SUPER + CTRL + ALT + SHIFT + D", "Calendar", { panel = "omarchy.clock" })

-- Region selection, cancellation and annotation are native Omasnap operations.
local region = "omarchy-capture-screenshot region --editor=overlay"
local copy = "omarchy-capture-screenshot region copy"
o.rebind("PRINT", "Edit screenshot of all displays", capture .. "all")
o.rebind("SHIFT + PRINT", "Edit screenshot of region", region)
o.rebind("CTRL + PRINT", "Copy screenshot of region", copy)
o.rebind("ALT + PRINT", "Interactive screenshot", "omarchy-capture-screenshot smart")
o.rebind("SUPER + PRINT", "Save and copy active window", capture .. "window")
o.rebind("SUPER + SHIFT + S", "Edit screenshot of region", region)
o.rebind("SUPER + CTRL + S", "Copy screenshot of region", copy)
o.rebind("SUPER + CTRL + ALT + C", "Screen recording",
  "omarchy-capture-screenrecording --stop-recording || omarchy-menu toggle trigger.capture.screenrecord")
o.rebind("SUPER + CTRL + ALT + S", "Share", { menu = "share" })
o.rebind("SUPER + CTRL + ALT + P", "Color picker", "omarchy-capture-color")

-- The other XF86 keys already use Omarchy's locked, correctly repeating actions.
o.rebind("XF86AudioStop", "Stop media", desktop .. "stop", { locked = true })
