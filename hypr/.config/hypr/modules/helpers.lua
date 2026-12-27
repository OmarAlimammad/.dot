-- helpers.lua — Helpers the keybinds use: bind(), layout checks, and getting around the
-- vertical workspace stack and the scratchpad. They are global (no "local")
-- so binds.lua can use them.

mainMod = "SUPER"

local actions = {}   -- what each bind does, by its description
function bind(keys, action, desc, opts)
  opts = opts or {}
  opts.description = desc
  actions[desc] = action
  return hl.bind(keys, action, opts)
end

-- Do what a bind does without its key: Enter on one in the menu (Menus.qml).
function press(desc)
  local action = actions[desc]
  if type(action) == "function" then action() elseif action then hl.dispatch(action) end
end

-- A bind for a mouse button that changes the focus. While any button is held,
-- Hyprland gives the focus back to the window that was under the pointer, so
-- acting on the press would scroll the view but leave the old window active.
-- So: the press only remembers the active window, the release does the work.
function bind_button(keys, dsp, desc)
  local from
  hl.bind(keys, function()
    local w = hl.get_active_window()
    from = w and w.address
  end)
  bind(keys, function()
    local w = hl.get_active_window()
    if from and w and w.address ~= from then
      hl.dispatch(hl.dsp.focus({ window = "address:" .. from }))
    end
    if type(dsp) == "function" then dsp() else hl.dispatch(dsp) end
  end, desc, { release = true })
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

-- Quote a string for the shell: 'it'\''s' survives any characters.
local function shell_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- A short message in the OSD ("Layout · dwindle"), see scripts/osd.sh
function notify(title, body)
  hl.dispatch(hl.dsp.exec_cmd(scripts .. "osd.sh show " .. shell_quote(title .. " · " .. body)))
end

-- Escape hatch: flip between scrolling and dwindle
function toggle_layout()
  local next_layout = is_scrolling() and "dwindle" or "scrolling"
  hl.config({ general = { layout = next_layout } })
  notify("Layout", next_layout)
  refresh_layout_icon()
end

-- The settings panel shows the active workspace's layout: tell quickshell
-- when it changes (a workspace switch it notices by itself).
function refresh_layout_icon()
  hl.dispatch(hl.dsp.exec_cmd("qs ipc call bar refresh"))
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
local WORKSPACE_ANIM = { leaf = "workspaces", enabled = true, speed = 3, bezier = "decel", style = "slidefadevert 20%" }

function on_scratch()
  local ws = hl.get_active_workspace()
  return ws ~= nil and ws.name == "scratch"
end

function go(target)
  if on_scratch() then
    hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "decel", style = "fade" })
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

-- The mouse wheel (SUPER + wheel, and the wheel over the bar's
-- workspaces) steps through 1 … MAX_WS, empty or not, like U / I. The
-- scratchpad is skipped (down from it goes to 1), and it stops at the ends
-- instead of wrapping around.
local function step_target(dir)
  if on_scratch() then return dir > 0 and 1 or nil end
  local ws = hl.get_active_workspace()
  local id = ws and ws.id
  if id and id >= 1 and id + dir >= 1 and id + dir <= MAX_WS then return id + dir end
end

function step_workspace(dir)
  local target = step_target(dir)
  if target then go(target) end
end

-- SUPER + SHIFT + wheel: the same steps, taking the active window along.
function step_window(dir)
  local target = step_target(dir)
  if target and hl.get_active_window() then
    hl.dispatch(hl.dsp.window.move({ workspace = target }))
  end
end

-- Scratchpad: a normal workspace named "scratch", not an overlay, so nothing
-- shows (or gets dimmed) behind it. Always exists, so the bar always shows it.
hl.workspace_rule({ workspace = SCRATCH, persistent = true })

-- Workspaces 1 … MAX_WS always exist too, empty or not: the bar shows all of
-- them, the keys and the wheel go to all of them, and so does the overview.
for i = 1, MAX_WS do
  hl.workspace_rule({ workspace = tostring(i), persistent = true })
end
