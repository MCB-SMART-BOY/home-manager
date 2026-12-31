-- Keep the ordering fixed while Tab is held. Only the last choice enters
-- history, even when cycling through several workspaces or monitors.
local M = {}
local cycle, view
local history, serial, pending = {}, 0, nil
local namespace = "mcb-window-view"
local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local qml = config .. "/hypr/overview/shell.qml"

local function remember(w)
  if w and w.workspace and not w.workspace.special then
    serial = serial + 1
    history[w.address] = serial
  end
end

hl.on("window.active", function(w)
  pending = nil
  if cycle or not w then return end
  local visit = { address = w.address }
  pending = visit
  hl.timer(function()
    local current = hl.get_active_window()
    if not cycle and pending == visit and current and current.address == visit.address then
      remember(current)
      pending = nil
    end
  end, { timeout = 500, type = "oneshot" })
end)
hl.on("window.close", function(w)
  if w then history[w.address] = nil end
end)

-- One short-lived Quickshell configuration, separate from omarchy-shell.
-- Query again when QML starts, since Alt may have been released meanwhile.
function o.niri_view_sync()
  local current = hl.get_active_window()
  local address = view and view.address or (current and current.address) or ""
  hl.dispatch(hl.dsp.event(namespace .. " " .. (view and view.mode or "close") .. " " .. address))
end

local function hide()
  if not view then return end
  view = nil
  o.niri_view_sync()
end

local function show(mode)
  if o.cmd_missing("qs") or o.cmd_missing(qml) then
    if mode == "overview" then hl.exec_cmd(o.notify("Window overview unavailable")) end
    return
  end
  local current = hl.get_active_window()
  view = { mode = mode, address = current and current.address }
  o.niri_view_sync()
  hl.exec_cmd("qs --no-duplicate --path " .. o.shell_quote(qml))
  local requested = view
  hl.timer(function()
    if view == requested and #hl.get_layers({ namespace = namespace }) == 0 then
      hide()
      if mode == "overview" then hl.exec_cmd(o.notify("Window overview did not start")) end
    end
  end, { timeout = 2000, type = "oneshot" })
end

hl.on("config.unload", hide)

local function focus(w)
  hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
  if w.floating then
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w }))
  end
end

local selection
function o.niri_view_select(address)
  if not view or view.mode ~= "overview" then return end
  if address and address:match("^0x%x+$") then selection = address end
  hide()
end

-- A layer with exclusive keyboard focus restores its previous client as
-- it closes. Wait until that has happened before switching to our choice.
hl.on("layer.closed", function(layer)
  if layer.namespace ~= namespace then return end
  -- Quickshell remaps the preview layer when cycling onto another display.
  if view and view.mode == "preview" then return end
  local address = selection
  selection, view = nil, nil
  if not address then return end
  hl.timer(function()
    local w = hl.get_window("address:" .. address)
    if w and w.mapped and not w.hidden and w.workspace and not w.workspace.special then
      focus(w)
    end
  end, { timeout = 1, type = "oneshot" })
end)

local function finish()
  if not cycle then return end
  cycle = nil
  remember(hl.get_active_window())
  hide()
end

-- This observes only modifier state during a switch. In particular it
-- never registers a bare Alt, AltGr, Control or Super binding.
local function held(scope)
  local super = hl.is_key_down("Super_L") or hl.is_key_down("Super_R")
  if scope == "all" then
    return super and (hl.is_key_down("Control_L") or hl.is_key_down("Control_R"))
  end
  return (scope == "output" or super)
    and (hl.is_key_down("Alt_L") or hl.is_key_down("Meta_L") or hl.is_key_down("Alt_R"))
end

hl.on("input.keyboard.key", function(_, _, state)
  if state ~= 0 or not cycle then return end
  local active = cycle
  -- is_key_down changes after Hyprland returns from the event callback.
  hl.timer(function()
    if cycle == active and not held(active.scope) then finish() end
  end, { timeout = 1, type = "oneshot" })
end)

local function start(scope, step)
  local current, monitor = hl.get_active_window(), hl.get_active_monitor()
  if not monitor or (scope == "app" and not current) then return end
  pending = nil
  remember(current)
  local list = {}
  for _, w in ipairs(hl.get_windows({ mapped = true })) do
    local ws = w.workspace
    if not w.hidden and ws and not ws.special and w.monitor
      and (scope == "all" or (scope == "output" and w.monitor.id == monitor.id)
        or (scope == "app" and current.workspace and ws.id == current.workspace.id
          and current.class ~= "" and w.class == current.class)) then
      local index = w.focus_history_id
      local rank = history[w.address] or (index and index >= 0 and -index) or -math.huge
      list[#list + 1] = { address = w.address, rank = rank }
    end
  end
  if #list == 0 or (#list == 1 and current and list[1].address == current.address) then return end
  table.sort(list, function(a, b)
    if a.rank == b.rank then return a.address < b.address end
    return a.rank > b.rank
  end)
  local index = current and list[1].address == current.address and 1 or (step > 0 and 0 or 1)
  cycle = { scope = scope, list = list, index = index }
  local active = cycle
  hl.timer(function()
    if cycle ~= active then return end
    if held(scope) then show("preview") else finish() end
  end, { timeout = 140, type = "oneshot" })
end

local function advance(scope, step)
  if view and view.mode == "overview" then return end
  if cycle and cycle.scope ~= scope then finish() end
  if not cycle then start(scope, step) end
  if not cycle then return end
  for _ = 1, #cycle.list do
    cycle.index = (cycle.index - 1 + step) % #cycle.list + 1
    local target = cycle.list[cycle.index].address
    local w = hl.get_window("address:" .. target)
    if w and w.mapped and not w.hidden and w.workspace and not w.workspace.special then
      focus(w)
      if view then
        view.address = target
        o.niri_view_sync()
      end
      return
    end
  end
  finish()
end

function M.overview()
  if view and view.mode == "overview" then return hide() end
  finish()
  show("overview")
end

hl.unbind("SUPER + SHIFT + TAB")
hl.unbind("CTRL + ALT + TAB")
hl.unbind("CTRL + ALT + SHIFT + TAB")
o.rebind("SUPER + TAB", "Window overview", M.overview)
local function bind(keys, scope, description)
  o.rebind(keys .. " + TAB", "Next recent window · " .. description, function() advance(scope, 1) end)
  o.rebind(keys .. " + SHIFT + TAB", "Previous recent window · " .. description, function() advance(scope, -1) end)
end
bind("ALT", "output", "current monitor")
bind("SUPER + ALT", "app", "same app on workspace")
bind("SUPER + CTRL", "all", "all monitors")

return M
