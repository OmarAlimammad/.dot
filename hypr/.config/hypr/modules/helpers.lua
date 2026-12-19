-- helpers.lua — Helpers the keybinds use: bind(), layout checks, and getting around the
-- vertical workspace stack and the scratchpad. They are global (no "local")
-- so binds.lua can use them.

mainMod = "SUPER"

function bind(keys, action, desc, opts)
  opts = opts or {}
  opts.description = desc
  return hl.bind(keys, action, opts)
end

-- Some keys do different things in the scrolling and dwindle layouts.
function is_scrolling()
  local ws = hl.get_active_workspace()
  local layout = ws and ws.tiled_layout or hl.get_config("general.layout")
  return layout == "scrolling"
end

function by_layout(scrolling_dsp, other_dsp)
  return function()
    hl.dispatch(is_scrolling() and scrolling_dsp or other_dsp)
  end
end

function notify(title, body)
  hl.dispatch(hl.dsp.exec_cmd(
    "notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd '" .. title .. "' '" .. body .. "'"))
end

-- Escape hatch: flip between scrolling and dwindle
function toggle_layout()
  local next_layout = is_scrolling() and "dwindle" or "scrolling"
  hl.config({ general = { layout = next_layout } })
  notify("Layout", next_layout)
end

-- Workspaces are stacked vertically, with the scratchpad directly above 1:
--
--     scratch   (SUPER + `)
--     1
--     2 …
--
-- Hyprland 0.57 can't place a named workspace in the numeric order, so any switch
-- involving "scratch" would slide in from the top, even when going *down* to 1.
-- So: entering scratch slides down from above (correct), leaving it fades.
SCRATCH = "name:scratch"
MAX_WS  = 5   -- numbered workspaces 1 … MAX_WS; nothing goes past it
local WORKSPACE_ANIM = { leaf = "workspaces", enabled = true, speed = 4, bezier = "easeOutExpo", style = "slidefadevert 20%" }

function on_scratch()
  local ws = hl.get_active_workspace()
  return ws ~= nil and ws.name == "scratch"
end

function go(target)
  if on_scratch() then
    hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "easeOutExpo", style = "fade" })
    hl.dispatch(hl.dsp.focus({ workspace = target }))
    hl.animation(WORKSPACE_ANIM)
  else
    hl.dispatch(hl.dsp.focus({ workspace = target }))
  end
end

-- The workspace above (dir = -1) or below (dir = 1) the current one, or nil
-- at the ends: nothing above the scratchpad, nothing below MAX_WS.
function vertical_target(dir)
  if on_scratch() then return dir > 0 and 1 or nil end
  local ws = hl.get_active_workspace()
  local id = ws and ws.id
  if not id or id < 1 then return nil end
  if dir < 0 then return id == 1 and SCRATCH or id - 1 end
  if id >= MAX_WS then return nil end
  return id + 1
end

-- SUPER + SHIFT + wheel steps through the workspaces that have windows, plus
-- one empty workspace after the last one (to start something new, up to MAX_WS). The
-- scratchpad is skipped, and it stops at the ends instead of wrapping around.
function step_workspace(dir)
  local cur = hl.get_active_workspace()
  local cur_id = cur and cur.id and cur.id > 0 and not cur.special and cur.id or nil

  local list, seen, last = {}, {}, 0
  local function add(id) if not seen[id] then seen[id] = true; table.insert(list, id) end end
  for _, w in ipairs(hl.get_workspaces()) do
    if w.id and w.id > 0 and not w.special and w.windows > 0 then
      add(w.id)
      if w.id > last then last = w.id end
    end
  end
  if last < MAX_WS then add(last + 1) end  -- the always-there empty one
  if cur_id then add(cur_id) end      -- keep our place even on another empty one
  table.sort(list)

  local pos = nil
  for i, id in ipairs(list) do if id == cur_id then pos = i end end

  local target
  if pos == nil then
    -- on the scratchpad: down goes to the first workspace, up does nothing
    if dir > 0 then target = list[1] end
  else
    target = list[pos + dir]          -- nil past either end: stay put
  end
  if target then go(target) end
end

-- Scratchpad: a normal workspace named "scratch", not an overlay, so nothing
-- shows (or gets dimmed) behind it. Always exists, so waybar always shows it.
hl.workspace_rule({ workspace = SCRATCH, persistent = true })
