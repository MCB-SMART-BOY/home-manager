-- Unbind chords in the modifier order used by Omarchy (literal matching).
local ws = require("hypr.actions.workspaces")
local period = require("default.hypr.keyboard").key("PERIOD")
local function bind(key, label, action, repeatable)
  o.rebind("SUPER + " .. key, label, action, { repeating = repeatable == true })
end

for i = 1, o.workspaces.slots do
  local key = "code:" .. (i + 9)
  bind(key, "Focus workspace " .. i, o.workspaces.focus(i))
  bind("SHIFT + " .. key, "Move column to workspace " .. i, function() ws.target(i, "column") end)
  bind("SHIFT + ALT + " .. key, "Move window to workspace " .. i, function() ws.target(i, "window") end)
end
for _, delta in ipairs({ -1, 1 }) do
  local down = delta == 1
  local side = down and "down" or "up"
  local page = down and "code:117" or "code:112"
  for _, key in ipairs({ down and "J" or "K", page, "mouse_" .. side }) do
    local keyboard = key:sub(1, 6) ~= "mouse_"
    bind(key, "Focus workspace " .. side, function() ws.step(delta) end, keyboard)
    bind("SHIFT + " .. key, "Move column to workspace " .. side,
      function() ws.step(delta, "column") end, keyboard)
  end
  bind("SHIFT + ALT + " .. page, "Move window to workspace " .. side,
    function() ws.step(delta, "window") end, true)
  bind("CTRL + " .. page, "Move workspace " .. side, function() ws.reorder(delta) end, true)

  local key, offset = down and period or "comma", down and "+1" or "-1"
  local target = down and "next monitor" or "previous monitor"
  bind(key, "Focus " .. target, function() ws.monitor(offset) end, true)
  bind("SHIFT + " .. key, "Move column to " .. target, function() ws.monitor(offset, "column") end)
  bind("SHIFT + ALT + " .. key, "Move window to " .. target, function() ws.monitor(offset, "window") end)
  bind("CTRL + SHIFT + " .. key, "Move workspace to " .. target, function() ws.monitor(offset, "workspace") end)
end

-- Avoid alternate arrows that reverse the window/workspace modifier hierarchy.
for _, arrow in ipairs({ "LEFT", "RIGHT", "UP", "DOWN" }) do
  hl.unbind("SUPER + SHIFT + ALT + " .. arrow)
  hl.unbind("SUPER + SHIFT + CTRL + " .. arrow)
end
bind("code:49", "Return to last workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))
bind("CTRL + ALT + code:49", "Toggle Quake console", hl.dsp.workspace.toggle_special("qconsole"))
