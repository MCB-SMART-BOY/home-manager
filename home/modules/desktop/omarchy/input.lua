local ws = require("hypr.actions.workspaces")
local switcher = require("hypr.actions.switcher")

hl.config({
  input = {
    kb_layout = "us,dk,eu", kb_variant = "intl", kb_options = "ctrl:swapcaps",
    repeat_rate = 50, repeat_delay = 300, numlock_by_default = true,
    follow_mouse = 1, sensitivity = 0, accel_profile = "flat",
    touchpad = {
      tap_to_click = true, natural_scroll = true, clickfinger_behavior = true,
      disable_while_typing = true, drag_3fg = 0,
    },
  },
  gestures = { scrolling = { move_snap_cursor = false } },
})

-- This laptop exposes separate mouse and touchpad devices under the same HID.
hl.device({ name = "3030443150435341:00-093a:4f01-touchpad", sensitivity = 0.2, accel_profile = "adaptive" })

-- Keep AltGr for text input on all three layouts. Preserve terminal Ctrl+Space.
hl.unbind("ALT + SPACE")
hl.unbind("ALT + Alt_R")
hl.unbind("ISO_Level3_Shift")
if o.dictation_installed() then
  o.rebind("SUPER + ALT + D", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("SUPER + SHIFT + D", "Start dictation (hold)", "omarchy-dictation start",
    "Stop dictation (release)", "omarchy-dictation stop")
end

-- A swipe up brings in the workspace below. The same bounds apply to keys,
-- wheel and gestures, including empty slots. Native r+1 can leave the block.
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })
hl.gesture({ fingers = 3, direction = "up", action = function() ws.step(1) end })
hl.gesture({ fingers = 3, direction = "down", action = function() ws.step(-1) end })
hl.gesture({ fingers = 4, direction = "up", action = switcher.overview })
hl.gesture({ fingers = 4, direction = "down", action = switcher.overview })
