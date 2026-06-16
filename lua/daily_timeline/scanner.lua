local M = {}
local config = require("daily_timeline.config")
local util = require("daily_timeline.util")

--- Find all daily-note files in the configured directory.
---
--- Each returned entry is:
---   { date = "YYYY-MM-DD", path = "/absolute/path/to/file.md" }
---
--- Files whose names do not match YYYY-MM-DD.md are silently ignored.
--- Results are sorted chronologically (oldest first).
---
---@param opts table|nil  Optional keys:
---   start_date  string  "YYYY-MM-DD"  – include notes on or after this date
---   end_date    string  "YYYY-MM-DD"  – include notes on or before this date
---@return table[]
M.find_notes = function(opts)
  opts = opts or {}
  local dir = util.expand(config.options.notes_dir)
  local start_date = opts.start_date
  local end_date = opts.end_date

  local paths = vim.fn.glob(dir .. "/*.md", false, true)
  local notes = {}

  for _, path in ipairs(paths) do
    -- Strip directory and .md extension to get the bare filename stem.
    local stem = vim.fn.fnamemodify(path, ":t:r")
    if util.is_date(stem) then
      local date = stem
      local after_start = (not start_date) or (date >= start_date)
      local before_end = (not end_date) or (date <= end_date)
      if after_start and before_end then
        table.insert(notes, { date = date, path = path })
      end
    end
  end

  -- Sort chronologically; string comparison works because dates are ISO-8601.
  table.sort(notes, function(a, b)
    return a.date < b.date
  end)

  return notes
end

return M
