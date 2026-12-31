local columns = require("hypr.actions.columns")
local dsp = hl.dsp
local function repeat_key(chord, label, action)
  o.rebind("SUPER + " .. chord, label, action, { repeating = true })
end

for _, right in ipairs({ false, true }) do
  local side, dir = right and "right" or "left", right and "r" or "l"
  for _, key in ipairs({ right and "L" or "H", side:upper(), "mouse_" .. side }) do
    repeat_key(key, "Focus column " .. side, dsp.layout("focus " .. dir))
    repeat_key("SHIFT + " .. key, "Move column " .. side, dsp.layout("swapcol " .. dir))
  end
  local edge = right and "End" or "Home"
  local which = right and "last" or "first"
  repeat_key(edge, "Focus " .. which .. " column", function() columns.edge(right, false) end)
  repeat_key("SHIFT + " .. edge, "Move column to " .. which, function() columns.edge(right, true) end)
  repeat_key("ALT + " .. edge, "Focus " .. which .. " row", function() columns.vertical(right, false, true) end)
end

for _, down in ipairs({ false, true }) do
  local label = down and "down" or "up"
  for _, key in ipairs({ down and "DOWN" or "UP", down and "ALT + J" or "ALT + K" }) do
    repeat_key(key, "Focus window " .. label .. " in column", function() columns.vertical(down, false) end)
    repeat_key("SHIFT + " .. key, "Move window " .. label .. " in column", function() columns.vertical(down, true) end)
  end
end

o.rebind("SUPER + code:34", "Consume or expel window left", dsp.layout("consume_or_expel prev"))
o.rebind("SUPER + code:35", "Consume or expel window right", dsp.layout("consume_or_expel next"))
o.rebind("SUPER + W", "Toggle stacked / tabbed column", columns.tabs)
o.rebind("SUPER + C", "Center column", dsp.layout("center"))
o.rebind("SUPER + CTRL + C", "Center fully visible columns", columns.center_visible)
o.rebind("SUPER + V", "Toggle floating / tiled", dsp.window.float({ action = "toggle" }))
o.rebind("SUPER + SHIFT + V", "Focus other layer", function()
  local w = hl.get_active_window()
  if w then hl.dispatch(dsp.focus({ window = w.floating and "tiled" or "floating" })) end
end)
o.rebind("SUPER + CTRL + F", "Maximize / restore column", columns.maximize)
o.rebind("SUPER + ALT + F", "Expand column to free space", dsp.layout("fit expand"))
o.rebind("SUPER + M", "Maximize window to edges", dsp.window.fullscreen({ mode = "maximized" }))

repeat_key("R", "Next column width", dsp.layout("colresize +conf"))
repeat_key("SHIFT + R", "Previous column width", dsp.layout("colresize -conf"))
repeat_key("ALT + R", "Next window height", function() columns.height("next") end)
repeat_key("ALT + SHIFT + R", "Previous window height", function() columns.height("prev") end)
o.rebind("SUPER + CTRL + R", "Balance row heights", function() columns.height("reset") end)
for _, grow in ipairs({ false, true }) do
  local key = grow and "code:21" or "code:20"
  local label = grow and "Increase" or "Decrease"
  repeat_key(key, label .. " column width 10%", dsp.layout(grow and "colresize +0.1" or "colresize -0.1"))
  repeat_key("ALT + " .. key, label .. " row height 10%", function() columns.height(grow and "grow" or "shrink") end)
  for _, mods in ipairs({ "SHIFT", "SHIFT + ALT", "CTRL", "CTRL + SHIFT" }) do
    hl.unbind("SUPER + " .. mods .. " + " .. key)
  end
end

-- Keep Omarchy-specific actions accessible outside the primary navigation keys.
hl.unbind("SUPER + ALT + L")
o.rebind("SUPER + CTRL + ALT + L", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")
o.rebind("SUPER + CTRL + ALT + SHIFT + L", "Previous layout", "omarchy-hyprland-workspace-layout-toggle back")
o.rebind("SUPER + CTRL + ALT + M", "Minimize window", "omarchy-hyprland-window-minimize")
o.rebind("SUPER + CTRL + ALT + H", "Capture menu", { menu = "capture" })
o.rebind("SUPER + CTRL + ALT + Y", "Set reminder", { menu = "reminder-set" })
