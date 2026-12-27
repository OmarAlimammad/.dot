-- opened.lua — the files you really opened, for the search bar (files.sh): what
-- the editor remembers (nvim's shada file) and what apps wrote down (the
-- desktop's list of recent files). Only reads. One line for each that is still
-- there: "<when>\t<path from home>\t<d or f>\t<changed>".
--   nvim --clean --headless -i NONE -l opened.lua

local home = vim.uv.os_homedir() .. "/"
local seen = {}
local function add(path, when)
  local real = vim.uv.fs_realpath(path)      -- ~/.config/… is ~/.dot/… here
  if not real or real:sub(1, #home) ~= home then return end
  real = real:sub(#home + 1)
  if real:find("[\n\t]") or real:find("^%.local/") or real:find("^%.cache/") or real:find("%.git/") then return end
  seen[real] = math.max(seen[real] or 1, when)
end

pcall(function()
  local list = vim.fn.msgpackparse(vim.fn.readblob(vim.fn.stdpath("state") .. "/shada/main.shada"))
  -- four in a row: the kind, when, its length, what
  for i = 1, #list, 4 do
    local what = list[i + 3]
    if type(what) == "table" and type(what.f) == "string" then add(what.f, list[i + 1]) end
  end
end)

pcall(function()
  local zone = os.time(os.date("!*t", 86400 * 2)) - 86400 * 2      -- os.time takes local time
  for line in io.lines(home .. ".local/share/recently-used.xbel") do
    local path = line:match('<bookmark href="file://([^"]*)"')
    local y, mo, d, h, mi, s = line:match('visited="(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)')
    if path and y then
      path = path:gsub("&amp;", "&"):gsub("&apos;", "'"):gsub("&quot;", '"')
      add(vim.uri_decode(path), os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s }) - zone)
    end
  end
end)

for path, when in pairs(seen) do
  local st = vim.uv.fs_stat(home .. path)
  if st then io.write(when, "\t", path, "\t", st.type == "directory" and "d" or "f", "\t", st.mtime.sec, "\n") end
end
