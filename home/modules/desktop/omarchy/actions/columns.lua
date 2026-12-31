-- Hyprland 0.57 scrolling. Layout indexes are zero-based, Lua arrays are not.
-- Read the layout again after each dispatch. It is a snapshot, not a live list.
local M = {}
local dsp = hl.dsp

local function column(w)
  if not w or not w.mapped or w.floating then return end
  local l = w.layout
  if l and l.name == "scrolling" and l.column then
    return l.column, l.index_in_column + 1
  end
end

local function focus(w)
  if not w or not w.mapped then return false end
  if not w.active then hl.dispatch(dsp.focus({ window = w })) end
  return w.active
end

local function layout(message)
  hl.dispatch(dsp.layout(message))
end

local function set_width(width)
  layout(("colresize %.8f"):format(width))
end

-- The "move" command can focus the center column as a side effect.
local function translate(w, offset)
  if math.abs(offset) >= 1 and w.active then
    layout(("move %+.1f"):format(offset))
    focus(w)
  end
end

-- Only consume a known singleton immediately to the right of the destination.
-- If a rule or another layout intervenes, leave the windows in separate columns.
local function append(first, other)
  if not focus(first) or not first.workspace or not other.workspace or first.workspace.id ~= other.workspace.id then return false end
  local a, b = column(first), column(other)
  if not a or not b or b.index ~= a.index + 1 or #b.windows ~= 1 or b.windows[1] ~= other then return false end
  layout("consume")
  local merged = column(first)
  return merged and merged.windows[#merged.windows] == other
end

local function movable(w)
  return w.mapped and not w.pinned and w.workspace and w.fullscreen == 0 and not w.floating
end

-- The scrolling layout splits space at the midpoint of each pair of frames.
-- A relative resize of row i > 1 changes its upper boundary. Shift boundaries
-- that free space first, then let the other rows take the freed space.
local function heights(rows)
  local top = rows[1].at.y
  local bottom = rows[#rows].at.y + rows[#rows].size.y
  local total, bounds = bottom - top, { [0] = 0, [#rows] = bottom - top }
  for i = 1, #rows - 1 do
    bounds[i] = (rows[i].at.y + rows[i].size.y + rows[i + 1].at.y) / 2 - top
  end
  return total, bounds
end

local function proportions(rows)
  local total, bounds = heights(rows)
  if total <= 0 or #rows < 2 then return end
  local cuts = {}
  for i = 1, #rows - 1 do cuts[i] = bounds[i] / total end
  return cuts
end

local function apply_heights(rows, cuts)
  if not cuts or #cuts ~= #rows - 1 or #rows > 10 then return end
  local total, bounds = heights(rows)
  local delta = {}
  for i, cut in ipairs(cuts) do delta[i] = bounds[i] - total * cut end
  local function resize(i)
    hl.dispatch(dsp.window.resize({ window = rows[i + 1], x = 0, y = delta[i], relative = true }))
  end
  for i = 1, #cuts do if delta[i] >= 1 then resize(i) end end
  for i = #cuts, 1, -1 do if delta[i] <= -1 then resize(i) end end
end

-- Use compositor window objects, never a class/title match. Moving a native
-- group transports all its members, so detach the active tab for single moves.
function M.move_to(workspace_id, whole)
  local w = hl.get_active_window()
  if not w or not w.workspace or w.workspace.special or w.pinned or not workspace_id or workspace_id <= 0
    or w.workspace.id == workspace_id then return end
  local c = column(w)
  local rows = whole and c and c.windows or { w }
  local target = hl.get_workspace(workspace_id)
  if target and hl.get_config("group.group_on_movetoworkspace") and #target:get_groups() > 0 then return end
  local cuts
  if #rows > 1 then
    if target and (target.tiled_layout ~= "scrolling" or target.has_fullscreen) then return end
    for _, row in ipairs(rows) do
      if not movable(row) or row.workspace.id ~= w.workspace.id then return end
    end
    cuts = proportions(rows)
  end
  if not whole and w.group then
    if w.group.locked or w.fullscreen ~= 0 then return end
    w.group:remove(w)
    if w.group then return end
  end
  for i, row in ipairs(rows) do
    -- The first window establishes the destination. Each further window
    -- opens immediately after it while the first stays focused.
    if i > 1 and not focus(rows[1]) then break end
    hl.dispatch(dsp.window.move({ workspace = tostring(workspace_id), window = row, follow = i == 1 }))
    if not row.workspace or row.workspace.id ~= workspace_id then break end
    if i > 1 and not append(rows[1], row) then break end
  end
  if w.workspace and w.workspace.id == workspace_id then
    focus(w)
  end
  local first = rows[1]
  if c and first.workspace and first.workspace.id == workspace_id and first.fullscreen == 0 then
    local dest = column(first)
    if not dest or #dest.windows ~= #rows or not focus(w) then return end
    for i, member in ipairs(dest.windows) do
      if member ~= rows[i] then return end
    end
    if math.abs(dest.width - c.width) > 0.00001 then
      -- Newly moved columns start at default width. After shrinking one,
      -- keep its right edge in place so the preceding column stays in view.
      local right = first.at.x + first.size.x
      set_width(c.width)
      if dest.index > 0 and dest.width > c.width then
        translate(w, right - first.at.x - first.size.x)
      end
    end
    apply_heights(dest.windows, cuts)
  end
end

function M.edge(last, move)
  local w = hl.get_active_window()
  local c = column(w)
  if not c then return end
  local dest = c
  for _, other in ipairs(w.workspace:get_windows()) do
    local candidate = column(other)
    if candidate and (last and candidate.index > dest.index or not last and candidate.index < dest.index) then
      dest = candidate
    end
  end
  if not move then
    if dest.index ~= c.index then
      local best = dest.windows[1]
      for _, row in ipairs(dest.windows) do
        if row.focus_history_id >= 0 and (best.focus_history_id < 0 or row.focus_history_id < best.focus_history_id) then
          best = row
        end
      end
      focus(best)
    end
    return
  end
  for _ = 1, math.abs(dest.index - c.index) do
    if not w.active then break end
    layout(last and "swapcol r" or "swapcol l")
  end
end

function M.vertical(down, move, edge)
  local w = hl.get_active_window()
  local c, i = column(w)
  if not c then return end
  local group = #c.windows == 1 and w.group
  local count = group and group.size or #c.windows
  if group then i = group.current_index end
  local goal = edge and (down and count or 1) or i + (down and 1 or -1)
  if goal == i or goal < 1 or goal > count then return end
  if group then
    if move then
      hl.dispatch(dsp.group.move_window({ forward = down }))
    else
      hl.dispatch(dsp.group.active({ index = goal }))
    end
  elseif move then
    hl.dispatch(dsp.window.swap({ target = c.windows[goal] }))
  else
    focus(c.windows[goal])
  end
end

local function preset(ratio, mode)
  if mode == "grow" then return ratio + 0.1 end
  if mode == "shrink" then return ratio - 0.1 end
  local steps = mode == "prev" and { 2/3, 1/2, 1/3 } or { 1/3, 1/2, 2/3 }
  for _, step in ipairs(steps) do
    if (mode == "prev" and ratio > step + 0.005) or (mode == "next" and ratio < step - 0.005) then
      return step
    end
  end
  return steps[1]
end

function M.height(mode)
  local w = hl.get_active_window()
  local c, index = column(w)
  if not c or #c.windows < 2 or not movable(w) then return end
  local rows, n = c.windows, #c.windows
  local total, bounds = heights(rows)
  if total <= 0 or n > 10 then return end
  local ratio = (bounds[index] - bounds[index - 1]) / total
  local share = mode == "reset" and 1/n or math.max(0.1, math.min(1 - (n - 1) * 0.1, preset(ratio, mode)))
  local cuts = {}
  for i = 1, n - 1 do
    local others = i >= index and i - 1 or i
    cuts[i] = others * (1 - share) / (n - 1) + (i >= index and share or 0)
  end
  apply_heights(rows, cuts)
end

local prior_width = {}
hl.on("window.close", function(w)
  if w and w.stable_id then prior_width[w.stable_id] = nil end
end)

function M.maximize()
  local w = hl.get_active_window()
  local c = column(w)
  if not c or not movable(w) then return end
  local saved
  local before = c.width < 0.99999 and { width = c.width, x = w.at.x, workspace = w.workspace.id, monitor = w.monitor } or nil
  for _, row in ipairs(c.windows) do
    for _, member in ipairs(row.group and row.group.members or { row }) do
      saved = saved or prior_width[member.stable_id]
      prior_width[member.stable_id] = before
    end
  end
  set_width(before and 1 or saved and saved.width or 0.5)
  if not before and saved and saved.workspace == w.workspace.id and saved.monitor == w.monitor
    and saved.x >= w.monitor.x and saved.x + w.size.x <= w.monitor.x + w.monitor.mode.width then
    translate(w, saved.x - w.at.x)
  end
end

-- Track only groups created here. Never dismantle a pre-existing group or
-- one whose ownership cannot be verified after a reload.
local tabbed = {}
function M.tabs()
  local w = hl.get_active_window()
  local c = column(w)
  if not c or not movable(w) then return end
  local original_x = w.at.x
  if w.group then
    local g = w.group
    local key = tostring(g)
    local saved = tabbed[key]
    if #c.windows ~= 1 or g.locked or not saved or g ~= saved.group then return end
    local members = g.members
    for _, member in ipairs(members) do
      if not movable(member) or member.workspace.id ~= w.workspace.id then return end
    end
    if #members > 1 then hl.dispatch(dsp.group.active({ index = 1 })) end
    local first = members[1]
    if not first.active then return end
    for i = 2, #members do
      g:remove(members[i])
      if not append(first, members[i]) then return end
    end
    if g.size == 1 and first.group == g and focus(first) then hl.dispatch(dsp.group.toggle()) end
    tabbed[key] = nil
    focus(w)
    apply_heights(members, saved.cuts)
  else
    local rows = c.windows
    if #rows < 2 then return end
    for _, row in ipairs(rows) do
      if row.group or not movable(row) then return end
    end
    local cuts = proportions(rows)
    if not focus(rows[1]) then return end
    hl.dispatch(dsp.group.toggle())
    local g = rows[1].group
    if not g then return end
    if g.locked or g.denied then
      hl.dispatch(dsp.group.toggle())
      focus(w)
      return
    end
    for key, item in pairs(tabbed) do
      if not item.group.size then tabbed[key] = nil end
    end
    tabbed[tostring(g)] = { group = g, cuts = cuts }
    for i = 2, #rows do
      if not pcall(g.add, g, rows[i], i) or rows[i].group ~= g then break end
    end
    focus(w)
  end
  translate(w, original_x - w.at.x)
end

-- "fit visible" resizes columns. Translate the tape by the offset between
-- the fully visible span and the usable monitor center instead.
function M.center_visible()
  local w = hl.get_active_window()
  if not column(w) or not w.monitor then return end
  local m = w.monitor
  local left, right = m.x + m.reserved.left, m.x + m.mode.width - m.reserved.right
  local start, finish
  for _, other in ipairs(w.workspace:get_windows()) do
    if column(other) and not other.hidden and (not other.group or other.group.current == other) then
      local x1, x2 = other.at.x, other.at.x + other.size.x
      if x1 >= left and x2 <= right then
        start = math.min(start or x1, x1)
        finish = math.max(finish or x2, x2)
      end
    end
  end
  if not start then return end
  translate(w, (left + right - start - finish) / 2)
end

return M
