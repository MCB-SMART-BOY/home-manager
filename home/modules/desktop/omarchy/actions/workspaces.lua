-- Slots are local to a physical monitor. Let Omarchy keep ownership of IDs
-- and handle hotplug, but never wrap or skip empty slots while navigating.
local M = {}
local columns = require("hypr.actions.columns")
local slots = o.workspaces
local function local_slot()
  local m, w = hl.get_active_monitor(), hl.get_active_workspace()
  if not m or not w or w.special then return end
  local slot = w.id - slots.workspace_id(m, 1) + 1
  if slot < 1 or slot > slots.slots then return end
  return slot
end

function M.target(slot, object)
  local m = hl.get_active_monitor()
  if not m or slot < 1 or slot > slots.slots then return end
  if not object then
    hl.dispatch(slots.focus(slot))
    return
  end
  local id = slots.workspace_id(m, slot)
  local target = hl.get_workspace(id)
  -- A guest from another output can temporarily own a slot during hotplug.
  if target and (not target.monitor or target.monitor.name ~= m.name) then return end
  columns.move_to(id, object == "column")
end

function M.step(delta, object)
  local slot = local_slot()
  if slot then M.target(slot + delta, object) end
end

-- IDs are fixed destinations. Explicit Ctrl+Page swaps their contents only.
-- Do not renumber a guest: Omarchy remembers its original output by ID.
local function has_guest(a, b)
  local path = require("default.hypr.paths").state_home .. "/omarchy/monitors/workspaces-merged"
  local f = io.open(path, "r")
  if not f then return false end
  local found = false
  for line in f:lines() do
    local id = tonumber(line:match("^(%d+)"))
    if id == a or id == b then found = true; break end
  end
  f:close()
  return found
end

local function renumber(w, id)
  if hl.get_workspace(id) then return false end
  hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(w.id), id = id }))
  return w.id == id
end

function M.reorder(delta)
  local slot = local_slot()
  if not slot or slot + delta < 1 or slot + delta > slots.slots then return end
  local current = hl.get_active_workspace()
  local from, to = current.id, current.id + delta
  local other = hl.get_workspace(to)
  if current.is_persistent or current.is_empty or has_guest(from, to) then return end
  if not other then return renumber(current, to) end
  if other.is_persistent or not other.monitor or other.monitor.name ~= current.monitor.name then return end
  -- change_id only accepts free IDs. Re-read after each synchronous change
  -- and undo intermediate renumbering if a dispatcher rejects a step.
  local temp = 10001
  while hl.get_workspace(temp) do temp = temp + 1 end
  if not renumber(other, temp) then return end
  if not renumber(current, to) then
    renumber(other, to)
  elseif not renumber(other, from) then
    if renumber(current, from) then renumber(other, to) end
  end
end

function M.monitor(offset, object)
  local m, here = hl.get_monitor(offset), hl.get_active_monitor()
  if not m or not here or m.name == here.name then return end
  if object == "workspace" then
    hl.dispatch(slots.move_to_monitor(m.name))
  elseif not object then
    hl.dispatch(hl.dsp.focus({ monitor = m.name }))
  elseif m.active_workspace then
    columns.move_to(m.active_workspace.id, object == "column")
  end
end

return M
